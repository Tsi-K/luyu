import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lvyu/core/app_meta.dart';
import 'package:lvyu/core/app_update_controller.dart';
import 'package:lvyu/core/background_update_manager.dart';
import 'package:lvyu/core/json_store.dart';
import 'package:lvyu/core/update_checker.dart';
import 'package:lvyu/core/windows_update_bridge.dart';

class _InstallerBridge implements ApkInstallBridge {
  int installCalls = 0;
  String? lastApkPath;
  String? lastVersionName;
  bool allowed = true;

  @override
  Future<bool> canRequestPackageInstalls() async => allowed;

  @override
  Future<bool> openInstallPermissionSettings() async => true;

  @override
  Future<ApkInstallResult> verifyAndInstall({
    required String apkPath,
    required String expectedVersionName,
  }) async {
    installCalls += 1;
    lastApkPath = apkPath;
    lastVersionName = expectedVersionName;
    return const ApkInstallResult(ok: true, code: 'ok', message: '');
  }
}

class _Client extends http.BaseClient {
  _Client(this.handler);

  final Future<http.StreamedResponse> Function(
      http.BaseRequest request, int call) handler;
  final List<http.BaseRequest> requests = <http.BaseRequest>[];
  final List<String?> ranges = <String?>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    ranges.add(request.headers['Range']);
    return handler(request, requests.length);
  }
}

Uint8List _payload(int length) {
  final Random random = Random(42);
  return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)));
}

ReleaseInfo _release(Uint8List bytes, {bool withDigest = true}) {
  const String name = 'lvyu-android-0.10.0.apk';
  const String url = 'https://example.com/lvyu-android-0.10.0.apk';
  return ReleaseInfo(
    tag: 'v0.10.0',
    pageUrl: 'https://github.com/Tsi-K/lvyu/releases/tag/v0.10.0',
    notes: '测试版本',
    assets: const <String, String>{name: url},
    digests: withDigest
        ? <String, String>{name: sha256.convert(bytes).toString()}
        : const <String, String>{},
  );
}

Future<void> _waitFor(bool Function() predicate,
    {String reason = 'condition'}) async {
  final DateTime deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('timed out waiting for $reason');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  late Directory temp;
  late Uint8List bytes;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('lvyu_bg_update_test_');
    bytes = _payload(180 * 1024);
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  BackgroundUpdateManager managerFor(
    http.Client client,
    MemoryJsonStore store,
    _InstallerBridge bridge,
  ) {
    return BackgroundUpdateManager(
      client: client,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
      store: store,
    );
  }

  test('后台下载：进度实时、暂停保留 .part、Range 续传、校验后停在待安装，再手动安装', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final _InstallerBridge bridge = _InstallerBridge();
    final StreamController<List<int>> first = StreamController<List<int>>();
    addTearDown(first.close);
    final _Client client = _Client((http.BaseRequest request, int call) async {
      if (call == 1) {
        return http.StreamedResponse(first.stream, 200,
            contentLength: bytes.length, request: request);
      }
      final int offset = int.parse(
          (request.headers['Range'] ?? '').split('=')[1].replaceFirst('-', ''));
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes.sublist(offset)),
        206,
        contentLength: bytes.length - offset,
        headers: <String, String>{
          'content-range': 'bytes $offset-${bytes.length - 1}/${bytes.length}',
        },
        request: request,
      );
    });
    final BackgroundUpdateManager manager = managerFor(client, store, bridge);
    final Future<void> started = manager.start(_release(bytes));
    await _waitFor(() => manager.state.totalBytes == bytes.length,
        reason: 'response headers');
    final int half = bytes.length ~/ 2;
    first.add(bytes.sublist(0, half));
    await _waitFor(() => manager.state.receivedBytes == half,
        reason: 'first half');
    expect(manager.state.percent, greaterThan(40));
    expect(manager.state.phase, BackgroundUpdatePhase.downloading);

    await manager.pause();
    expect(manager.state.phase, BackgroundUpdatePhase.paused);
    final File part = File(manager.state.partPath);
    expect(await part.exists(), isTrue);
    expect(await part.length(), half);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final BackgroundUpdateState persisted =
        BackgroundUpdateState.fromJson(store.value)!;
    expect(persisted.phase, BackgroundUpdatePhase.paused);
    expect(persisted.receivedBytes, half);
    expect(persisted.version, '0.10.0');

    await manager.resume();
    await started.timeout(const Duration(seconds: 5));
    await _waitFor(() => manager.state.phase == BackgroundUpdatePhase.ready,
        reason: 'ready');
    expect(client.requests.length, 2);
    expect(client.ranges[1], 'bytes=$half-');
    expect(manager.state.receivedBytes, bytes.length);
    expect(manager.state.progress, 1.0);
    expect(await part.exists(), isFalse);
    expect(await File(manager.state.finalPath).readAsBytes(), bytes);
    expect(bridge.installCalls, 0, reason: '后台下载完成只进入待安装，由用户确认后安装');
    final BackgroundUpdateState savedReady =
        BackgroundUpdateState.fromJson(store.value)!;
    expect(savedReady.phase, BackgroundUpdatePhase.ready);
    expect(savedReady.finalPath, manager.state.finalPath);

    await manager.install();
    await _waitFor(
        () => manager.state.phase == BackgroundUpdatePhase.installPrompted);
    expect(bridge.installCalls, 1);
    expect(bridge.lastApkPath, manager.state.finalPath);
    expect(bridge.lastVersionName, '0.10.0');
    manager.dispose();
  });

  test('重启恢复：持久化的「下载中」恢复为已暂停，重新打开后仍能从断点续传', () async {
    MemoryJsonStore store = MemoryJsonStore();
    final _InstallerBridge bridge = _InstallerBridge();
    final StreamController<List<int>> first = StreamController<List<int>>();
    addTearDown(first.close);
    final _Client firstClient =
        _Client((http.BaseRequest request, int call) async {
      return http.StreamedResponse(first.stream, 200,
          contentLength: bytes.length, request: request);
    });
    final BackgroundUpdateManager before =
        managerFor(firstClient, store, bridge);
    unawaited(before.start(_release(bytes)));
    await _waitFor(() => before.state.totalBytes == bytes.length);
    final int half = bytes.length ~/ 2;
    first.add(bytes.sublist(0, half));
    await _waitFor(() => before.state.receivedBytes == half);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final Map<String, dynamic> crashSnapshot =
        jsonDecode(store.value!) as Map<String, dynamic>;
    crashSnapshot['phase'] = 'downloading';
    store = MemoryJsonStore(jsonEncode(crashSnapshot));
    // 模拟进程被杀：只留下磁盘元数据与 .part，不调用正常取消/暂停流程。
    before.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    // dispose 后可能已被后台清理 .part；重新写入残包以代表仍在磁盘上的文件。
    final File partFile = File(
        Directory('${temp.path}${Platform.pathSeparator}updates').path +
            '${Platform.pathSeparator}lvyu-0.10.0.apk.download.part');
    await partFile.parent.create(recursive: true);
    await partFile.writeAsBytes(bytes.sublist(0, half), flush: true);

    final _Client secondClient =
        _Client((http.BaseRequest request, int call) async {
      expect(request.headers['Range'], 'bytes=$half-');
      final int offset = half;
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes.sublist(offset)),
        206,
        contentLength: bytes.length - offset,
        headers: <String, String>{
          'content-range': 'bytes $offset-${bytes.length - 1}/${bytes.length}',
        },
        request: request,
      );
    });
    final BackgroundUpdateManager after =
        managerFor(secondClient, store, bridge);
    await after.restore();
    expect(after.state.phase, BackgroundUpdatePhase.paused);
    expect(after.state.detail, 'restored-after-restart');
    expect(after.state.receivedBytes, half);
    expect(after.state.version, '0.10.0');
    await after.resume();
    await _waitFor(() => after.state.phase == BackgroundUpdatePhase.ready);
    expect(secondClient.ranges, <String?>['bytes=$half-']);
    expect(await File(after.state.finalPath).readAsBytes(), bytes);
    after.dispose();
  });

  test('网络中断保留残包并进入失败态，重试使用 Range 续传成功', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final _InstallerBridge bridge = _InstallerBridge();
    final int half = bytes.length ~/ 2;
    final _Client client = _Client((http.BaseRequest request, int call) async {
      if (call == 1) {
        final Stream<List<int>> broken =
            Stream<List<int>>.fromFutures(<Future<List<int>>>[
          Future<List<int>>.value(bytes.sublist(0, half)),
          Future<List<int>>.error(const SocketException('connection reset')),
        ]);
        return http.StreamedResponse(broken, 200,
            contentLength: bytes.length, request: request);
      }
      final int offset = int.parse((request.headers['Range'] ?? '')
          .split('=')
          .last
          .replaceFirst('-', ''));
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes.sublist(offset)),
        206,
        contentLength: bytes.length - offset,
        headers: <String, String>{
          'content-range': 'bytes $offset-${bytes.length - 1}/${bytes.length}',
        },
        request: request,
      );
    });
    final BackgroundUpdateManager manager = managerFor(client, store, bridge);
    await manager.start(_release(bytes));
    expect(manager.state.phase, BackgroundUpdatePhase.failed);
    expect(manager.state.failure, AppUpdateFailure.network);
    expect(manager.state.receivedBytes, half);
    expect(await File(manager.state.partPath).exists(), isTrue);
    expect(BackgroundUpdateState.fromJson(store.value!)!.phase,
        BackgroundUpdatePhase.failed);

    await manager.retry();
    await _waitFor(() => manager.state.phase == BackgroundUpdatePhase.ready);
    expect(client.ranges.last, 'bytes=$half-');
    expect(await File(manager.state.finalPath).readAsBytes(), bytes);
    manager.dispose();
  });

  test('服务器忽略 Range 返回 200 时自动从头下载，不把旧字节错误拼接', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final _InstallerBridge bridge = _InstallerBridge();
    final StreamController<List<int>> first = StreamController<List<int>>();
    addTearDown(first.close);
    final _Client client = _Client((http.BaseRequest request, int call) async {
      if (call == 1) {
        return http.StreamedResponse(first.stream, 200,
            contentLength: bytes.length, request: request);
      }
      return http.StreamedResponse(
        Stream<List<int>>.fromIterable(<List<int>>[
          bytes.sublist(0, 4096),
          bytes.sublist(4096),
        ]),
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final BackgroundUpdateManager manager = managerFor(client, store, bridge);
    unawaited(manager.start(_release(bytes)));
    await _waitFor(() => manager.state.totalBytes == bytes.length);
    first.add(bytes.sublist(0, 50000));
    await _waitFor(() => manager.state.receivedBytes == 50000);
    await manager.pause();
    await manager.resume();
    await _waitFor(() => manager.state.phase == BackgroundUpdatePhase.ready);
    expect(client.ranges.last, 'bytes=50000-');
    expect(await File(manager.state.finalPath).readAsBytes(), bytes);
    manager.dispose();
  });

  test('摘要不符时清理残包并进入校验失败；取消后清空文件且状态持久化', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final _InstallerBridge bridge = _InstallerBridge();
    final Uint8List bad = Uint8List.fromList(bytes);
    bad[100] ^= 0xff;
    final _Client badClient =
        _Client((http.BaseRequest request, int call) async {
      return http.StreamedResponse(
        Stream<List<int>>.fromIterable(<List<int>>[bad]),
        200,
        contentLength: bad.length,
        request: request,
      );
    });
    final BackgroundUpdateManager tampered =
        managerFor(badClient, store, bridge);
    await tampered.start(_release(bytes));
    expect(tampered.state.phase, BackgroundUpdatePhase.failed);
    expect(tampered.state.failure, AppUpdateFailure.checksum);
    expect(tampered.state.receivedBytes, 0);
    expect(await File(tampered.state.partPath).exists(), isFalse);
    tampered.dispose();

    final StreamController<List<int>> neverFinishes =
        StreamController<List<int>>();
    addTearDown(neverFinishes.close);
    final _Client slowClient =
        _Client((http.BaseRequest request, int call) async {
      return http.StreamedResponse(neverFinishes.stream, 200,
          contentLength: bytes.length, request: request);
    });
    final MemoryJsonStore secondStore = MemoryJsonStore();
    final BackgroundUpdateManager cancellable =
        managerFor(slowClient, secondStore, bridge);
    unawaited(cancellable.start(_release(bytes)));
    await _waitFor(
        () => cancellable.state.phase == BackgroundUpdatePhase.downloading);
    neverFinishes.add(bytes.sublist(0, 1000));
    await _waitFor(() => cancellable.state.receivedBytes == 1000);
    final String partPath = cancellable.state.partPath;
    final Future<void> cancelling = cancellable.cancel();
    // 取消必须在真实文件 I/O 之前同步反映到界面状态，避免按钮点击后仍显示旧进度。
    expect(cancellable.state.phase, BackgroundUpdatePhase.cancelled);
    expect(cancellable.state.receivedBytes, 0);
    expect(cancellable.state.isBusy, isFalse);
    await cancelling;
    expect(cancellable.state.phase, BackgroundUpdatePhase.cancelled);
    await _waitFor(() => !File(partPath).existsSync(),
        reason: 'cancelled task removes .part asynchronously');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(BackgroundUpdateState.fromJson(secondStore.value!)!.phase,
        BackgroundUpdatePhase.cancelled);
    cancellable.dispose();
  });

  test('仅接受比当前版本更新的应用内安装包；缺少摘要时不联网', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final _InstallerBridge bridge = _InstallerBridge();
    final _Client client = _Client((http.BaseRequest request, int call) async {
      fail('不应发起网络请求');
    });
    final BackgroundUpdateManager manager = managerFor(client, store, bridge);
    await manager.start(ReleaseInfo(
      tag: 'v${AppMeta.version}',
      pageUrl: AppMeta.releasesUrl,
      notes: '',
      assets: const <String, String>{
        'lvyu-android-0.9.8.apk': 'https://example.com/a.apk',
      },
    ));
    expect(manager.state.failure, AppUpdateFailure.notNewer);

    final UpdateChecker checker = UpdateChecker(
      currentVersion: '0.9.9',
      client: _StaticClient('''
{"tag_name":"v0.10.0","html_url":"https://github.com/Tsi-K/lvyu/releases/tag/v0.10.0","body":"notes","assets":[{"name":"lvyu-windows-setup-0.10.0.exe","browser_download_url":"https://github.com/Tsi-K/lvyu/releases/download/v0.10.0/lvyu-windows-setup-0.10.0.exe"}]}
'''),
    );
    final ReleaseInfo? windows = await checker.latest();
    final BackgroundUpdateManager winManager = BackgroundUpdateManager(
      client: _Client((http.BaseRequest request, int call) async {
        fail('Windows 无摘要不得下载');
      }),
      windowsBridge: _NeverWindowsBridge(),
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
      store: MemoryJsonStore(),
    );
    await winManager.start(windows!);
    expect(winManager.state.failure, AppUpdateFailure.missingDigest);
    expect(client.requests, isEmpty);
    await winManager.retry();
    expect(winManager.state.failure, AppUpdateFailure.missingDigest);
    expect(client.requests, isEmpty, reason: '失败态重试也不能绕过 Windows 缺少摘要的安全检查');
    manager.dispose();
    winManager.dispose();
  });

  test('已经升级到目标版本后，重启会清理旧的待安装任务和缓存文件', () async {
    final File cached = File('${temp.path}${Platform.pathSeparator}updates'
        '${Platform.pathSeparator}lvyu-0.9.8.apk');
    await cached.parent.create(recursive: true);
    await cached.writeAsBytes(bytes, flush: true);
    final MemoryJsonStore store = MemoryJsonStore(jsonEncode(<String, Object?>{
      'schema': 1,
      'phase': 'installPrompted',
      'version': AppMeta.version,
      'tag': 'v${AppMeta.version}',
      'assetUrl':
          'https://github.com/Tsi-K/lvyu/releases/download/v0.9.8/lvyu-android-0.9.8.apk',
      'expectedSha256': '',
      'totalBytes': bytes.length,
      'receivedBytes': bytes.length,
      'partPath': '',
      'finalPath': cached.path,
      'detail': '',
      'updatedAt': 1,
    }));
    final BackgroundUpdateManager manager = BackgroundUpdateManager(
      client: _Client((http.BaseRequest request, int call) async {
        fail('升级完成后不应再下载');
      }),
      bridge: _InstallerBridge(),
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
      store: store,
    );
    await manager.restore();
    expect(manager.state.phase, BackgroundUpdatePhase.idle);
    expect(manager.state.isActive, isFalse);
    expect(store.value, isNull);
    expect(await cached.exists(), isFalse);
    manager.dispose();
  });

  test('Windows 持久化任务缺摘要或来源不可信时，恢复与重试都不发起请求', () async {
    final _Client client = _Client((http.BaseRequest request, int call) async {
      fail('无效的 Windows 后台任务不应联网');
    });
    final MemoryJsonStore missingDigest =
        MemoryJsonStore(jsonEncode(<String, Object?>{
      'schema': 1,
      'phase': 'paused',
      'version': '0.10.0',
      'tag': 'v0.10.0',
      'assetUrl':
          'https://github.com/Tsi-K/lvyu/releases/download/v0.10.0/lvyu-windows-setup-0.10.0.exe',
      'expectedSha256': '',
      'totalBytes': 0,
      'receivedBytes': 0,
      'partPath': '',
      'finalPath': '',
      'detail': '',
      'updatedAt': 1,
    }));
    final BackgroundUpdateManager first = BackgroundUpdateManager(
      client: client,
      windowsBridge: _NeverWindowsBridge(),
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
      store: missingDigest,
    );
    await first.restore();
    expect(first.state.failure, AppUpdateFailure.missingDigest);
    await first.resume();
    await first.retry();
    expect(first.state.failure, AppUpdateFailure.missingDigest);
    expect(client.requests, isEmpty);
    first.dispose();

    final MemoryJsonStore badSource =
        MemoryJsonStore(jsonEncode(<String, Object?>{
      'schema': 1,
      'phase': 'paused',
      'version': '0.10.0',
      'tag': 'v0.10.0',
      'assetUrl': 'https://example.com/lvyu-windows-setup-0.10.0.exe',
      'expectedSha256':
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      'totalBytes': 0,
      'receivedBytes': 0,
      'partPath': '',
      'finalPath': '',
      'detail': '',
      'updatedAt': 1,
    }));
    final BackgroundUpdateManager second = BackgroundUpdateManager(
      client: client,
      windowsBridge: _NeverWindowsBridge(),
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
      store: badSource,
    );
    await second.restore();
    expect(second.state.failure, AppUpdateFailure.untrustedSource);
    await second.resume();
    await second.retry();
    expect(second.state.failure, AppUpdateFailure.untrustedSource);
    expect(client.requests, isEmpty);
    second.dispose();
  });

  test('GitHub 302 → release-assets 的断点续传：两跳都保留 Range，最终 206 校验成功且不持久化临时签名地址', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final _InstallerBridge bridge = _InstallerBridge();
    final StreamController<List<int>> first = StreamController<List<int>>();
    addTearDown(first.close);
    const String signedUrl =
        'https://release-assets.githubusercontent.com/github-production-release-asset/1479584869/b40631b5?sp=r&sr=b&se=2026-12-23T08%3A27%3A58Z&sig=short-lived-token';
    final _Client client = _Client((http.BaseRequest request, int call) async {
      if (call == 1) {
        return http.StreamedResponse(first.stream, 200,
            contentLength: bytes.length, request: request);
      }
      if (call == 2) {
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          302,
          headers: <String, String>{'location': signedUrl},
          request: request,
        );
      }
      expect(request.url.host, 'release-assets.githubusercontent.com');
      expect(request.url.queryParameters['sig'], 'short-lived-token');
      final int offset = int.parse(
          (request.headers['Range'] ?? '').split('=')[1].replaceFirst('-', ''));
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes.sublist(offset)),
        206,
        contentLength: bytes.length - offset,
        headers: <String, String>{
          'content-range': 'bytes $offset-${bytes.length - 1}/${bytes.length}',
          'content-type': 'application/vnd.android.package-archive',
        },
        request: request,
      );
    });
    final BackgroundUpdateManager manager = managerFor(client, store, bridge);
    final Future<void> started = manager.start(_release(bytes));
    await _waitFor(() => manager.state.totalBytes == bytes.length,
        reason: 'response headers');
    final int half = bytes.length ~/ 2;
    first.add(bytes.sublist(0, half));
    await _waitFor(() => manager.state.receivedBytes == half,
        reason: 'first half');
    await manager.pause();
    expect(manager.state.phase, BackgroundUpdatePhase.paused);

    await manager.resume();
    await started.timeout(const Duration(seconds: 5));
    await _waitFor(() => manager.state.phase == BackgroundUpdatePhase.ready,
        reason: 'ready after redirected resume');

    expect(client.requests, hasLength(3));
    expect(client.requests[1].followRedirects, isFalse);
    expect(client.requests[2].followRedirects, isFalse);
    expect(client.ranges[1], 'bytes=$half-');
    expect(client.ranges[2], 'bytes=$half-',
        reason: 'Range 必须在 302 之后的 release-assets 请求上仍然存在');
    for (final http.BaseRequest request in client.requests.sublist(1)) {
      expect(request.headers['Accept'], 'application/octet-stream');
      expect(request.headers['Accept-Encoding'], 'identity');
      expect(request.headers['User-Agent'], startsWith('Lvyu-Updater/'));
    }
    expect(await File(manager.state.finalPath).readAsBytes(), bytes);
    expect(manager.state.phase, BackgroundUpdatePhase.ready);
    expect(manager.state.assetUrl,
        'https://example.com/lvyu-android-0.10.0.apk',
        reason: '持久化的是稳定资产地址，而不是会过期的签名重定向地址');
    expect(store.value, isNot(contains('release-assets.githubusercontent.com')));
    manager.dispose();
  });

  test('重定向到明文地址时后台下载按服务器错误失败并清理空残包', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final _InstallerBridge bridge = _InstallerBridge();
    final _Client client = _Client((http.BaseRequest request, int call) async {
      return http.StreamedResponse(
        const Stream<List<int>>.empty(),
        302,
        headers: <String, String>{
          'location': 'http://release-assets.example.com/lvyu.apk',
        },
        request: request,
      );
    });
    final BackgroundUpdateManager manager = managerFor(client, store, bridge);
    await manager.start(_release(bytes));
    expect(manager.state.phase, BackgroundUpdatePhase.failed);
    expect(manager.state.failure, AppUpdateFailure.server);
    expect(manager.state.detail, contains('insecure redirect'));
    expect(client.requests, hasLength(1));
    expect(bridge.installCalls, 0);
    final Directory updates =
        Directory('${temp.path}${Platform.pathSeparator}updates');
    if (await updates.exists()) {
      expect(await updates.list().toList(), isEmpty);
    }
    manager.dispose();
  });
}

class _StaticClient extends http.BaseClient {
  _StaticClient(this.body);
  final String body;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      200,
      headers: <String, String>{
        'content-type': 'application/json; charset=utf-8'
      },
      request: request,
    );
  }
}

class _NeverWindowsBridge implements WindowsInstallerBridge {
  @override
  Future<WindowsInstallResult> verifyAndLaunch(
      WindowsInstallerRequest request) {
    throw UnimplementedError();
  }
}
