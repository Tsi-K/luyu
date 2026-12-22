import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lvyu/core/app_update_controller.dart';
import 'package:lvyu/core/update_checker.dart';
import 'package:lvyu/core/windows_update_bridge.dart';

/// Windows 应用内更新控制器：与 Android 共用流式下载/取消/校验，
/// 但只接受官方 Release 与版本一致的 lvyu-windows-setup-<version>.exe + SHA-256，并交给 Windows 安装桥。

class _FakeClient extends http.BaseClient {
  _FakeClient(this.onSend);

  final Future<http.StreamedResponse> Function(http.BaseRequest request) onSend;
  final List<http.BaseRequest> requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    return onSend(request);
  }
}

class _FakeWindowsBridge implements WindowsInstallerBridge {
  _FakeWindowsBridge({
    this.result = const WindowsInstallResult(ok: true, code: 'ok', message: ''),
  });

  WindowsInstallResult result;
  Object? error;
  final List<WindowsInstallerRequest> requests = <WindowsInstallerRequest>[];

  int get calls => requests.length;

  @override
  Future<WindowsInstallResult> verifyAndLaunch(
    WindowsInstallerRequest request,
  ) async {
    requests.add(request);
    final Object? failure = error;
    if (failure != null) {
      throw failure;
    }
    return result;
  }
}

const String _trustedUrl =
    'https://github.com/Tsi-K/lvyu/releases/download/v0.9.9/lvyu-windows-setup-0.9.9.exe';

ReleaseInfo _windowsRelease({
  String tag = 'v0.9.9',
  String? sha256Hex,
  String url = _trustedUrl,
  bool withInstaller = true,
}) {
  final Map<String, String> assets = <String, String>{};
  if (withInstaller) {
    // 故意先放免安装 zip：应用内更新必须只选安装器，不能被 zip 截胡。
    assets['lvyu-windows.zip'] =
        'https://github.com/Tsi-K/lvyu/releases/download/$tag/lvyu-windows.zip';
    final String installerName = ReleaseInfo.windowsInstallerAssetNameFor(tag);
    assets[installerName] = url;
  } else {
    assets['lvyu-windows.zip'] =
        'https://github.com/Tsi-K/lvyu/releases/download/$tag/lvyu-windows.zip';
  }
  return ReleaseInfo(
    tag: tag,
    pageUrl: 'https://github.com/Tsi-K/lvyu/releases/tag/$tag',
    notes: 'Windows 应用内更新',
    assets: assets,
    digests: withInstaller && sha256Hex != null
        ? <String, String>{
            ReleaseInfo.windowsInstallerAssetNameFor(tag): sha256Hex
          }
        : const <String, String>{},
  );
}

_FakeClient _responseClient(
  List<List<int>> chunks, {
  int? contentLength,
  int status = 200,
  void Function(http.BaseRequest request)? onRequest,
}) {
  return _FakeClient((http.BaseRequest request) async {
    onRequest?.call(request);
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable(chunks),
      status,
      contentLength: contentLength,
      request: request,
    );
  });
}

File _installerFile(Directory temp) {
  return File(
    '${temp.path}${Platform.pathSeparator}updates'
    '${Platform.pathSeparator}lvyu-windows-setup-0.9.9.exe',
  );
}

Directory _updatesDir(Directory temp) {
  return Directory('${temp.path}${Platform.pathSeparator}updates');
}

Future<void> _waitFor(
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 5),
  String reason = 'condition',
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('timed out waiting for $reason');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('lvyu_win_update_');
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  test('Windows：流式下载官方 setup.exe，展示进度，校验摘要后交给安装桥且保留安装包', () async {
    final List<int> bytes = utf8.encode('fake-windows-installer-' * 256);
    final String digest = sha256.convert(bytes).toString();
    final StreamController<List<int>> stream = StreamController<List<int>>();
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      expect(
        request.url.toString(),
        _trustedUrl,
        reason: '必须选择官方 Release 的安装器，而不是免安装 zip',
      );
      expect(request.headers['Accept'], 'application/octet-stream');
      return http.StreamedResponse(
        stream.stream,
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final _FakeWindowsBridge bridge = _FakeWindowsBridge();
    final AppUpdateController controller = AppUpdateController(
      client: client,
      windowsBridge: bridge,
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
    );
    final List<AppUpdatePhase> phases = <AppUpdatePhase>[];
    controller.addListener(() => phases.add(controller.state.phase));

    expect(controller.supportsInAppInstall, isTrue);
    final Future<void> downloading =
        controller.downloadAndInstall(_windowsRelease(sha256Hex: digest));
    await _waitFor(
      () => controller.state.totalBytes == bytes.length,
      reason: 'response headers',
    );
    expect(controller.state.phase, AppUpdatePhase.downloading);
    expect(controller.state.progress, 0.0);
    expect(controller.hasPendingInstall, isFalse);

    final int half = bytes.length ~/ 2;
    stream.add(bytes.sublist(0, half));
    await _waitFor(
      () => controller.state.receivedBytes == half,
      reason: 'first chunk progress',
    );
    expect(controller.state.phase, AppUpdatePhase.downloading);
    expect(controller.state.totalBytes, bytes.length);
    expect(controller.state.progress, closeTo(0.5, 0.001));
    expect(controller.state.percent, 50);
    expect(controller.state.isBusy, isTrue);
    expect(bridge.calls, 0, reason: '未下载校验完成前不得调起安装器');

    stream.add(bytes.sublist(half));
    await stream.close();
    await downloading;

    final File installer = _installerFile(temp);
    expect(await installer.exists(), isTrue);
    expect(await installer.readAsBytes(), bytes);
    expect(
      await _updatesDir(temp)
          .list()
          .map(
              (FileSystemEntity e) => e.path.split(Platform.pathSeparator).last)
          .toList(),
      <String>['lvyu-windows-setup-0.9.9.exe'],
      reason: '成功后只保留完整安装包，不应残留 .part',
    );
    expect(controller.state.phase, AppUpdatePhase.installPrompted);
    expect(controller.state.failure, isNull);
    expect(controller.state.receivedBytes, bytes.length);
    expect(controller.state.totalBytes, bytes.length);
    expect(controller.state.progress, 1.0);
    expect(controller.state.isBusy, isFalse);
    expect(controller.hasPendingInstall, isTrue);
    expect(
      phases,
      containsAllInOrder(<AppUpdatePhase>[
        AppUpdatePhase.downloading,
        AppUpdatePhase.verifying,
        AppUpdatePhase.installing,
        AppUpdatePhase.installPrompted,
      ]),
    );
    expect(bridge.calls, 1);
    final WindowsInstallerRequest request = bridge.requests.single;
    expect(request.installerPath, installer.path);
    expect(request.expectedVersion, '0.9.9');
    expect(request.expectedSha256, digest);
    expect(request.sourceUrl, _trustedUrl);

    // 已下载并校验通过的 Windows 安装包可再次调起（例如用户提前关闭了安装向导）。
    await controller.retryInstall();
    expect(bridge.calls, 2);
    expect(bridge.requests.last.installerPath, installer.path);
    expect(controller.state.phase, AppUpdatePhase.installPrompted);
    expect(await installer.exists(), isTrue);
    controller.dispose();
  });

  test('Windows：缺少/非法 SHA-256 摘要或非官方 Release 来源时，不联网、不落盘、不启动安装器', () async {
    final List<int> bytes = utf8.encode('installer');
    final String digest = sha256.convert(bytes).toString();
    final Map<String, ReleaseInfo> cases = <String, ReleaseInfo>{
      'missing digest': _windowsRelease(),
      'malformed digest': _windowsRelease(sha256Hex: 'not-a-sha256'),
      'short digest': _windowsRelease(sha256Hex: digest.substring(2)),
      'http scheme': _windowsRelease(
          sha256Hex: digest, url: _trustedUrl.replaceFirst('https:', 'http:')),
      'lookalike host': _windowsRelease(
        sha256Hex: digest,
        url: _trustedUrl.replaceFirst('github.com', 'github.com.evil.example'),
      ),
      'other repository': _windowsRelease(
        sha256Hex: digest,
        url: _trustedUrl.replaceFirst('/Tsi-K/lvyu/', '/attacker/lvyu/'),
      ),
      'non-release path': _windowsRelease(
        sha256Hex: digest,
        url:
            'https://github.com/Tsi-K/lvyu/raw/main/lvyu-windows-setup-0.9.9.exe',
      ),
      'other asset name': _windowsRelease(
        sha256Hex: digest,
        url: _trustedUrl.replaceFirst(
            'lvyu-windows-setup-0.9.9.exe', 'other-setup.exe'),
      ),
      'credentials in url': _windowsRelease(
        sha256Hex: digest,
        url: _trustedUrl.replaceFirst('https://', 'https://user:pass@'),
      ),
      'query string': _windowsRelease(
        sha256Hex: digest,
        url: '$_trustedUrl?redirect=https://evil.example',
      ),
    };
    for (final MapEntry<String, ReleaseInfo> entry in cases.entries) {
      final _FakeClient client = _FakeClient((http.BaseRequest request) async {
        fail('${entry.key}: must not send network request');
      });
      final _FakeWindowsBridge bridge = _FakeWindowsBridge();
      final AppUpdateController controller = AppUpdateController(
        client: client,
        windowsBridge: bridge,
        platform: UpdatePlatform.windows,
        temporaryDirectory: () async => temp,
      );
      await controller.downloadAndInstall(entry.value);
      final bool digestCase = entry.key.contains('digest');
      expect(controller.state.phase, AppUpdatePhase.failed, reason: entry.key);
      expect(
        controller.state.failure,
        digestCase
            ? AppUpdateFailure.missingDigest
            : AppUpdateFailure.untrustedSource,
        reason: entry.key,
      );
      expect(client.requests, isEmpty, reason: entry.key);
      expect(bridge.calls, 0, reason: entry.key);
      expect(controller.hasPendingInstall, isFalse, reason: entry.key);
      expect(await _installerFile(temp).exists(), isFalse, reason: entry.key);
      controller.dispose();
    }
  });

  test('Windows：摘要不符、提前截断、超长响应、空包、HTTP 异常或断网都拒绝安装并清理残留', () async {
    final List<int> bytes = utf8.encode('expected-installer-payload');
    final String goodDigest = sha256.convert(bytes).toString();
    final List<List<int>> zeros = List<List<int>>.filled(1, bytes);

    final List<_FakeClient> clients = <_FakeClient>[
      _responseClient(zeros, contentLength: bytes.length),
      _responseClient(<List<int>>[bytes], contentLength: bytes.length + 12),
      _responseClient(<List<int>>[
        <int>[...bytes, 1, 2]
      ], contentLength: bytes.length),
      _responseClient(<List<int>>[<int>[]], contentLength: 0),
      _responseClient(<List<int>>[utf8.encode('error')],
          contentLength: 5, status: 503),
      _FakeClient((http.BaseRequest request) async {
        throw const SocketException('offline');
      }),
    ];
    final List<ReleaseInfo> releases = <ReleaseInfo>[
      _windowsRelease(sha256Hex: '0' * 64),
      _windowsRelease(sha256Hex: goodDigest),
      _windowsRelease(sha256Hex: goodDigest),
      _windowsRelease(sha256Hex: goodDigest),
      _windowsRelease(sha256Hex: goodDigest),
      _windowsRelease(sha256Hex: goodDigest),
    ];
    final List<AppUpdateFailure> expected = <AppUpdateFailure>[
      AppUpdateFailure.checksum,
      AppUpdateFailure.checksum,
      AppUpdateFailure.checksum,
      AppUpdateFailure.checksum,
      AppUpdateFailure.server,
      AppUpdateFailure.network,
    ];

    for (int i = 0; i < clients.length; i++) {
      final Directory caseTemp = Directory(
        '${temp.path}${Platform.pathSeparator}case_$i',
      )..createSync(recursive: true);
      // 预留一份上次安装失败可能残留的旧安装包，验证新任务开始前会清掉。
      final File stale = _installerFile(caseTemp);
      stale.parent.createSync(recursive: true);
      stale.writeAsBytesSync(<int>[0xde, 0xad]);
      final _FakeWindowsBridge bridge = _FakeWindowsBridge();
      final AppUpdateController controller = AppUpdateController(
        client: clients[i],
        windowsBridge: bridge,
        platform: UpdatePlatform.windows,
        temporaryDirectory: () async => caseTemp,
      );
      await controller.downloadAndInstall(releases[i]);
      expect(controller.state.phase, AppUpdatePhase.failed, reason: 'case $i');
      expect(controller.state.failure, expected[i], reason: 'case $i');
      expect(bridge.calls, 0, reason: 'case $i');
      expect(controller.hasPendingInstall, isFalse, reason: 'case $i');
      final List<FileSystemEntity> left =
          await _updatesDir(caseTemp).list().toList();
      expect(left, isEmpty, reason: 'case $i 必须清理目标 exe 与 .part');
      controller.dispose();
    }
  });

  test('Windows：下载中取消会关闭流、清理 .part、不调起安装器，之后可重新下载成功', () async {
    final List<int> bytes = utf8.encode('cancel-and-retry-windows-' * 64);
    final String digest = sha256.convert(bytes).toString();
    final StreamController<List<int>> first = StreamController<List<int>>();
    final StreamController<List<int>> second = StreamController<List<int>>();
    int sends = 0;
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      sends++;
      return http.StreamedResponse(
        sends == 1 ? first.stream : second.stream,
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final _FakeWindowsBridge bridge = _FakeWindowsBridge();
    final AppUpdateController controller = AppUpdateController(
      client: client,
      windowsBridge: bridge,
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
    );
    final Future<void> cancelled =
        controller.downloadAndInstall(_windowsRelease(sha256Hex: digest));
    await _waitFor(() => controller.state.totalBytes == bytes.length,
        reason: 'first headers');
    first.add(bytes.sublist(0, 24));
    await _waitFor(() => controller.state.receivedBytes == 24,
        reason: 'first chunk');
    controller.cancel();
    await cancelled;
    expect(controller.state.phase, AppUpdatePhase.cancelled);
    expect(bridge.calls, 0);
    expect(controller.hasPendingInstall, isFalse);
    expect(await _updatesDir(temp).list().toList(), isEmpty);
    await first.close();

    final Future<void> retry =
        controller.downloadAndInstall(_windowsRelease(sha256Hex: digest));
    await _waitFor(
        () => sends == 2 && controller.state.totalBytes == bytes.length,
        reason: 'retry headers');
    expect(controller.state.phase, AppUpdatePhase.downloading);
    second.add(bytes);
    await second.close();
    await retry;
    expect(controller.state.phase, AppUpdatePhase.installPrompted);
    expect(controller.state.failure, isNull);
    expect(bridge.calls, 1);
    expect(await _installerFile(temp).readAsBytes(), bytes);
    controller.dispose();
  });

  test('Windows：安装桥拒绝签名/启动失败时给出对应失败、删除残留且可重新下载；异常同样收敛', () async {
    final List<int> bytes = utf8.encode('bridge-result-installer');
    final String digest = sha256.convert(bytes).toString();
    final Map<String, AppUpdateFailure> cases = <String, AppUpdateFailure>{
      'signature_invalid': AppUpdateFailure.untrustedSignature,
      'signature_unavailable': AppUpdateFailure.untrustedSignature,
      'hash_mismatch': AppUpdateFailure.checksum,
      'untrusted_source': AppUpdateFailure.untrustedSource,
      'launch_failed': AppUpdateFailure.installerUnavailable,
      'file_invalid': AppUpdateFailure.storage,
    };
    for (final MapEntry<String, AppUpdateFailure> entry in cases.entries) {
      final Directory caseTemp = Directory(
        '${temp.path}${Platform.pathSeparator}bridge_${entry.key}',
      )..createSync(recursive: true);
      final _FakeWindowsBridge bridge = _FakeWindowsBridge(
        result: WindowsInstallResult(
          ok: false,
          code: entry.key,
          message: 'bridge says ${entry.key}',
        ),
      );
      final AppUpdateController controller = AppUpdateController(
        client:
            _responseClient(<List<int>>[bytes], contentLength: bytes.length),
        windowsBridge: bridge,
        platform: UpdatePlatform.windows,
        temporaryDirectory: () async => caseTemp,
      );
      await controller.downloadAndInstall(_windowsRelease(sha256Hex: digest));
      expect(controller.state.phase, AppUpdatePhase.failed, reason: entry.key);
      expect(controller.state.failure, entry.value, reason: entry.key);
      expect(controller.state.detail, contains(entry.key));
      expect(controller.hasPendingInstall, isFalse, reason: entry.key);
      expect(bridge.calls, 1, reason: entry.key);
      expect(await _updatesDir(caseTemp).list().toList(), isEmpty,
          reason: entry.key);

      // 失败后点「继续安装」不得复用已删除的安装包。
      await controller.retryInstall();
      expect(bridge.calls, 1,
          reason: '${entry.key}: retry without pending installer');

      // 再点主按钮会重新走完整下载/校验/调起流程。
      bridge.result =
          const WindowsInstallResult(ok: true, code: 'ok', message: '');
      await controller.downloadAndInstall(_windowsRelease(sha256Hex: digest));
      expect(controller.state.phase, AppUpdatePhase.installPrompted,
          reason: entry.key);
      expect(controller.state.failure, isNull, reason: entry.key);
      expect(bridge.calls, 2, reason: entry.key);
      expect(await _installerFile(caseTemp).readAsBytes(), bytes,
          reason: entry.key);
      controller.dispose();
    }

    final _FakeWindowsBridge throwing = _FakeWindowsBridge()
      ..error = StateError('bridge exploded');
    final AppUpdateController controller = AppUpdateController(
      client: _responseClient(<List<int>>[bytes], contentLength: bytes.length),
      windowsBridge: throwing,
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
    );
    await controller.downloadAndInstall(_windowsRelease(sha256Hex: digest));
    expect(controller.state.phase, AppUpdatePhase.failed);
    expect(controller.state.failure, AppUpdateFailure.installerUnavailable);
    expect(controller.state.detail, contains('bridge exploded'));
    expect(controller.hasPendingInstall, isFalse);
    expect(await _updatesDir(temp).list().toList(), isEmpty);
    controller.dispose();
  });

  test('Windows：只有免安装 zip、没有 setup.exe 时明确 missingAsset，不把 zip 当安装器', () async {
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      fail('must not download a zip through the installer path');
    });
    final _FakeWindowsBridge bridge = _FakeWindowsBridge();
    final AppUpdateController controller = AppUpdateController(
      client: client,
      windowsBridge: bridge,
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
    );
    final ReleaseInfo info = _windowsRelease(withInstaller: false);
    expect(
        info.downloadFor(UpdatePlatform.windows), contains('lvyu-windows.zip'));
    expect(info.windowsInstallerUrl, isNull);
    await controller.downloadAndInstall(info);
    expect(controller.state.phase, AppUpdatePhase.failed);
    expect(controller.state.failure, AppUpdateFailure.missingAsset);
    expect(client.requests, isEmpty);
    expect(bridge.calls, 0);
    controller.dispose();
  });
}
