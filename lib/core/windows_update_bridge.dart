import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'app_meta.dart';
import 'update_checker.dart';
import 'windows_authenticode.dart';

/// Windows 安装桥收到的一次已下载安装包描述。
///
/// 控制器只有在完成流式写入、Content-Length 与 SHA-256 校验后才会构造它。
/// 生产桥会再次核对摘要、Authenticode 状态、可信来源与文件位置，然后才启动安装器。
@immutable
class WindowsInstallerRequest {
  const WindowsInstallerRequest({
    required this.installerPath,
    required this.expectedVersion,
    required this.expectedSha256,
    required this.sourceUrl,
  });

  /// 应用临时目录 `updates/lvyu-windows-setup-<version>.exe` 的绝对路径。
  final String installerPath;
  final String expectedVersion;

  /// GitHub Release 资产摘要（64 位十六进制 SHA-256）。
  final String expectedSha256;

  /// Release 资产的官方 HTTPS 下载地址。
  final String sourceUrl;
}

/// Windows 安装桥结果。`ok` 只代表安装器已被成功启动，不代表安装已经完成。
@immutable
class WindowsInstallResult {
  const WindowsInstallResult({
    required this.ok,
    required this.code,
    required this.message,
  });

  final bool ok;
  final String code;
  final String message;
}

/// Windows 应用内安装的抽象桥，便于单元/组件测试注入 Fake。
abstract interface class WindowsInstallerBridge {
  Future<WindowsInstallResult> verifyAndLaunch(WindowsInstallerRequest request);
}

final RegExp _sha256Hex = RegExp(r'^[0-9a-fA-F]{64}$');

/// 是否是可作为完整性锚点的 64 位十六进制 SHA-256。
bool isSha256Hex(String? value) => value != null && _sha256Hex.hasMatch(value);

/// 只信任本仓库 GitHub Release 的官方 HTTPS 安装器地址（不允许其它主机、
/// 仓库、路径、查询串、片段、用户信息或显式端口）。
bool isTrustedWindowsInstallerUrl(String rawUrl) {
  final Uri uri;
  try {
    uri = Uri.parse(rawUrl);
  } on FormatException {
    return false;
  }
  if (uri.scheme != 'https' ||
      uri.host != 'github.com' ||
      uri.hasPort ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    return false;
  }
  final List<String> segments = uri.pathSegments;
  final String tagVersion =
      segments.length == 6 ? segments[4].replaceFirst(RegExp('^v'), '') : '';
  final bool knownInstallerAsset = tagVersion.isNotEmpty &&
      segments[5] == ReleaseInfo.windowsInstallerAssetNameFor(tagVersion);
  return segments.length == 6 &&
      segments[0] == AppMeta.owner &&
      segments[1] == AppMeta.repo &&
      segments[2] == 'releases' &&
      segments[3] == 'download' &&
      segments[4] == 'v$tagVersion' &&
      knownInstallerAsset;
}

/// 从 `windows/installer/lvyu_setup.iss` 的 `[Setup]` 段推出的应用内安装策略。
///
/// 运行时使用与仓库 iss 同步的常量 [forInAppUpdate]；测试会解析真实 iss
/// 并逐项比对，iss 改动而未同步更新策略时会在 CI 失败。解析器也用于该契约测试。
@immutable
class WindowsInstallerPolicy {
  const WindowsInstallerPolicy({
    required this.privilegesRequired,
    required this.privilegesOverrides,
    required this.closeApplications,
    required this.restartApplications,
    required this.outputBaseFilename,
  });

  /// 与当前 `windows/installer/lvyu_setup.iss` 一致的策略：
  /// - `PrivilegesRequired=lowest` + `PrivilegesRequiredOverridesAllowed=dialog`：
  ///   应用内更新走当前用户的静默进度界面（`/SILENT /CURRENTUSER`），不弹提权向导。
  /// - `CloseApplications=yes` + `RestartApplications=yes`：Inno 用 Restart Manager
  ///   静默关闭占用文件的旧进程，安装完成后重启已用 RegisterApplicationRestart
  ///   登记的应用。传 `/RESTARTAPPLICATIONS` 要求执行该重启；`/NORESTART` 只阻止
  ///   系统重启，不阻止应用重启。
  static const WindowsInstallerPolicy _lvyu = WindowsInstallerPolicy(
    privilegesRequired: 'lowest',
    privilegesOverrides: <String>{'dialog'},
    closeApplications: 'yes',
    restartApplications: 'yes',
    outputBaseFilename: 'lvyu-windows-setup-{#AppVersion}',
  );

  static WindowsInstallerPolicy forInAppUpdate() => _lvyu;

  final String privilegesRequired;
  final Set<String> privilegesOverrides;
  final String closeApplications;
  final String restartApplications;
  final String outputBaseFilename;

  factory WindowsInstallerPolicy.fromIss(String source) {
    final Map<String, String> setup = <String, String>{};
    bool inSetup = false;
    for (final String rawLine in source.split(RegExp(r'\r?\n'))) {
      final String line = rawLine.replaceFirst('\ufeff', '').trim();
      if (line.isEmpty || line.startsWith(';')) {
        continue;
      }
      if (line.startsWith('[') && line.endsWith(']')) {
        inSetup = line.toLowerCase() == '[setup]';
        continue;
      }
      if (!inSetup) {
        continue;
      }
      final int equals = line.indexOf('=');
      if (equals <= 0) {
        continue;
      }
      final String key = line.substring(0, equals).trim().toLowerCase();
      String value = line.substring(equals + 1).trim();
      final int comment = value.indexOf(';');
      if (comment >= 0) {
        value = value.substring(0, comment).trim();
      }
      setup[key] = value;
    }

    final String privileges =
        (setup['privilegesrequired'] ?? 'admin').toLowerCase();
    if (privileges != 'admin' && privileges != 'lowest') {
      throw FormatException('Unsupported PrivilegesRequired: $privileges');
    }
    final Set<String> overrides =
        (setup['privilegesrequiredoverridesallowed'] ?? '')
            .toLowerCase()
            .split(RegExp(r'\s+'))
            .where((String value) => value.isNotEmpty)
            .toSet();
    final String close = (setup['closeapplications'] ?? 'yes').toLowerCase();
    if (close != 'yes' && close != 'no' && close != 'force') {
      throw FormatException('Unsupported CloseApplications: $close');
    }
    final String restart =
        (setup['restartapplications'] ?? 'yes').toLowerCase();
    if (restart != 'yes' && restart != 'no') {
      throw FormatException('Unsupported RestartApplications: $restart');
    }
    return WindowsInstallerPolicy(
      privilegesRequired: privileges,
      privilegesOverrides: Set<String>.unmodifiable(overrides),
      closeApplications: close,
      restartApplications: restart,
      outputBaseFilename: setup['outputbasefilename'] ?? '',
    );
  }

  /// 传给版本化 `lvyu-windows-setup-<version>.exe` 的 Inno Setup 参数。
  ///
  /// - 默认 `lowest`：`/SILENT` 只显示安装进度窗，不弹向导问题；带
  ///   `dialog` 覆写能力时显式 `/CURRENTUSER`，避免静默模式走提权安装。
  /// - `admin`：不静默，保留向导与 UAC，让用户明确同意提权（最小界面而非无感提权）。
  /// - `/NORESTART` 防止自动重启整台电脑；`/VERYSILENT`、`/SUPPRESSMSGBOXES`
  ///   故意不用：安装失败时用户仍能看到 Inno 的错误提示。
  List<String> get launchArguments {
    final List<String> args = <String>[];
    if (privilegesRequired == 'lowest') {
      args.add('/SILENT');
      if (privilegesOverrides.contains('dialog') ||
          privilegesOverrides.contains('commandline')) {
        args.add('/CURRENTUSER');
      }
    }
    final bool closesInUse =
        closeApplications == 'yes' || closeApplications == 'force';
    if (closesInUse) {
      args.add('/CLOSEAPPLICATIONS');
      if (restartApplications == 'yes') {
        args.add('/RESTARTAPPLICATIONS');
      }
    }
    args.add('/NORESTART');
    return List<String>.unmodifiable(args);
  }
}

/// 验签端口：生产为 WinVerifyTrust，测试可注入 Fake。
typedef WindowsSignatureVerifier = Future<WindowsSignatureResult> Function(
  String executablePath,
);

/// 安装器启动端口：生产为分离进程启动 Inno Setup，测试记录参数即可。
typedef WindowsProcessStarter = Future<void> Function(
  String executable,
  List<String> arguments,
);

/// 生产 Windows 安装桥：不取得任何提权，只在本应用临时目录内工作。
///
/// [verifyAndLaunch] 在启动安装器前依次确认：
/// 1. 来源是本仓库官方 GitHub Release 的 HTTPS 版本化安装器；
/// 2. 期望摘要是合法 SHA-256，且磁盘文件重新计算的摘要与之匹配；
/// 3. 文件仍是应用临时目录 `updates/lvyu-windows-setup-<version>.exe` 本身；
/// 4. Authenticode：可信签名通过；明确无签名时仅按「官方 Release + 匹配摘要」
///    的可信来源路径放行；签名被篡改、不受信任或校验不可用一律拒绝；
/// 5. 登记 Restart Manager 重启（失败不阻塞安装），再以分离进程启动 Inno Setup。
///
/// 任何一步失败都不启动安装器；文件残留由控制器收到失败结果后统一删除。
class WindowsAuthenticodeInstallerBridge implements WindowsInstallerBridge {
  WindowsAuthenticodeInstallerBridge({
    WindowsInstallerPolicy? policy,
    WindowsSignatureVerifier? signatureVerifier,
    WindowsProcessStarter? processStarter,
    bool Function()? restartRegistrar,
    Future<Directory> Function()? temporaryDirectory,
  })  : _policy = policy ?? WindowsInstallerPolicy.forInAppUpdate(),
        _signatureVerifier = signatureVerifier ?? verifyWindowsAuthenticode,
        _processStarter = processStarter ?? _startInstallerProcess,
        _restartRegistrar =
            restartRegistrar ?? registerWindowsApplicationRestart,
        _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  final WindowsInstallerPolicy _policy;
  final WindowsSignatureVerifier _signatureVerifier;
  final WindowsProcessStarter _processStarter;
  final bool Function() _restartRegistrar;
  final Future<Directory> Function() _temporaryDirectory;

  static WindowsInstallResult _failure(String code, String message) {
    return WindowsInstallResult(
      ok: false,
      code: code,
      message: '$code: $message',
    );
  }

  Future<bool> _isOwnedInstaller(
    String rawPath,
    String expectedVersion,
  ) async {
    if (rawPath.isEmpty) {
      return false;
    }
    final File actual = File(rawPath);
    if (!await actual.exists()) {
      return false;
    }
    final Directory temp = await _temporaryDirectory();
    final String sep = Platform.pathSeparator;
    final File expected = File(
      '${temp.path}$sep${'updates'}$sep'
      '${ReleaseInfo.windowsInstallerAssetNameFor(expectedVersion)}',
    );
    if (!await expected.exists()) {
      return false;
    }
    final String actualCanonical = await actual.resolveSymbolicLinks();
    final String expectedCanonical = await expected.resolveSymbolicLinks();
    if (Platform.isWindows) {
      return actualCanonical.toLowerCase() == expectedCanonical.toLowerCase();
    }
    return actualCanonical == expectedCanonical;
  }

  @override
  Future<WindowsInstallResult> verifyAndLaunch(
    WindowsInstallerRequest request,
  ) async {
    if (!isTrustedWindowsInstallerUrl(request.sourceUrl)) {
      return _failure(
        'untrusted_source',
        'installer is not from the official GitHub Release: ${request.sourceUrl}',
      );
    }
    final String expectedSha = request.expectedSha256.toLowerCase();
    if (!isSha256Hex(expectedSha)) {
      return _failure(
        'missing_digest',
        'release metadata has no valid SHA-256 for the installer',
      );
    }

    bool owned;
    try {
      owned = await _isOwnedInstaller(
        request.installerPath,
        request.expectedVersion,
      );
    } on Object catch (e) {
      return _failure('file_invalid', 'cannot resolve installer path: $e');
    }
    if (!owned) {
      return _failure(
        'file_invalid',
        'installer is not the app-owned versioned setup for ${request.expectedVersion}',
      );
    }
    final String canonicalPath =
        await File(request.installerPath).resolveSymbolicLinks();

    String actualSha;
    try {
      final Digest digest =
          await sha256.bind(File(canonicalPath).openRead()).first;
      actualSha = digest.toString().toLowerCase();
    } on FileSystemException catch (e) {
      return _failure('file_invalid', 'cannot read installer: ${e.message}');
    } on Object catch (e) {
      return _failure('file_invalid', 'cannot hash installer: $e');
    }
    if (actualSha != expectedSha) {
      return _failure(
        'hash_mismatch',
        'installer SHA-256 differs from the release digest',
      );
    }

    WindowsSignatureResult signature;
    try {
      signature = await _signatureVerifier(canonicalPath);
    } on Object catch (e) {
      return _failure('signature_invalid', 'signature verification error: $e');
    }
    final String trust;
    switch (signature.status) {
      case WindowsSignatureStatus.valid:
        trust = 'authenticode';
      case WindowsSignatureStatus.unsigned:
        // 项目当前未购买商业代码签名证书：明确无签名才允许以官方 Release
        // HTTPS 来源 + GitHub 计算的发布摘要作为完整性/来源锚点。带签名但
        // 无效、证书不受信任或验签不可用都不会走到这里。
        trust = 'trusted_source';
      case WindowsSignatureStatus.invalid:
      case WindowsSignatureStatus.unavailable:
        return _failure(
          'signature_invalid',
          '${signature.status.name}: ${signature.detail}',
        );
    }

    bool relaunched = false;
    try {
      relaunched = _restartRegistrar();
    } on Object {
      // 登记失败只会让安装完成后少了自动重启，不应阻止安全更新。
      relaunched = false;
    }
    try {
      await _processStarter(canonicalPath, _policy.launchArguments);
    } on Object catch (e) {
      return _failure('launch_failed', 'could not start Inno Setup: $e');
    }
    return WindowsInstallResult(
      ok: true,
      code: 'ok',
      message: 'trust=$trust; version=${request.expectedVersion}; '
          'relaunch_registered=$relaunched',
    );
  }
}

/// 以分离进程启动已验证的安装器，不经过 shell、不打开浏览器、不拼接命令行字符串。
Future<void> _startInstallerProcess(
  String executable,
  List<String> arguments,
) async {
  await Process.start(
    executable,
    arguments,
    mode: ProcessStartMode.detached,
    runInShell: false,
  );
}
