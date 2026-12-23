import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lvyu/core/app_update_controller.dart';
import 'package:lvyu/core/update_checker.dart';

/// Android 应用内更新控制器：下载进度、摘要/长度校验、取消、权限恢复与安装失败映射。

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

class _FakeBridge implements ApkInstallBridge {
  _FakeBridge({
    this.allowed = true,
    this.grantOnOpenSettings = false,
    this.result = const ApkInstallResult(ok: true, code: 'ok', message: ''),
  });

  bool allowed;
  bool grantOnOpenSettings;
  ApkInstallResult result;
  int canCalls = 0;
  int openSettingsCalls = 0;
  int installCalls = 0;
  String? lastApkPath;
  String? lastVersionName;

  @override
  Future<bool> canRequestPackageInstalls() async {
    canCalls++;
    return allowed;
  }

  @override
  Future<bool> openInstallPermissionSettings() async {
    openSettingsCalls++;
    if (grantOnOpenSettings) {
      allowed = true;
    }
    return true;
  }

  @override
  Future<ApkInstallResult> verifyAndInstall({
    required String apkPath,
    required String expectedVersionName,
  }) async {
    installCalls++;
    lastApkPath = apkPath;
    lastVersionName = expectedVersionName;
    return result;
  }
}

ReleaseInfo _release({
  String tag = 'v0.8.2',
  bool withApk = true,
  String? sha256Hex,
}) {
  const String url = 'https://example.com/lvyu-android.apk';
  return ReleaseInfo(
    tag: tag,
    pageUrl: 'https://github.com/Tsi-K/lvyu/releases/tag/$tag',
    notes: '修复更新与语音',
    assets: withApk
        ? <String, String>{'lvyu-android.apk': url}
        : <String, String>{'lvyu-web.zip': 'https://example.com/web.zip'},
    digests: withApk && sha256Hex != null
        ? <String, String>{'lvyu-android.apk': sha256Hex}
        : const <String, String>{},
  );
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
    temp = await Directory.systemTemp.createTemp('lvyu_update_test_');
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  test('下载展示真实进度，校验 SHA-256 后安装更高版本并保留完整文件', () async {
    final List<int> bytes = utf8.encode('fake-apk-payload-' * 64);
    final String digest = sha256.convert(bytes).toString();
    final StreamController<List<int>> stream = StreamController<List<int>>();
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      expect(request.url.toString(), 'https://example.com/lvyu-android.apk');
      return http.StreamedResponse(
        stream.stream,
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final _FakeBridge bridge = _FakeBridge();
    final AppUpdateController controller = AppUpdateController(
      client: client,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    final List<AppUpdatePhase> phases = <AppUpdatePhase>[];
    final List<int> received = <int>[];
    controller.addListener(() {
      phases.add(controller.state.phase);
      received.add(controller.state.receivedBytes);
    });

    final Future<void> downloading =
        controller.downloadAndInstall(_release(sha256Hex: digest));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.state.phase, AppUpdatePhase.downloading);
    expect(controller.state.totalBytes, bytes.length);
    expect(controller.state.progress, 0.0);

    final int half = bytes.length ~/ 2;
    stream.add(bytes.sublist(0, half));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.state.phase, AppUpdatePhase.downloading);
    expect(controller.state.receivedBytes, half);
    expect(controller.state.progress, closeTo(0.5, 0.001));
    expect(controller.state.percent, 50);
    expect(controller.state.isBusy, isTrue);

    stream.add(bytes.sublist(half));
    await stream.close();
    await downloading;

    final File apk = File(
      '${temp.path}${Platform.pathSeparator}updates'
      '${Platform.pathSeparator}lvyu-0.8.2.apk',
    );
    expect(await apk.exists(), isTrue);
    expect(await apk.readAsBytes(), bytes);
    expect(await File('${apk.path}.part').exists(), isFalse);
    expect(controller.state.phase, AppUpdatePhase.installPrompted);
    expect(controller.state.receivedBytes, bytes.length);
    expect(controller.state.progress, 1.0);
    expect(controller.state.isBusy, isFalse);
    expect(bridge.installCalls, 1);
    expect(bridge.lastApkPath, apk.path);
    expect(bridge.lastVersionName, '0.8.2');
    expect(
        phases,
        containsAllInOrder(<AppUpdatePhase>[
          AppUpdatePhase.downloading,
          AppUpdatePhase.verifying,
          AppUpdatePhase.installing,
          AppUpdatePhase.installPrompted,
        ]));
    expect(received, contains(half));
    controller.dispose();
  });

  test('SHA-256 不一致、长度不足或响应异常时拒绝安装并清理临时文件', () async {
    final List<int> bytes = utf8.encode('tampered-payload');
    Future<_FakeClient> clientFor(
      List<List<int>> chunks, {
      int? contentLength,
      int status = 200,
    }) async {
      return _FakeClient((http.BaseRequest request) async {
        return http.StreamedResponse(
          Stream<List<int>>.fromIterable(chunks),
          status,
          contentLength: contentLength,
          request: request,
        );
      });
    }

    // 1) 摘要与 GitHub 资产 digest 不一致
    final _FakeBridge bridge = _FakeBridge();
    final AppUpdateController mismatch = AppUpdateController(
      client: await clientFor(<List<int>>[bytes], contentLength: bytes.length),
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    await mismatch.downloadAndInstall(
      _release(sha256Hex: List<String>.filled(64, '0').join()),
    );
    expect(mismatch.state.phase, AppUpdatePhase.failed);
    expect(mismatch.state.failure, AppUpdateFailure.checksum);
    expect(bridge.installCalls, 0);
    expect(
      await File('${temp.path}${Platform.pathSeparator}updates'
              '${Platform.pathSeparator}lvyu-0.8.2.apk.part')
          .exists(),
      isFalse,
    );
    mismatch.dispose();

    // 2) 服务端声明更长但提前断开
    final AppUpdateController short = AppUpdateController(
      client: await clientFor(
        <List<int>>[bytes],
        contentLength: bytes.length + 10,
      ),
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    await short.downloadAndInstall(_release());
    expect(short.state.failure, AppUpdateFailure.checksum);
    expect(bridge.installCalls, 0);
    short.dispose();

    // 3) HTTP 500
    final AppUpdateController server = AppUpdateController(
      client: await clientFor(
        <List<int>>[utf8.encode('error')],
        status: 500,
      ),
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    await server.downloadAndInstall(_release());
    expect(server.state.failure, AppUpdateFailure.server);
    expect(bridge.installCalls, 0);
    server.dispose();

    // 4) 连接异常
    final _FakeClient offline = _FakeClient((http.BaseRequest request) async {
      throw const SocketException('offline');
    });
    final AppUpdateController network = AppUpdateController(
      client: offline,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    await network.downloadAndInstall(_release());
    expect(network.state.failure, AppUpdateFailure.network);
    expect(bridge.installCalls, 0);
    network.dispose();
  });

  test('没有安装未知应用权限时先引导授权，返回前台后自动继续安装', () async {
    final List<int> bytes = utf8.encode('apk-bytes');
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes),
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final _FakeBridge bridge = _FakeBridge(
      allowed: false,
      grantOnOpenSettings: true,
    );
    final AppUpdateController controller = AppUpdateController(
      client: client,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );

    await controller.downloadAndInstall(_release());
    expect(controller.state.phase, AppUpdatePhase.waitingForPermission);
    expect(bridge.openSettingsCalls, 1);
    expect(bridge.installCalls, 0);
    expect(controller.hasPendingInstall, isTrue);

    await controller.onAppResumed();
    expect(controller.state.phase, AppUpdatePhase.installPrompted);
    expect(bridge.installCalls, 1);
    expect(await File(bridge.lastApkPath!).exists(), isTrue);
    controller.dispose();
  });

  test('原生签名/包名/版本校验失败会映射为对应错误，绝不显示已调起安装', () async {
    final List<int> bytes = utf8.encode('apk-bytes');
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes),
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final Map<String, AppUpdateFailure> cases = <String, AppUpdateFailure>{
      'signature_mismatch': AppUpdateFailure.signatureMismatch,
      'package_mismatch': AppUpdateFailure.packageMismatch,
      'version_not_newer': AppUpdateFailure.notNewer,
      'version_name_mismatch': AppUpdateFailure.packageMismatch,
      'no_installer': AppUpdateFailure.installerUnavailable,
    };
    for (final MapEntry<String, AppUpdateFailure> entry in cases.entries) {
      final _FakeBridge bridge = _FakeBridge(
        result: ApkInstallResult(
          ok: false,
          code: entry.key,
          message: 'native says ${entry.key}',
        ),
      );
      final AppUpdateController controller = AppUpdateController(
        client: client,
        bridge: bridge,
        platform: UpdatePlatform.android,
        temporaryDirectory: () async => temp,
      );
      await controller.downloadAndInstall(_release());
      expect(controller.state.phase, AppUpdatePhase.failed, reason: entry.key);
      expect(controller.state.failure, entry.value, reason: entry.key);
      expect(controller.state.detail, contains(entry.key));
      controller.dispose();
    }
  });

  test('下载中可取消，清理 .part 且不调起安装', () async {
    final StreamController<List<int>> stream = StreamController<List<int>>();
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      return http.StreamedResponse(
        stream.stream,
        200,
        contentLength: 100,
        request: request,
      );
    });
    final _FakeBridge bridge = _FakeBridge();
    final AppUpdateController controller = AppUpdateController(
      client: client,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    final Future<void> downloading = controller.downloadAndInstall(_release());
    await Future<void>.delayed(const Duration(milliseconds: 20));
    stream.add(List<int>.filled(10, 1));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.state.phase, AppUpdatePhase.downloading);
    expect(controller.state.receivedBytes, 10);

    controller.cancel();
    await downloading;
    expect(controller.state.phase, AppUpdatePhase.cancelled);
    expect(bridge.installCalls, 0);
    final Directory updates =
        Directory('${temp.path}${Platform.pathSeparator}updates');
    final List<FileSystemEntity> left = await updates.list().toList();
    expect(left, isEmpty);

    // 取消后可重新开始下载。
    await stream.close();
    controller.dispose();
  });

  test('取消后立刻重试：旧任务迟到清理不破坏新任务的 .part，重试成功', () async {
    final List<int> newBytes = utf8.encode('new-retry-payload-' * 70);
    final StreamController<List<int>> newStream = StreamController<List<int>>();
    final Completer<http.StreamedResponse> oldResponsePending =
        Completer<http.StreamedResponse>();
    http.BaseRequest? firstRequest;
    int sends = 0;
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      sends++;
      if (sends == 1) {
        // 第一次请求停在等待响应头，取消后它的 catch/清理一定会晚于重试启动。
        firstRequest = request;
        return oldResponsePending.future;
      }
      return http.StreamedResponse(
        newStream.stream,
        200,
        contentLength: newBytes.length,
        request: request,
      );
    });
    final _FakeBridge bridge = _FakeBridge();
    final AppUpdateController controller = AppUpdateController(
      client: client,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    final File apk = File(
      '${temp.path}${Platform.pathSeparator}updates'
      '${Platform.pathSeparator}lvyu-0.8.2.apk',
    );
    bool releasedOldResponse = false;
    controller.addListener(() {
      if (!releasedOldResponse &&
          controller.state.phase == AppUpdatePhase.verifying) {
        releasedOldResponse = true;
        // 在重试任务即将 rename 前放一个已存在的旧目标，制造一次真实 await；
        // 同时让旧任务在这一刻才收到迟到响应并进入清理分支。
        apk.writeAsBytesSync(<int>[0xde, 0xad]);
        oldResponsePending.complete(
          http.StreamedResponse(
            const Stream<List<int>>.empty(),
            200,
            contentLength: 0,
            request: firstRequest,
          ),
        );
      }
    });

    final Future<void> first = controller.downloadAndInstall(_release());
    await _waitFor(() => sends == 1, reason: 'first request pending');
    expect(controller.state.phase, AppUpdatePhase.downloading);

    controller.cancel();
    expect(controller.state.phase, AppUpdatePhase.cancelled);
    // 不等待旧任务收尾，立刻开始第二次下载。
    final Future<void> second = controller.downloadAndInstall(_release());
    await _waitFor(
      () => sends == 2 && controller.state.phase == AppUpdatePhase.downloading,
      reason: 'retry started',
    );
    await _waitFor(
      () => controller.state.totalBytes == newBytes.length,
      reason: 'retry response headers',
    );
    newStream.add(newBytes.sublist(0, 48));
    newStream.add(newBytes.sublist(48));
    await newStream.close();
    await second.timeout(const Duration(seconds: 5));
    await first.timeout(const Duration(seconds: 5));
    expect(releasedOldResponse, isTrue);

    expect(controller.state.phase, AppUpdatePhase.installPrompted);
    expect(controller.state.failure, isNull);
    expect(bridge.installCalls, 1);
    expect(await apk.exists(), isTrue);
    expect(await apk.readAsBytes(), newBytes,
        reason: '最终 APK 必须完整来自重试任务，不能混入或被旧任务删掉');
    final List<FileSystemEntity> left = await Directory(
      '${temp.path}${Platform.pathSeparator}updates',
    ).list().toList();
    expect(
      left.map(
          (FileSystemEntity e) => e.path.split(Platform.pathSeparator).last),
      <String>['lvyu-0.8.2.apk'],
      reason: '成功后不应残留任何 .part 临时文件',
    );
    controller.dispose();
  });

  test('旧控制器 dispose 后迟到清理只删自己的 .part，不碰新控制器的任务与文件', () async {
    final List<int> newBytes = utf8.encode('fresh-controller-' * 60);
    final StreamController<List<int>> newStream = StreamController<List<int>>();
    final Completer<http.StreamedResponse> oldResponsePending =
        Completer<http.StreamedResponse>();
    http.BaseRequest? oldRequest;
    final _FakeClient oldClient = _FakeClient((http.BaseRequest request) async {
      // 旧控制器的请求停在响应头之前；dispose 后该 Future 仍会迟到完成。
      oldRequest = request;
      return oldResponsePending.future;
    });
    final _FakeClient newClient = _FakeClient((http.BaseRequest request) async {
      return http.StreamedResponse(
        newStream.stream,
        200,
        contentLength: newBytes.length,
        request: request,
      );
    });
    final _FakeBridge oldBridge = _FakeBridge();
    final _FakeBridge newBridge = _FakeBridge();
    final AppUpdateController oldController = AppUpdateController(
      client: oldClient,
      bridge: oldBridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    final AppUpdateController newController = AppUpdateController(
      client: newClient,
      bridge: newBridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    final File apk = File(
      '${temp.path}${Platform.pathSeparator}updates'
      '${Platform.pathSeparator}lvyu-0.8.2.apk',
    );
    bool releasedOldResponse = false;
    newController.addListener(() {
      if (!releasedOldResponse &&
          newController.state.phase == AppUpdatePhase.verifying) {
        releasedOldResponse = true;
        apk.writeAsBytesSync(<int>[0xde, 0xad]);
        oldResponsePending.complete(
          http.StreamedResponse(
            const Stream<List<int>>.empty(),
            200,
            contentLength: 0,
            request: oldRequest,
          ),
        );
      }
    });

    final Future<void> oldTask = oldController.downloadAndInstall(_release());
    await _waitFor(() => oldClient.requests.length == 1,
        reason: 'old controller request pending');

    oldController.cancel();
    oldController.dispose();
    // 旧任务的 .part 可能仍在关闭/清理；新控制器立刻在同一缓存目录开工。
    final Future<void> newTask = newController.downloadAndInstall(_release());
    await _waitFor(
      () =>
          newClient.requests.length == 1 &&
          newController.state.phase == AppUpdatePhase.downloading &&
          newController.state.totalBytes == newBytes.length,
      reason: 'new controller response active',
    );
    newStream.add(newBytes.sublist(0, 36));
    newStream.add(newBytes.sublist(36));
    await newStream.close();
    await newTask.timeout(const Duration(seconds: 5));
    await oldTask.timeout(const Duration(seconds: 5));
    expect(releasedOldResponse, isTrue);

    expect(newController.state.phase, AppUpdatePhase.installPrompted);
    expect(newController.state.failure, isNull);
    expect(newBridge.installCalls, 1);
    expect(oldBridge.installCalls, 0);
    expect(await apk.exists(), isTrue);
    expect(await apk.readAsBytes(), newBytes,
        reason: '旧控制器 dispose 后的清理不得删除或污染新控制器的下载');
    final List<FileSystemEntity> left = await Directory(
      '${temp.path}${Platform.pathSeparator}updates',
    ).list().toList();
    expect(
      left.map(
          (FileSystemEntity e) => e.path.split(Platform.pathSeparator).last),
      <String>['lvyu-0.8.2.apk'],
    );
    newController.dispose();
  });

  test('Android 以外的非 Windows 平台、缺少 APK 资产或缓存目录不可写时给出明确失败', () async {
    final _FakeBridge bridge = _FakeBridge();
    final AppUpdateController other = AppUpdateController(
      client: _FakeClient((_) => throw UnimplementedError()),
      bridge: bridge,
      platform: UpdatePlatform.other,
      temporaryDirectory: () async => temp,
    );
    await other.downloadAndInstall(_release());
    expect(other.state.failure, AppUpdateFailure.unsupported);
    other.dispose();

    final AppUpdateController noAsset = AppUpdateController(
      client: _FakeClient((_) => throw UnimplementedError()),
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    await noAsset.downloadAndInstall(_release(withApk: false));
    expect(noAsset.state.failure, AppUpdateFailure.missingAsset);
    noAsset.dispose();

    final AppUpdateController noStorage = AppUpdateController(
      client: _FakeClient((_) => throw UnimplementedError()),
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async =>
          throw const FileSystemException('disk full', 'cache'),
    );
    await noStorage.downloadAndInstall(_release());
    expect(noStorage.state.phase, AppUpdatePhase.failed);
    expect(noStorage.state.failure, AppUpdateFailure.storage);
    noStorage.dispose();
  });

  test('GitHub 302 到 release-assets 时显式跟随重定向，保留下载头并完成校验安装', () async {
    final List<int> bytes = utf8.encode('redirected-apk-payload-' * 48);
    final String digest = sha256.convert(bytes).toString();
    const String signedUrl =
        'https://release-assets.githubusercontent.com/github-production-release-asset/1479584869/b40631b5?sp=r&sr=b&sig=signed-token';
    late final _FakeClient client;
    client = _FakeClient((http.BaseRequest request) async {
      if (client.requests.length == 1) {
        expect(request.url.host, 'example.com');
        expect(request.followRedirects, isFalse);
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          302,
          headers: <String, String>{'location': signedUrl},
          request: request,
        );
      }
      return http.StreamedResponse(
        Stream<List<int>>.fromIterable(<List<int>>[
          bytes.sublist(0, 100),
          bytes.sublist(100),
        ]),
        200,
        contentLength: bytes.length,
        headers: <String, String>{
          'content-type': 'application/vnd.android.package-archive',
        },
        request: request,
      );
    });
    final _FakeBridge bridge = _FakeBridge();
    final AppUpdateController controller = AppUpdateController(
      client: client,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );

    await controller.downloadAndInstall(_release(sha256Hex: digest));

    expect(client.requests, hasLength(2));
    expect(client.requests[1].url.host,
        'release-assets.githubusercontent.com');
    expect(client.requests[1].url.queryParameters['sig'], 'signed-token');
    for (final http.BaseRequest request in client.requests) {
      expect(request.headers['Accept'], 'application/octet-stream');
      expect(request.headers['Accept-Encoding'], 'identity');
      expect(request.headers['User-Agent'], startsWith('Lvyu-Updater/'));
    }
    final File apk = File(
      '${temp.path}${Platform.pathSeparator}updates'
      '${Platform.pathSeparator}lvyu-0.8.2.apk',
    );
    expect(await apk.readAsBytes(), bytes);
    expect(controller.state.phase, AppUpdatePhase.installPrompted);
    expect(bridge.installCalls, 1);
    expect(bridge.lastVersionName, '0.8.2');
    controller.dispose();
  });

  test('重定向到明文地址或重定向缺少 Location 时按服务器错误失败且不安装', () async {
    for (final Map<String, String> headers in <Map<String, String>>[
      <String, String>{'location': 'http://release-assets.example.com/a.apk'},
      <String, String>{},
    ]) {
      final _FakeClient client = _FakeClient((http.BaseRequest request) async {
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          302,
          headers: headers,
          request: request,
        );
      });
      final _FakeBridge bridge = _FakeBridge();
      final AppUpdateController controller = AppUpdateController(
        client: client,
        bridge: bridge,
        platform: UpdatePlatform.android,
        temporaryDirectory: () async => temp,
      );
      await controller.downloadAndInstall(_release());
      expect(controller.state.phase, AppUpdatePhase.failed);
      expect(controller.state.failure, AppUpdateFailure.server);
      expect(bridge.installCalls, 0);
      expect(client.requests, hasLength(1));
      final Directory updates = Directory(
        '${temp.path}${Platform.pathSeparator}updates',
      );
      if (await updates.exists()) {
        expect(await updates.list().toList(), isEmpty,
            reason: '失败后不能留下 .part 或伪装成 .apk 的重定向页面');
      }
      controller.dispose();
    }
  });
}
