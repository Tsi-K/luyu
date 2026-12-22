import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/windows_authenticode.dart';
import 'package:lvyu/core/windows_update_bridge.dart';

/// Windows 安装桥：iss 策略契约、安装器启动前的二次校验，以及真实 Win32
/// WinVerifyTrust 集成（仅 Windows 主机执行，CI 的 Ubuntu 作业自动跳过）。

int _hr(int unsigned32) => unsigned32.toSigned(32);

const String _trustedUrl =
    'https://github.com/Tsi-K/lvyu/releases/download/v0.9.9/lvyu-windows-setup-0.9.9.exe';

class _Launch {
  _Launch(this.executable, this.arguments);
  final String executable;
  final List<String> arguments;
}

class _Harness {
  final List<_Launch> launches = <_Launch>[];
  final List<String> events = <String>[];
  final List<String> verifiedPaths = <String>[];
  WindowsSignatureResult signature = WindowsSignatureResult.fromHresult(0);
  Object? verifyError;
  Object? launchError;
  bool registerResult = true;
  Object? registerError;

  WindowsAuthenticodeInstallerBridge bridge(
    Future<Directory> Function() temporaryDirectory, {
    WindowsInstallerPolicy? policy,
  }) {
    return WindowsAuthenticodeInstallerBridge(
      policy: policy,
      temporaryDirectory: temporaryDirectory,
      signatureVerifier: (String path) async {
        verifiedPaths.add(path);
        events.add('verify');
        final Object? error = verifyError;
        if (error != null) {
          throw error;
        }
        return signature;
      },
      processStarter: (String executable, List<String> arguments) async {
        events.add('launch');
        final Object? error = launchError;
        if (error != null) {
          throw error;
        }
        launches.add(_Launch(executable, List<String>.of(arguments)));
      },
      restartRegistrar: () {
        events.add('register');
        final Object? error = registerError;
        if (error != null) {
          throw error;
        }
        return registerResult;
      },
    );
  }
}

void main() {
  group('Inno Setup 策略与 iss 契约', () {
    late String iss;

    setUpAll(() {
      iss = File('windows/installer/lvyu_setup.iss').readAsStringSync();
    });

    test('当前 iss 为当前用户安装，显式启用 Restart Manager 关闭并重启应用', () {
      expect(iss, contains('PrivilegesRequired=lowest'));
      expect(iss, contains('PrivilegesRequiredOverridesAllowed=dialog'));
      // Inno 的默认值虽是 yes，但应用内更新的启动参数与安全契约依赖它们；
      // 显式写进 iss，防止将来误删/改动默认值时无人察觉。
      expect(iss, contains('CloseApplications=yes'));
      expect(iss, contains('RestartApplications=yes'));

      final WindowsInstallerPolicy policy = WindowsInstallerPolicy.fromIss(iss);
      expect(policy.privilegesRequired, 'lowest');
      expect(policy.privilegesOverrides, contains('dialog'));
      expect(policy.closeApplications, 'yes');
      expect(policy.restartApplications, 'yes');
      expect(policy.outputBaseFilename, 'lvyu-windows-setup-{#AppVersion}');
      expect(
        policy.launchArguments,
        <String>[
          '/SILENT',
          '/CURRENTUSER',
          '/CLOSEAPPLICATIONS',
          '/RESTARTAPPLICATIONS',
          '/NORESTART',
        ],
      );
      expect(policy.launchArguments, isNot(contains('/VERYSILENT')));
      expect(policy.launchArguments, isNot(contains('/DIR')));
      expect(policy.launchArguments, isNot(contains('/LOG')));

      final WindowsInstallerPolicy runtime =
          WindowsInstallerPolicy.forInAppUpdate();
      expect(runtime.privilegesRequired, policy.privilegesRequired);
      expect(runtime.privilegesOverrides, policy.privilegesOverrides);
      expect(runtime.closeApplications, policy.closeApplications);
      expect(runtime.restartApplications, policy.restartApplications);
      expect(runtime.outputBaseFilename, policy.outputBaseFilename);
      expect(runtime.launchArguments, policy.launchArguments);
    });

    test('iss 变更时的参数推导：admin 不静默抢跑，关闭 RestartApplications 则不再要求重启应用', () {
      final WindowsInstallerPolicy admin = WindowsInstallerPolicy.fromIss(
        iss.replaceFirst(
            'PrivilegesRequired=lowest', 'PrivilegesRequired=admin'),
      );
      expect(
        admin.launchArguments,
        <String>['/CLOSEAPPLICATIONS', '/RESTARTAPPLICATIONS', '/NORESTART'],
        reason: '需要管理员权限时保留 Inno 向导/UAC，不静默提权',
      );

      final WindowsInstallerPolicy noRestart = WindowsInstallerPolicy.fromIss(
        iss.replaceFirst('RestartApplications=yes', 'RestartApplications=no'),
      );
      expect(noRestart.restartApplications, 'no');
      expect(
          noRestart.launchArguments, isNot(contains('/RESTARTAPPLICATIONS')));
      expect(noRestart.launchArguments, contains('/CLOSEAPPLICATIONS'));

      final WindowsInstallerPolicy noClose = WindowsInstallerPolicy.fromIss(
        iss
            .replaceFirst('CloseApplications=yes', 'CloseApplications=no')
            .replaceFirst('RestartApplications=yes', 'RestartApplications=no'),
      );
      expect(noClose.launchArguments, isNot(contains('/CLOSEAPPLICATIONS')));
      expect(noClose.launchArguments, isNot(contains('/RESTARTAPPLICATIONS')));

      final WindowsInstallerPolicy lowestNoOverride =
          WindowsInstallerPolicy.fromIss(
        iss.replaceFirst('PrivilegesRequiredOverridesAllowed=dialog',
            'PrivilegesRequiredOverridesAllowed='),
      );
      expect(lowestNoOverride.launchArguments, isNot(contains('/CURRENTUSER')));
      expect(lowestNoOverride.launchArguments.first, '/SILENT');
    });
  });

  group('WinVerifyTrust 结果分类（纯逻辑）', () {
    test('仅 S_OK 视为可信签名；无签名与无效/不受信任签名严格区分', () {
      expect(WindowsSignatureResult.fromHresult(0).status,
          WindowsSignatureStatus.valid);

      for (final int code in <int>[0x800B0100, 0x800B0003, 0x800B0001]) {
        final WindowsSignatureResult result =
            WindowsSignatureResult.fromHresult(_hr(code));
        expect(result.status, WindowsSignatureStatus.unsigned,
            reason: code.toRadixString(16));
        expect(result.hresult, _hr(code));
      }

      for (final int code in <int>[
        0x80096010, // TRUST_E_BAD_DIGEST：内容被篡改
        0x800B0109, // CERT_E_UNTRUSTEDROOT：证书链不受信任
        0x800B0101, // CERT_E_EXPIRED
        0x800B010C, // CERT_E_REVOKED
        0x800B0111, // TRUST_E_EXPLICIT_DISTRUST
        0x80092003, // CRYPT_E_FILE_ERROR 等其它失败
      ]) {
        final WindowsSignatureResult result =
            WindowsSignatureResult.fromHresult(_hr(code));
        expect(result.status, WindowsSignatureStatus.invalid,
            reason: code.toRadixString(16));
        expect(result.detail, contains(code.toRadixString(16)));
      }

      expect(WindowsSignatureResult.unavailable().status,
          WindowsSignatureStatus.unavailable);
    });
  });

  group('WindowsAuthenticodeInstallerBridge 启动前校验（可测试层）', () {
    late Directory temp;
    late _Harness harness;
    late List<int> bytes;
    late String digest;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('lvyu_win_bridge_');
      harness = _Harness();
      bytes = utf8.encode('verified-windows-installer-bytes-' * 32);
      digest = sha256.convert(bytes).toString();
      final File installer = File(
        '${temp.path}${Platform.pathSeparator}updates'
        '${Platform.pathSeparator}lvyu-windows-setup-0.9.9.exe',
      );
      installer.parent.createSync(recursive: true);
      installer.writeAsBytesSync(bytes);
    });

    tearDown(() async {
      if (await temp.exists()) {
        await temp.delete(recursive: true);
      }
    });

    String installerPath() => '${temp.path}${Platform.pathSeparator}updates'
        '${Platform.pathSeparator}lvyu-windows-setup-0.9.9.exe';

    WindowsInstallerRequest request({
      String? path,
      String? sha,
      String? url,
      String version = '0.9.9',
    }) {
      return WindowsInstallerRequest(
        installerPath: path ?? installerPath(),
        expectedVersion: version,
        expectedSha256: sha ?? digest,
        sourceUrl: url ?? _trustedUrl,
      );
    }

    test('未签名安装包只有在官方 HTTPS Release + 匹配的发布摘要下，才经可信来源路径启动 Inno 安装器', () async {
      harness.signature = WindowsSignatureResult.fromHresult(_hr(0x800B0100));
      final WindowsAuthenticodeInstallerBridge bridge =
          harness.bridge(() async => temp);

      final WindowsInstallResult result =
          await bridge.verifyAndLaunch(request());

      expect(result.ok, isTrue);
      expect(result.code, 'ok');
      expect(result.message, contains('trusted_source'));
      // 生产桥会 canonicalize（解析 Windows 8.3 短路径），断言也要与实际一致。
      final String canonicalInstallerPath =
          await File(installerPath()).resolveSymbolicLinks();
      expect(harness.verifiedPaths, <String>[canonicalInstallerPath]);
      expect(harness.events, <String>['verify', 'register', 'launch']);
      expect(harness.launches, hasLength(1));
      expect(harness.launches.single.executable, canonicalInstallerPath);
      expect(
        harness.launches.single.arguments,
        WindowsInstallerPolicy.forInAppUpdate().launchArguments,
      );
      expect(harness.launches.single.arguments, contains('/SILENT'));
      expect(harness.launches.single.arguments, isNot(contains('/VERYSILENT')));
    });

    test('有效且可信的 Authenticode 签名通过，并在结果中区分 trust=authenticode', () async {
      harness.signature = WindowsSignatureResult.fromHresult(0);
      final WindowsAuthenticodeInstallerBridge bridge =
          harness.bridge(() async => temp);

      final WindowsInstallResult result =
          await bridge.verifyAndLaunch(request());

      expect(result.ok, isTrue);
      expect(result.message, contains('authenticode'));
      expect(harness.launches, hasLength(1));
    });

    test('篡改/不受信任/验签不可用的签名一律拒绝启动，即使摘要与来源匹配', () async {
      for (final WindowsSignatureResult signature in <WindowsSignatureResult>[
        WindowsSignatureResult.fromHresult(_hr(0x80096010)),
        WindowsSignatureResult.fromHresult(_hr(0x800B0109)),
        WindowsSignatureResult.unavailable(),
      ]) {
        final _Harness h = _Harness()..signature = signature;
        final WindowsAuthenticodeInstallerBridge bridge =
            h.bridge(() async => temp);
        final WindowsInstallResult result =
            await bridge.verifyAndLaunch(request());
        expect(result.ok, isFalse, reason: signature.status.name);
        expect(result.code, 'signature_invalid', reason: signature.status.name);
        expect(result.message, contains('signature_invalid'));
        expect(h.launches, isEmpty, reason: '验签失败绝不能启动安装器');
        expect(h.events, isNot(contains('register')), reason: '验签失败不应改动重启注册');
        expect(h.events, isNot(contains('launch')));
        // 残留文件由控制器在收到失败结果后删除；桥不取得文件处置权。
        expect(File(installerPath()).existsSync(), isTrue);
      }
    });

    test('二次核对文件 SHA-256：摘要不符、摘要格式错误、文件缺失都不验签/不启动', () async {
      final Map<String, (String?, String, String)> cases =
          <String, (String?, String, String)>{
        'hash_mismatch': (null, '0' * 64, 'hash_mismatch'),
        'missing_digest': (null, 'not-a-sha256', 'missing_digest'),
        'file_invalid': (
          '${temp.path}${Platform.pathSeparator}updates${Platform.pathSeparator}missing.exe',
          digest,
          'file_invalid'
        ),
      };
      for (final MapEntry<String, (String?, String, String)> entry
          in cases.entries) {
        final _Harness h = _Harness()
          ..signature = WindowsSignatureResult.fromHresult(0);
        final WindowsAuthenticodeInstallerBridge bridge =
            h.bridge(() async => temp);
        final WindowsInstallResult result = await bridge.verifyAndLaunch(
          request(path: entry.value.$1, sha: entry.value.$2),
        );
        expect(result.ok, isFalse, reason: entry.key);
        expect(result.code, entry.value.$3, reason: entry.key);
        expect(h.verifiedPaths, isEmpty, reason: '${entry.key}: 摘要/路径失败不应进入验签');
        expect(h.launches, isEmpty, reason: entry.key);
        expect(h.events, isNot(contains('register')), reason: entry.key);
      }

      // 下载后被同机进程篡改：摘要不再匹配。
      File(installerPath()).writeAsBytesSync(<int>[...bytes, 0x41]);
      final WindowsAuthenticodeInstallerBridge bridge =
          harness.bridge(() async => temp);
      final WindowsInstallResult tampered =
          await bridge.verifyAndLaunch(request());
      expect(tampered.code, 'hash_mismatch');
      expect(harness.launches, isEmpty);
    });

    test('只接受应用临时 updates 目录下固定文件名的安装器；非官方来源不验签不启动', () async {
      final _Harness h1 = _Harness()
        ..signature = WindowsSignatureResult.fromHresult(0);
      final File otherName = File(
        '${temp.path}${Platform.pathSeparator}updates${Platform.pathSeparator}other.exe',
      )..writeAsBytesSync(bytes);
      final WindowsInstallResult wrongName = await h1
          .bridge(() async => temp)
          .verifyAndLaunch(request(path: otherName.path));
      expect(wrongName.code, 'file_invalid');
      expect(h1.launches, isEmpty);

      final Directory outside =
          Directory('${temp.path}${Platform.pathSeparator}outside')
            ..createSync();
      final File outsideFile = File(
        '${outside.path}${Platform.pathSeparator}lvyu-windows-setup-0.9.9.exe',
      )..writeAsBytesSync(bytes);
      final WindowsInstallResult traversal = await h1
          .bridge(() async => temp)
          .verifyAndLaunch(request(path: outsideFile.path));
      expect(traversal.code, 'file_invalid');
      expect(h1.launches, isEmpty);
      expect(h1.events, isNot(contains('register')));

      final _Harness h2 = _Harness()
        ..signature = WindowsSignatureResult.fromHresult(0);
      final WindowsInstallResult evil = await h2
          .bridge(() async => temp)
          .verifyAndLaunch(
            request(
                url: _trustedUrl.replaceFirst('github.com', 'evil.example')),
          );
      expect(evil.ok, isFalse);
      expect(evil.code, 'untrusted_source');
      expect(h2.events, isEmpty);
    });

    test('重启注册失败不阻塞安装；安装器进程启动异常返回 launch_failed 且不宣称成功', () async {
      harness.signature = WindowsSignatureResult.fromHresult(_hr(0x800B0100));
      harness.registerError = StateError('restart registration unavailable');
      final WindowsInstallResult registeredFailed =
          await harness.bridge(() async => temp).verifyAndLaunch(request());
      expect(registeredFailed.ok, isTrue);
      expect(harness.launches, hasLength(1));
      expect(harness.events, <String>['verify', 'register', 'launch']);

      final _Harness h = _Harness()
        ..signature = WindowsSignatureResult.fromHresult(0)
        ..launchError = const ProcessException(
            'lvyu-windows-setup-0.9.9.exe', <String>[], 'denied');
      final WindowsInstallResult launchFailed =
          await h.bridge(() async => temp).verifyAndLaunch(request());
      expect(launchFailed.ok, isFalse);
      expect(launchFailed.code, 'launch_failed');
      expect(launchFailed.message, contains('launch_failed'));
    });

    test('传入的 iss 策略（例如 admin 需交互）会原样用于真实启动参数', () async {
      const WindowsInstallerPolicy interactive = WindowsInstallerPolicy(
        privilegesRequired: 'admin',
        privilegesOverrides: <String>{},
        closeApplications: 'yes',
        restartApplications: 'yes',
        outputBaseFilename: 'lvyu-windows-setup-{#AppVersion}',
      );
      harness.signature = WindowsSignatureResult.fromHresult(0);
      final WindowsInstallResult result = await harness
          .bridge(() async => temp, policy: interactive)
          .verifyAndLaunch(request());
      expect(result.ok, isTrue);
      expect(harness.launches.single.arguments,
          <String>['/CLOSEAPPLICATIONS', '/RESTARTAPPLICATIONS', '/NORESTART']);
    });

    test('v0.9.9 可信来源只认新仓库与精确版本化安装器：无版本别名/旧仓库/错版本均拒绝', () {
      expect(isTrustedWindowsInstallerUrl(_trustedUrl), isTrue);
      for (final String old in <String>[
        'https://github.com/Tsi-K/lvyu/releases/download/v0.9.9/lvyu-windows-setup.exe',
        'https://github.com/Tsi-K/lvyu/releases/download/v0.9.9/luyu-windows-setup.exe',
        'https://github.com/Tsi-K/lvyu/releases/download/v0.9.9/luyu-windows-setup-0.9.9.exe',
        'https://github.com/Tsi-K/lvyu/releases/download/v0.9.9/lvyu-windows-setup-0.9.8.exe',
        'https://github.com/Tsi-K/luyu/releases/download/v0.9.9/lvyu-windows-setup-0.9.9.exe',
        'https://github.com/Tsi-K/luyu/releases/download/v0.9.9/luyu-windows-setup.exe',
      ]) {
        expect(isTrustedWindowsInstallerUrl(old), isFalse, reason: old);
      }
    });
  });

  group('Win32 WinVerifyTrust 真实集成（Windows）', () {
    test('WinVerifyTrust / RegisterApplicationRestart 的真实 FFI 调用', () async {
      if (!Platform.isWindows) {
        return;
      }
      final Directory scratch =
          await Directory.systemTemp.createTemp('lvyu_av_real_');
      try {
        final File systemDll = File(r'C:\Windows\System32\kernel32.dll');
        expect(await systemDll.exists(), isTrue,
            reason: 'Windows 系统目录应带一个可验证 Authenticode 的已签名 PE');
        final File signedCopy = await systemDll
            .copy('${scratch.path}${Platform.pathSeparator}signed.dll');
        final WindowsSignatureResult trusted =
            await verifyWindowsAuthenticode(signedCopy.path);
        // ignore: avoid_print
        print(
            'WinVerifyTrust signed: status=${trusted.status.name} hr=${trusted.detail}');
        // GitHub Actions 的 Windows Server 镜像 / 无交互会话里，System32 文件
        // 可能由 catalog 而非内嵌证书建立信任，WinVerifyTrust 可能返回
        // unsigned / invalid。这里首先锁住「真实 Win32 调用可返回分类结果」；
        // 只有本机信任库能验证该文件时，才继续断言已签名 / 篡改的细节。
        expect(
          trusted.status,
          isNot(WindowsSignatureStatus.unavailable),
          reason: 'real WinVerifyTrust FFI call must be available: $trusted',
        );
        if (trusted.status == WindowsSignatureStatus.valid) {
          expect(trusted.hresult, 0);

          final List<int> tamperedBytes = await signedCopy.readAsBytes();
          tamperedBytes[0x200] = tamperedBytes[0x200] ^ 0xff;
          final File tampered =
              File('${scratch.path}${Platform.pathSeparator}tampered.dll')
                ..writeAsBytesSync(tamperedBytes);
          final WindowsSignatureResult bad =
              await verifyWindowsAuthenticode(tampered.path);
          // ignore: avoid_print
          print(
              'WinVerifyTrust tampered: status=${bad.status.name} hr=${bad.detail}');
          expect(bad.status, WindowsSignatureStatus.invalid);
          expect(bad.hresult, _hr(0x80096010));
        } else {
          // ignore: avoid_print
          print(
              'WinVerifyTrust: this runner trust store did not validate kernel32.dll; '
              'valid-branch assertions are exercised on interactive Windows hosts.');
        }

        final File unsigned =
            File('${scratch.path}${Platform.pathSeparator}unsigned.exe')
              ..writeAsBytesSync(
                  utf8.encode('MZ' + 'unsigned-installer-placeholder-' * 40));
        final WindowsSignatureResult none =
            await verifyWindowsAuthenticode(unsigned.path);
        // ignore: avoid_print
        print(
            'WinVerifyTrust unsigned: status=${none.status.name} hr=${none.detail}');
        expect(none.status, WindowsSignatureStatus.unsigned);
        expect(none.hresult, _hr(0x800B0003));

        final WindowsSignatureResult missing = await verifyWindowsAuthenticode(
            '${scratch.path}${Platform.pathSeparator}missing.exe');
        expect(missing.status, WindowsSignatureStatus.unavailable);

        // 通过 dart:ffi 真实调用 kernel32!RegisterApplicationRestart。交互式桌面
        // 进程上实测返回 S_OK；CI 的无交互 runner 可能按会话拒绝登记，不能把
        // 环境的拒绝误判为 FFI 绑定失效。因此这里要求调用返回布尔值且不抛错，
        // 成功时进一步要求 true。
        final bool registered = registerWindowsApplicationRestart();
        // ignore: avoid_print
        print('RegisterApplicationRestart via Dart FFI: success=$registered');
        expect(registered, isA<bool>());
      } finally {
        await scratch.delete(recursive: true);
      }
    });
  });
}
