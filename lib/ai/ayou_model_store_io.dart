import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import 'ayou_cancel_token.dart';
import 'ayou_chat_models.dart';
import 'ayou_model_store.dart';

/// Native (Windows / Android / iOS / macOS / Linux) on-demand model store.
///
/// Layout: `<app support>/ai_models/<modelId>/`
///   - the single verified `.gguf` file;
///   - `ai-model-manifest.json` written only after length + SHA-256 pass.
///
/// Downloads stream to a uniquely named `.part` file, hash while writing,
/// then rename atomically. Nothing is handed to the runtime until verified.
class IoAyouModelStore implements AyouModelStore {
  IoAyouModelStore({
    Directory? rootDir,
    List<String>? hosts,
    this.headerTimeout = const Duration(seconds: 25),
    this.idleTimeout = const Duration(seconds: 30),
    this.cancelPollInterval = const Duration(milliseconds: 80),
  })  : _rootDirOverride = rootDir,
        _hosts = hosts;

  final Directory? _rootDirOverride;

  /// Test/self-host mirror override. Production uses [ayouModelDownloadHosts].
  final List<String>? _hosts;
  final Duration headerTimeout;
  final Duration idleTimeout;
  final Duration cancelPollInterval;

  static const String manifestName = 'ai-model-manifest.json';
  static const int manifestSchema = 1;

  Directory? _root;

  Future<Directory> _rootDir() async {
    final Directory? existing = _root;
    if (existing != null) {
      return existing;
    }
    Directory dir;
    if (_rootDirOverride != null) {
      dir = _rootDirOverride;
    } else {
      final Directory support = await getApplicationSupportDirectory();
      dir = Directory('${support.path}${Platform.pathSeparator}ai_models');
    }
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _root = dir;
    return dir;
  }

  Future<Directory> _dirFor(AyouChatModelSpec spec) async {
    final Directory root = await _rootDir();
    return Directory('${root.path}${Platform.pathSeparator}${spec.id}');
  }

  Future<File> _fileFor(AyouChatModelSpec spec) async {
    final Directory dir = await _dirFor(spec);
    return File('${dir.path}${Platform.pathSeparator}${spec.fileName}');
  }

  Future<File> _manifestFor(AyouChatModelSpec spec) async {
    final Directory dir = await _dirFor(spec);
    return File('${dir.path}${Platform.pathSeparator}$manifestName');
  }

  @override
  Future<bool> isInstalled(AyouChatModelSpec spec) async {
    try {
      final File manifest = await _manifestFor(spec);
      if (!await manifest.exists()) {
        return false;
      }
      final Object? decoded = jsonDecode(await manifest.readAsString());
      if (decoded is! Map<String, dynamic> ||
          decoded['schema'] != manifestSchema ||
          decoded['modelId'] != spec.id ||
          decoded['fileName'] != spec.fileName ||
          decoded['bytes'] != spec.bytes ||
          decoded['sha256'] != spec.sha256) {
        return false;
      }
      final File model = await _fileFor(spec);
      return await model.exists() && await model.length() == spec.bytes;
    } on Object {
      return false;
    }
  }

  @override
  Future<String?> resolve(AyouChatModelSpec spec) async {
    if (!await isInstalled(spec)) {
      return null;
    }
    try {
      final File model = await _fileFor(spec);
      final String digest = await _sha256OfFile(model);
      if (digest != spec.sha256) {
        await _deleteManifest(spec);
        return null;
      }
      return model.path;
    } on Object {
      await _deleteManifest(spec);
      return null;
    }
  }

  Future<void> _deleteManifest(AyouChatModelSpec spec) async {
    try {
      final File manifest = await _manifestFor(spec);
      if (await manifest.exists()) {
        await manifest.delete();
      }
    } on Object {
      // Best-effort invalidation; resolve() already failed integrity.
    }
  }

  Future<void> _writeManifest(AyouChatModelSpec spec) async {
    final File dirFile = await _manifestFor(spec);
    final Directory dir = dirFile.parent;
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final Map<String, Object> manifest = <String, Object>{
      'schema': manifestSchema,
      'modelId': spec.id,
      'fileName': spec.fileName,
      'bytes': spec.bytes,
      'sha256': spec.sha256,
      'repository': spec.repository,
      'revision': spec.revision,
      'license': spec.licenseName,
    };
    final File tmp =
        File('${dirFile.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
    await tmp.writeAsString(jsonEncode(manifest), flush: true);
    if (await dirFile.exists()) {
      await dirFile.delete();
    }
    await tmp.rename(dirFile.path);
  }

  @override
  Future<String> download(
    AyouChatModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required AyouCancellationToken cancelToken,
  }) async {
    try {
      final Directory dir = await _dirFor(spec);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final File target = await _fileFor(spec);
      await _deleteManifest(spec);

      if (cancelToken.isCancelled) {
        throw const AyouModelStoreException('cancelled', '模型下载已取消');
      }

      // Reuse a fully written file whose hash still matches (e.g. crash before
      // manifest write); anything else is discarded and fetched again.
      if (await target.exists()) {
        if (await target.length() == spec.bytes &&
            await _sha256OfFile(target) == spec.sha256) {
          await _writeManifest(spec);
          onProgress(spec.bytes, spec.bytes);
          return target.path;
        }
        await target.delete();
      }

      final List<String> hosts = _hosts ?? ayouModelDownloadHosts;
      final List<String> urls = spec.downloadUrls(hosts: hosts);
      String lastError = '没有可用的模型下载源';
      String lastCode = 'download';
      for (final String url in urls) {
        if (cancelToken.isCancelled) {
          throw const AyouModelStoreException('cancelled', '模型下载已取消');
        }
        final Uri? uri = Uri.tryParse(url);
        if (uri == null || !_isAllowedUri(uri)) {
          lastError = '下载源必须使用 HTTPS：$url';
          continue;
        }
        try {
          await _downloadFromUrl(
            spec: spec,
            uri: uri,
            part: File(
                '${target.path}.${DateTime.now().microsecondsSinceEpoch}.part'),
            target: target,
            cancelToken: cancelToken,
            onProgress: onProgress,
          );
          await _writeManifest(spec);
          if (!await isInstalled(spec)) {
            throw const AyouModelStoreException('storage', '模型清单校验失败');
          }
          return target.path;
        } on AyouModelStoreException catch (e) {
          if (e.isCancelled || cancelToken.isCancelled) {
            rethrow;
          }
          lastCode = e.code;
          lastError = e.message;
        } on Object catch (e) {
          if (cancelToken.isCancelled) {
            throw const AyouModelStoreException('cancelled', '模型下载已取消');
          }
          lastError = '$e';
        }
      }
      if (cancelToken.isCancelled) {
        throw const AyouModelStoreException('cancelled', '模型下载已取消');
      }
      throw AyouModelStoreException(lastCode, '模型下载失败：$lastError',
          details: lastError);
    } on AyouModelStoreException {
      rethrow;
    } on FileSystemException catch (e) {
      throw AyouModelStoreException('storage', '模型文件写入失败：${e.message}');
    } on Object catch (e) {
      throw AyouModelStoreException('storage', '模型存储异常：$e');
    }
  }

  Future<void> _downloadFromUrl({
    required AyouChatModelSpec spec,
    required Uri uri,
    required File part,
    required File target,
    required AyouCancellationToken cancelToken,
    required void Function(int received, int total) onProgress,
  }) async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    HttpClientRequest? request;
    HttpClientResponse? response;
    IOSink? sink;
    Timer? cancelTimer;
    bool aborted = false;
    final _DigestSink digestSink = _DigestSink();
    final ByteConversionSink hasher = sha256.startChunkedConversion(digestSink);
    int received = 0;
    try {
      if (await part.exists()) {
        await part.delete();
      }
      cancelTimer = Timer.periodic(cancelPollInterval, (_) {
        if (cancelToken.isCancelled && !aborted) {
          aborted = true;
          request?.abort(const AyouModelStoreException('cancelled', '模型下载已取消'));
          client.close(force: true);
        }
      });

      request = await client.getUrl(uri).timeout(headerTimeout);
      request.headers.set(HttpHeaders.userAgentHeader, 'lvyu-ai-model/1.0');
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      response = await request.close().timeout(headerTimeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw AyouModelStoreException(
            'download', '下载源返回 HTTP ${response.statusCode}');
      }
      if (response.contentLength >= 0 && response.contentLength != spec.bytes) {
        throw AyouModelStoreException('integrity',
            '下载源文件大小不符（${response.contentLength} != ${spec.bytes}）');
      }

      sink = part.openWrite();
      await for (final List<int> chunk in response.timeout(idleTimeout)) {
        if (cancelToken.isCancelled || aborted) {
          throw const AyouModelStoreException('cancelled', '模型下载已取消');
        }
        received += chunk.length;
        if (received > spec.bytes) {
          throw AyouModelStoreException(
              'integrity', '下载内容超过预期大小 ${spec.bytes} 字节');
        }
        sink.add(chunk);
        hasher.add(chunk);
        onProgress(received, spec.bytes);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      hasher.close();
      if (cancelToken.isCancelled || aborted) {
        throw const AyouModelStoreException('cancelled', '模型下载已取消');
      }
      final String digest = digestSink.value.toString();
      if (received != spec.bytes) {
        throw AyouModelStoreException(
            'integrity', '模型长度不符（收到 $received / 预期 ${spec.bytes}）');
      }
      if (digest != spec.sha256) {
        throw AyouModelStoreException(
            'integrity', '模型 SHA-256 校验失败（可能下载损坏或被替换）');
      }
      if (await target.exists()) {
        await target.delete();
      }
      await part.rename(target.path);
    } on AyouModelStoreException {
      rethrow;
    } on TimeoutException {
      throw const AyouModelStoreException('download', '下载源超时');
    } on Object catch (e) {
      if (cancelToken.isCancelled || aborted) {
        throw const AyouModelStoreException('cancelled', '模型下载已取消');
      }
      throw AyouModelStoreException('download', '网络或写入错误：$e');
    } finally {
      cancelTimer?.cancel();
      if (sink != null) {
        try {
          await sink.close();
        } on Object {
          // Ignore close errors on an already failed transfer.
        }
      }
      try {
        await response?.drain<void>();
      } on Object {
        // Stream already aborted or consumed.
      }
      client.close(force: true);
      try {
        if (await part.exists()) {
          await part.delete();
        }
      } on Object {
        // A stale .part file is harmless and uniquely named per attempt.
      }
    }
  }

  @override
  Future<void> remove(AyouChatModelSpec spec) async {
    try {
      final Directory dir = await _dirFor(spec);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } on FileSystemException catch (e) {
      throw AyouModelStoreException('storage', '删除模型失败：${e.message}');
    }
  }

  static bool _isAllowedUri(Uri uri) {
    if (uri.scheme == 'https') {
      return uri.host.isNotEmpty;
    }
    if (uri.scheme == 'http') {
      return uri.host == '127.0.0.1' ||
          uri.host == 'localhost' ||
          uri.host == '::1';
    }
    return false;
  }

  static Future<String> _sha256OfFile(File file) async {
    final Digest digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}
