@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/ai/ayou_cancel_token.dart';
import 'package:luyu/ai/ayou_chat_models.dart';
import 'package:luyu/ai/ayou_model_store.dart';
import 'package:luyu/ai/ayou_model_store_io.dart';

void main() {
  final Uint8List payload = Uint8List.fromList(
      List<int>.generate(96 * 1024, (int i) => (i * 31 + 11) % 251));
  final String payloadSha = sha256.convert(payload).toString();

  AyouChatModelSpec specFor(Uint8List bytes) => AyouChatModelSpec(
        id: 'tiny-test-model',
        displayName: 'Tiny Test',
        shortDescription: 'unit test fixture',
        repository: 'owner/repo',
        revision: 'abc123',
        fileName: 'tiny.gguf',
        bytes: bytes.length,
        sha256: sha256.convert(bytes).toString(),
        licenseName: 'MIT',
        licenseUrl: 'https://example.invalid/license',
        parameterLabel: 'tiny',
        quantization: 'none',
      );

  late Directory temp;
  late HttpServer server;
  late List<String> requests;
  bool corrupt = false;
  bool notFound = false;
  bool stallBody = false;
  Completer<void>? bodyStarted;
  Completer<void>? stallGate;

  setUp(() async {
    requests = <String>[];
    corrupt = false;
    notFound = false;
    stallBody = false;
    bodyStarted = null;
    stallGate = null;
    temp = await Directory.systemTemp.createTemp('luyu_ai_store_test_');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest request) async {
      requests.add(request.uri.path);
      const String expected = '/owner/repo/resolve/abc123/tiny.gguf';
      if (notFound || request.uri.path != expected) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      final Uint8List data = Uint8List.fromList(payload);
      if (corrupt) {
        data[data.length - 1] ^= 0xff;
      }
      request.response.statusCode = HttpStatus.ok;
      request.response.headers.contentLength = data.length;
      if (stallBody) {
        final int first = data.length ~/ 2;
        request.response.add(data.sublist(0, first));
        await request.response.flush();
        bodyStarted?.complete();
        await stallGate?.future;
        try {
          request.response.add(data.sublist(first));
          await request.response.close();
        } on Object {
          // Client aborted the request after cancellation.
        }
        return;
      }
      request.response.add(data);
      await request.response.close();
    });
  });

  tearDown(() async {
    stallGate?.complete();
    await server.close(force: true);
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  String hostOf(HttpServer value) => 'http://127.0.0.1:${value.port}';

  IoAyouModelStore storeWith(List<String> hosts) => IoAyouModelStore(
        rootDir: temp,
        hosts: hosts,
        headerTimeout: const Duration(seconds: 2),
        idleTimeout: const Duration(milliseconds: 250),
        cancelPollInterval: const Duration(milliseconds: 15),
      );

  test('流式下载 → 长度/SHA-256 校验 → 写清单；二次调用不再联网', () async {
    final AyouChatModelSpec spec = specFor(payload);
    final IoAyouModelStore store = storeWith(<String>[hostOf(server)]);
    final List<Map<String, int>> progress = <Map<String, int>>[];
    final String path = await store.download(
      spec,
      onProgress: (int received, int total) =>
          progress.add(<String, int>{'received': received, 'total': total}),
      cancelToken: AyouCancellationToken(),
    );
    expect(requests.length, 1);
    expect(progress, isNotEmpty);
    expect(progress.last,
        <String, int>{'received': payload.length, 'total': payload.length});
    expect(await File(path).length(), payload.length);
    expect(await store.isInstalled(spec), isTrue);
    expect(await store.resolve(spec), path);
    final File manifest = File(
        '${File(path).parent.path}${Platform.pathSeparator}${IoAyouModelStore.manifestName}');
    expect(await manifest.exists(), isTrue);
    expect(await manifest.readAsString(), contains(spec.sha256));
    expect(await manifest.readAsString(), contains('"schema":1'));

    // 已安装：再次 download 直接返回，不发网络请求。
    final String again = await store.download(
      spec,
      onProgress: (int received, int total) {},
      cancelToken: AyouCancellationToken(),
    );
    expect(again, path);
    expect(requests.length, 1);
  });

  test('文件完整但清单丢失时校验后复用，不重新下载', () async {
    final AyouChatModelSpec spec = specFor(payload);
    final IoAyouModelStore store = storeWith(<String>[hostOf(server)]);
    final String path = await store.download(
      spec,
      onProgress: (int received, int total) {},
      cancelToken: AyouCancellationToken(),
    );
    final File manifest = File(
        '${File(path).parent.path}${Platform.pathSeparator}${IoAyouModelStore.manifestName}');
    await manifest.delete();
    expect(await store.isInstalled(spec), isFalse);
    expect(await store.resolve(spec), isNull);

    final String reused = await store.download(
      spec,
      onProgress: (int received, int total) {},
      cancelToken: AyouCancellationToken(),
    );
    expect(reused, path);
    expect(requests.length, 1);
    expect(await store.isInstalled(spec), isTrue);
  });

  test('内容损坏但长度相同：拒绝发布文件与清单', () async {
    corrupt = true;
    final AyouChatModelSpec spec = specFor(payload);
    final IoAyouModelStore store = storeWith(<String>[hostOf(server)]);
    await expectLater(
      store.download(
        spec,
        onProgress: (int received, int total) {},
        cancelToken: AyouCancellationToken(),
      ),
      throwsA(isA<AyouModelStoreException>()
          .having((AyouModelStoreException e) => e.code, 'code', 'integrity')),
    );
    final Directory modelDir =
        Directory('${temp.path}${Platform.pathSeparator}${spec.id}');
    expect(
        await File('${modelDir.path}${Platform.pathSeparator}${spec.fileName}')
            .exists(),
        isFalse);
    expect(
        await File(
                '${modelDir.path}${Platform.pathSeparator}${IoAyouModelStore.manifestName}')
            .exists(),
        isFalse);
    expect(
        await modelDir
            .list()
            .where((FileSystemEntity e) => e.path.endsWith('.part'))
            .isEmpty,
        isTrue);
    expect(await store.isInstalled(spec), isFalse);
  });

  test('下载后文件被篡改：resolve 重新核对 SHA-256 并作废清单', () async {
    final AyouChatModelSpec spec = specFor(payload);
    final IoAyouModelStore store = storeWith(<String>[hostOf(server)]);
    final String path = await store.download(
      spec,
      onProgress: (int received, int total) {},
      cancelToken: AyouCancellationToken(),
    );
    final File file = File(path);
    final Uint8List tampered = await file.readAsBytes();
    tampered[100] ^= 0xff;
    await file.writeAsBytes(tampered, flush: true);

    // Cheap manifest+length check may still pass, but resolve() must not.
    expect(await store.resolve(spec), isNull);
    expect(await store.isInstalled(spec), isFalse);
    expect(
        await File(
                '${file.parent.path}${Platform.pathSeparator}${IoAyouModelStore.manifestName}')
            .exists(),
        isFalse);
  });

  test('取消下载：快速抛出 cancelled，清理 .part，无最终文件', () async {
    stallBody = true;
    bodyStarted = Completer<void>();
    stallGate = Completer<void>();
    final AyouChatModelSpec spec = specFor(payload);
    final IoAyouModelStore store = storeWith(<String>[hostOf(server)]);
    final AyouCancellationToken token = AyouCancellationToken();
    final Future<String> future = store.download(
      spec,
      onProgress: (int received, int total) {},
      cancelToken: token,
    );
    await bodyStarted!.future.timeout(const Duration(seconds: 3));
    final Stopwatch watch = Stopwatch()..start();
    token.cancel();
    await expectLater(
      future,
      throwsA(isA<AyouModelStoreException>()
          .having((AyouModelStoreException e) => e.code, 'code', 'cancelled')),
    );
    watch.stop();
    expect(watch.elapsedMilliseconds, lessThan(1500));
    final Directory modelDir =
        Directory('${temp.path}${Platform.pathSeparator}${spec.id}');
    final List<FileSystemEntity> left = await modelDir.list().toList();
    expect(
        left.where((FileSystemEntity e) => e.path.endsWith('.part')), isEmpty);
    expect(
        await File('${modelDir.path}${Platform.pathSeparator}${spec.fileName}')
            .exists(),
        isFalse);
    expect(await store.isInstalled(spec), isFalse);
  });

  test('数据流中途静默超时：不无限等待，清理半成品', () async {
    stallBody = true;
    bodyStarted = Completer<void>();
    stallGate = Completer<void>();
    final AyouChatModelSpec spec = specFor(payload);
    final IoAyouModelStore store = storeWith(<String>[hostOf(server)]);
    final Stopwatch watch = Stopwatch()..start();
    await expectLater(
      store.download(
        spec,
        onProgress: (int received, int total) {},
        cancelToken: AyouCancellationToken(),
      ),
      throwsA(isA<AyouModelStoreException>()
          .having((AyouModelStoreException e) => e.code, 'code', 'download')),
    );
    watch.stop();
    expect(watch.elapsedMilliseconds, lessThan(2500));
    final Directory modelDir =
        Directory('${temp.path}${Platform.pathSeparator}${spec.id}');
    expect(
        await modelDir
            .list()
            .where((FileSystemEntity e) => e.path.endsWith('.part'))
            .isEmpty,
        isTrue);
    expect(await store.isInstalled(spec), isFalse);
  });

  test('首个下载源 404 时自动切换下一个源', () async {
    final HttpServer backup =
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    backup.listen((HttpRequest request) async {
      requests.add('backup:${request.uri.path}');
      request.response.statusCode = HttpStatus.ok;
      request.response.add(payload);
      await request.response.close();
    });
    addTearDown(() => backup.close(force: true));
    notFound = true;
    final AyouChatModelSpec spec = specFor(Uint8List.fromList(payload));
    final IoAyouModelStore store =
        storeWith(<String>[hostOf(server), hostOf(backup)]);
    final String path = await store.download(
      spec,
      onProgress: (int received, int total) {},
      cancelToken: AyouCancellationToken(),
    );
    expect(await File(path).length(), payload.length);
    expect(requests.where((String r) => r.startsWith('backup:')), hasLength(1));
    expect(await store.resolve(spec), path);
  });

  test('拒绝非本机回环的明文 HTTP 模型源', () async {
    final AyouChatModelSpec spec = specFor(Uint8List.fromList(payload));
    final IoAyouModelStore store = storeWith(<String>['http://example.com']);
    await expectLater(
      store.download(
        spec,
        onProgress: (int received, int total) {},
        cancelToken: AyouCancellationToken(),
      ),
      throwsA(isA<AyouModelStoreException>()
          .having((AyouModelStoreException e) => e.code, 'code', 'download')
          .having((AyouModelStoreException e) => e.message, 'message',
              contains('HTTPS'))),
    );
    expect(requests, isEmpty);
  });

  test('目录删除幂等；不存在目录不报错', () async {
    final AyouChatModelSpec spec = specFor(Uint8List.fromList(payload));
    final IoAyouModelStore store = storeWith(<String>[hostOf(server)]);
    await store.remove(spec);
    await store.download(
      spec,
      onProgress: (int received, int total) {},
      cancelToken: AyouCancellationToken(),
    );
    await store.remove(spec);
    expect(await store.isInstalled(spec), isFalse);
    await store.remove(spec);
  });

  test('目录清单与模型规格不符时不视为已安装', () async {
    final AyouChatModelSpec spec = specFor(Uint8List.fromList(payload));
    final IoAyouModelStore store = storeWith(<String>[hostOf(server)]);
    await store.download(
      spec,
      onProgress: (int received, int total) {},
      cancelToken: AyouCancellationToken(),
    );
    final AyouChatModelSpec other = AyouChatModelSpec(
      id: spec.id,
      displayName: spec.displayName,
      shortDescription: spec.shortDescription,
      repository: spec.repository,
      revision: spec.revision,
      fileName: spec.fileName,
      bytes: spec.bytes,
      sha256:
          payloadSha.replaceRange(0, 1, payloadSha.startsWith('a') ? 'b' : 'a'),
      licenseName: spec.licenseName,
      licenseUrl: spec.licenseUrl,
      parameterLabel: spec.parameterLabel,
      quantization: spec.quantization,
    );
    expect(await store.isInstalled(other), isFalse);
    expect(await store.resolve(other), isNull);
  });
}
