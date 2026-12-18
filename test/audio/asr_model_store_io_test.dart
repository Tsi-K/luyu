@TestOn('vm')
library;

import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/asr/asr_model_store.dart';
import 'package:luyu/audio/asr/asr_models.dart';

void main() {
  // 64 KiB「模型」+ 几十字节词表：真实走 HTTP、流式写盘、SHA-256 校验与原子重命名，
  // 只是文件小，不需要下载 82 MB。
  final Uint8List modelBytes = Uint8List.fromList(
    List<int>.generate(64 * 1024, (int i) => (i * 31 + 7) % 251),
  );
  final Uint8List tokensBytes =
      Uint8List.fromList(utf8.encode('a 1\nb 2\nc 3\n'));
  String hex(Uint8List bytes) => sha256.convert(bytes).toString();

  final AsrModelSpec spec = AsrModelSpec(
    id: 'tiny-test',
    family: AsrModelFamily.paraformer,
    repository: 'owner/repo',
    revision: 'main',
    parameterLabel: 'test',
    files: <AsrModelFile>[
      AsrModelFile(
        name: 'model.int8.onnx',
        remotePath: 'model.int8.onnx',
        bytes: modelBytes.length,
        sha256: hex(modelBytes),
      ),
      AsrModelFile(
        name: 'tokens.txt',
        remotePath: 'tokens.txt',
        bytes: tokensBytes.length,
        sha256: hex(tokensBytes),
      ),
    ],
  );

  late HttpServer server;
  late Directory temp;
  late List<String> requested;
  bool corrupt = false;
  bool notFound = false;
  bool stallModelBody = false;
  Completer<void>? stallGate;
  Completer<void>? bodyStarted;

  setUp(() async {
    requested = <String>[];
    corrupt = false;
    notFound = false;
    stallModelBody = false;
    stallGate = null;
    bodyStarted = null;
    temp = await Directory.systemTemp.createTemp('luyu_asr_store_test_');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest request) async {
      requested.add(request.uri.path);
      final String path = request.uri.path;
      if (path.startsWith('/hang/')) {
        // 模拟连上以后对端一直不回响应头：不能无限等待，应超时换下一个源。
        await stallGate?.future;
        return;
      }
      if (path.startsWith('/redirect/')) {
        request.response.statusCode = HttpStatus.temporaryRedirect;
        request.response.headers.set(
          HttpHeaders.locationHeader,
          path.replaceFirst('/redirect/', '/'),
        );
        await request.response.close();
        return;
      }
      const String prefix = '/owner/repo/resolve/main/';
      if (notFound || !path.startsWith(prefix)) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      final String name = path.substring(prefix.length);
      if (name == 'model.int8.onnx') {
        final List<int> data = List<int>.from(modelBytes);
        if (corrupt) {
          data[data.length - 1] ^= 0xff;
        }
        request.response.statusCode = HttpStatus.ok;
        if (stallModelBody) {
          // 模拟下载到一半网络卡住：先发一部分，之后不再发也不关闭。
          request.response.add(data.sublist(0, 4096));
          await request.response.flush();
          bodyStarted?.complete();
          await stallGate?.future;
          return;
        }
        request.response.add(data);
      } else if (name == 'tokens.txt') {
        request.response.statusCode = HttpStatus.ok;
        request.response.add(tokensBytes);
      } else {
        request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });
  });

  tearDown(() async {
    if (stallGate != null && !stallGate!.isCompleted) {
      stallGate!.complete();
    }
    await server.close(force: true);
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  IoAsrModelStore makeStore({Directory? root, List<String>? hosts}) {
    return IoAsrModelStore(
      rootDir:
          root ?? Directory('${temp.path}${Platform.pathSeparator}asr_models'),
      hosts: hosts ?? <String>['http://127.0.0.1:${server.port}'],
      cancelPollInterval: const Duration(milliseconds: 20),
    );
  }

  Future<List<String>> listFiles(Directory dir) async {
    if (!await dir.exists()) {
      return <String>[];
    }
    return dir
        .list(recursive: true)
        .where((FileSystemEntity e) => e is File)
        .map((FileSystemEntity e) => e.uri.pathSegments.last)
        .toList();
  }

  test('流式下载 → SHA-256 校验 → 原子落盘 → 清单复用 → 删除', () async {
    final IoAsrModelStore store = makeStore();
    expect(await store.isInstalled(spec), isFalse);
    expect(await store.resolve(spec), isNull);

    final List<int> progress = <int>[];
    final AsrInstalledModel installed = await store.download(
      spec,
      onProgress: (int received, int total) {
        expect(total, spec.totalBytes);
        progress.add(received);
      },
      isCancelled: () => false,
    );

    expect(requested, <String>[
      '/owner/repo/resolve/main/model.int8.onnx',
      '/owner/repo/resolve/main/tokens.txt',
    ]);
    // 进度单调不减，最终到达总量；至少有一次中间进度（流式分块）。
    expect(progress, isNotEmpty);
    for (int i = 1; i < progress.length; i++) {
      expect(progress[i], greaterThanOrEqualTo(progress[i - 1]));
    }
    expect(progress.last, spec.totalBytes);
    expect(progress.any((int r) => r > 0 && r < spec.totalBytes), isTrue);

    final Directory modelDir = Directory(
        '${temp.path}${Platform.pathSeparator}asr_models${Platform.pathSeparator}${spec.id}');
    expect(
        await listFiles(modelDir),
        unorderedEquals(
            <String>['model.int8.onnx', 'tokens.txt', 'asr-manifest.json']));
    final String modelPath = installed.paths['model.int8.onnx']!;
    final String tokensPath = installed.paths['tokens.txt']!;
    expect(modelPath, contains('asr_models'));
    expect(await File(modelPath).readAsBytes(), modelBytes);
    expect(await File(tokensPath).readAsBytes(), tokensBytes);
    expect(installed.bytesByPath, isNull);
    expect(await store.isInstalled(spec), isTrue);

    // 已安装：再次 download 直接复用，不再发请求。
    final List<int> again = <int>[];
    final AsrInstalledModel reused = await store.download(
      spec,
      onProgress: (int r, int t) => again.add(r),
      isCancelled: () => false,
    );
    expect(requested, hasLength(2));
    expect(again, <int>[spec.totalBytes]);
    expect(reused.paths['model.int8.onnx'], modelPath);

    // 新实例（模拟 App 重启）只凭清单与文件长度即可判断已安装。
    final IoAsrModelStore restarted = makeStore();
    expect(await restarted.isInstalled(spec), isTrue);
    expect((await restarted.resolve(spec))!.paths['tokens.txt'], tokensPath);

    await restarted.remove(spec);
    expect(await restarted.isInstalled(spec), isFalse);
    expect(await modelDir.exists(), isFalse);
    await restarted.remove(spec); // 再删一次静默成功
  });

  test('SHA-256 不符：抛 checksum，不留下正式文件或 .part', () async {
    corrupt = true;
    final IoAsrModelStore store = makeStore();
    await expectLater(
      store.download(spec,
          onProgress: (int r, int t) {}, isCancelled: () => false),
      throwsA(isA<AsrException>()
          .having((AsrException e) => e.kind, 'kind', AsrFailureKind.checksum)),
    );
    expect(await store.isInstalled(spec), isFalse);
    final Directory modelDir = Directory(
        '${temp.path}${Platform.pathSeparator}asr_models${Platform.pathSeparator}${spec.id}');
    final List<String> files = await listFiles(modelDir);
    expect(files.where((String f) => f.endsWith('.part')), isEmpty);
    expect(files.contains('model.int8.onnx'), isFalse);
    expect(requested, hasLength(1), reason: '模型校验失败后不应继续下载 tokens');
  });

  test('HTTP 404：抛 download，无残留文件', () async {
    notFound = true;
    final IoAsrModelStore store = makeStore();
    await expectLater(
      store.download(spec,
          onProgress: (int r, int t) {}, isCancelled: () => false),
      throwsA(isA<AsrException>()
          .having((AsrException e) => e.kind, 'kind', AsrFailureKind.download)),
    );
    expect(await store.isInstalled(spec), isFalse);
    final Directory modelDir = Directory(
        '${temp.path}${Platform.pathSeparator}asr_models${Platform.pathSeparator}${spec.id}');
    expect(
        (await listFiles(modelDir))
            .where((String f) => f.endsWith('.part') || f.endsWith('.onnx')),
        isEmpty);
  });

  test('第一个下载源失败（404）会自动回退到下一个源', () async {
    final IoAsrModelStore store = makeStore(hosts: <String>[
      'http://127.0.0.1:${server.port}/broken-mirror',
      'http://127.0.0.1:${server.port}',
    ]);
    await store.download(spec,
        onProgress: (int r, int t) {}, isCancelled: () => false);
    expect(await store.isInstalled(spec), isTrue);
    expect(requested, <String>[
      '/broken-mirror/owner/repo/resolve/main/model.int8.onnx',
      '/owner/repo/resolve/main/model.int8.onnx',
      '/broken-mirror/owner/repo/resolve/main/tokens.txt',
      '/owner/repo/resolve/main/tokens.txt',
    ]);
  });

  test('取消下载：抛 cancelled，不发请求也不留文件', () async {
    final IoAsrModelStore store = makeStore();
    await expectLater(
      store.download(spec,
          onProgress: (int r, int t) {}, isCancelled: () => true),
      throwsA(isA<AsrException>().having(
          (AsrException e) => e.kind, 'kind', AsrFailureKind.cancelled)),
    );
    expect(requested, isEmpty);
    expect(await store.isInstalled(spec), isFalse);
  });

  test('文件被改短或清单被改：isInstalled 变 false，重新下载会修复', () async {
    final IoAsrModelStore store = makeStore();
    final AsrInstalledModel installed = await store.download(spec,
        onProgress: (int r, int t) {}, isCancelled: () => false);
    final File modelFile = File(installed.paths['model.int8.onnx']!);
    await modelFile.writeAsBytes(modelBytes.sublist(0, 100));
    expect(await store.isInstalled(spec), isFalse);

    await store.download(spec,
        onProgress: (int r, int t) {}, isCancelled: () => false);
    expect(await store.isInstalled(spec), isTrue);
    expect(await modelFile.readAsBytes(), modelBytes);
    final Directory dir = modelFile.parent;
    final File manifest =
        File('${dir.path}${Platform.pathSeparator}asr-manifest.json');
    await manifest
        .writeAsString('{"schema":1,"modelId":"someone-else","files":{}}');
    expect(await store.isInstalled(spec), isFalse);
  });

  test('目录里已有完整且哈希正确的文件（上次没来得及写清单）会复用，不重复下载', () async {
    final Directory root =
        Directory('${temp.path}${Platform.pathSeparator}asr_models');
    final Directory dir =
        Directory('${root.path}${Platform.pathSeparator}${spec.id}');
    await dir.create(recursive: true);
    await File('${dir.path}${Platform.pathSeparator}model.int8.onnx')
        .writeAsBytes(modelBytes);
    final IoAsrModelStore store = makeStore(root: root);
    expect(await store.isInstalled(spec), isFalse);
    await store.download(spec,
        onProgress: (int r, int t) {}, isCancelled: () => false);
    expect(requested, <String>['/owner/repo/resolve/main/tokens.txt']);
    expect(await store.isInstalled(spec), isTrue);
  });

  test('下载中途卡住时取消：及时中止连接、抛 cancelled 并清理 .part', () async {
    stallModelBody = true;
    stallGate = Completer<void>();
    bodyStarted = Completer<void>();
    final IoAsrModelStore store = makeStore();
    bool cancelled = false;
    final Future<AsrInstalledModel> future = store.download(
      spec,
      onProgress: (int r, int t) {},
      isCancelled: () => cancelled,
    );
    await bodyStarted!.future.timeout(const Duration(seconds: 3));
    final Stopwatch watch = Stopwatch()..start();
    cancelled = true;
    await expectLater(
      future.timeout(const Duration(seconds: 2)),
      throwsA(isA<AsrException>().having(
          (AsrException e) => e.kind, 'kind', AsrFailureKind.cancelled)),
    );
    expect(watch.elapsedMilliseconds, lessThan(1500));
    final Directory modelDir = Directory(
        '${temp.path}${Platform.pathSeparator}asr_models${Platform.pathSeparator}${spec.id}');
    expect(
        (await listFiles(modelDir)).where((String f) => f.endsWith('.part')),
        isEmpty);
    expect(await store.isInstalled(spec), isFalse);
  });

  test('首个下载源只连不回响应头：按响应头超时切换下一个源', () async {
    stallGate = Completer<void>();
    final IoAsrModelStore store = IoAsrModelStore(
      rootDir: Directory('${temp.path}${Platform.pathSeparator}asr_models'),
      hosts: <String>[
        'http://127.0.0.1:${server.port}/hang',
        'http://127.0.0.1:${server.port}',
      ],
      headerTimeout: const Duration(milliseconds: 250),
      cancelPollInterval: const Duration(milliseconds: 20),
    );
    await store
        .download(spec,
            onProgress: (int r, int t) {}, isCancelled: () => false)
        .timeout(const Duration(seconds: 4));
    expect(await store.isInstalled(spec), isTrue);
    expect(requested.first, startsWith('/hang/'));
    expect(requested, contains('/owner/repo/resolve/main/model.int8.onnx'));
  });

  test('重定向下载源（307）自动跟随并完成校验', () async {
    final IoAsrModelStore store = makeStore(hosts: <String>[
      'http://127.0.0.1:${server.port}/redirect',
    ]);
    await store.download(spec,
        onProgress: (int r, int t) {}, isCancelled: () => false);
    expect(await store.isInstalled(spec), isTrue);
    expect(requested.first, startsWith('/redirect/'));
  });

  test('落盘失败归为 storage 且不误当网络错误重试其它源', () async {
    final Directory modelDir = Directory(
        '${temp.path}${Platform.pathSeparator}asr_models${Platform.pathSeparator}${spec.id}');
    // 在正式文件名位置放一个同名目录，令最后的原子重命名必然失败。
    await Directory('${modelDir.path}${Platform.pathSeparator}model.int8.onnx')
        .create(recursive: true);
    final IoAsrModelStore store = makeStore(hosts: <String>[
      'http://127.0.0.1:${server.port}',
      'http://127.0.0.1:${server.port}',
    ]);
    await expectLater(
      store.download(spec,
          onProgress: (int r, int t) {}, isCancelled: () => false),
      throwsA(isA<AsrException>().having(
          (AsrException e) => e.kind, 'kind', AsrFailureKind.storage)),
    );
    expect(requested, hasLength(1));
    expect(
        (await listFiles(modelDir)).where((String f) => f.endsWith('.part')),
        isEmpty);
  });

  test('非本机回环的明文 http 下载源被拒绝，要求 HTTPS', () async {
    final IoAsrModelStore store = makeStore(hosts: <String>[
      'http://insecure.invalid',
    ]);
    await expectLater(
      store.download(spec,
          onProgress: (int r, int t) {}, isCancelled: () => false),
      throwsA(isA<AsrException>()
          .having((AsrException e) => e.kind, 'kind', AsrFailureKind.download)
          .having((AsrException e) => e.message, 'message', contains('HTTPS'))),
    );
    expect(requested, isEmpty);
  });
}
