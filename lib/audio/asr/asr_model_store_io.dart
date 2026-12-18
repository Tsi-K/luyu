import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import 'asr_model_store.dart';
import 'asr_models.dart';

/// 原生端（Windows / Android / iOS / macOS / Linux）的模型存储与下载。
///
/// 目录：`<getApplicationSupportDirectory()>/asr_models/<modelId>/`
///   - Windows 一般是 `%APPDATA%\Luyu\Luyu\asr_models\...`（可写，升级不丢）；
///   - Android / iOS 是应用私有支持目录，其它应用读不到。
///
/// 下载用流式写盘（不把 82–240 MB 模型整个读进内存）：先写 `<文件名>.part`，
/// 边写边算 SHA-256，长度与摘要都匹配后才原子重命名，最后写校验清单。
class IoAsrModelStore implements AsrModelStore {
  IoAsrModelStore({
    Directory? rootDir,
    List<String>? hosts,
    this.headerTimeout = const Duration(seconds: 30),
    this.idleTimeout = const Duration(seconds: 45),
    this.cancelPollInterval = const Duration(milliseconds: 150),
  })
      : _rootDirOverride = rootDir,
        _hosts = hosts;

  final Directory? _rootDirOverride;

  /// 仅测试注入：覆盖下载主机列表（例如指向本地 HttpServer）。
  final List<String>? _hosts;

  /// 等待响应头（连接建立 + TLS 握手 + 首包）的最长时间；超时换下一个源。
  final Duration headerTimeout;

  /// 下载过程中两个数据块之间允许的最长静默时间；超时换下一个源。
  final Duration idleTimeout;

  /// 轮询取消令牌的间隔：即使对端卡住不再发数据，也能在这个间隔内中断连接。
  final Duration cancelPollInterval;

  static const String manifestName = 'asr-manifest.json';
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
      dir = Directory('${support.path}${Platform.pathSeparator}asr_models');
    }
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _root = dir;
    return dir;
  }

  /// 模型目录路径；不创建目录（读操作不应在磁盘上留下空目录）。
  Future<Directory> _dirFor(AsrModelSpec spec) async {
    final Directory root = await _rootDir();
    return Directory('${root.path}${Platform.pathSeparator}${spec.id}');
  }

  /// 模型目录路径，不存在时创建（写操作用）。
  Future<Directory> _modelDir(AsrModelSpec spec) async {
    final Directory dir = await _dirFor(spec);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _manifestFile(AsrModelSpec spec) async {
    final Directory dir = await _dirFor(spec);
    return File('${dir.path}${Platform.pathSeparator}$manifestName');
  }

  @override
  Future<bool> isInstalled(AsrModelSpec spec) async {
    try {
      final File manifestFile = await _manifestFile(spec);
      if (!await manifestFile.exists()) {
        return false;
      }
      final Object? decoded = jsonDecode(await manifestFile.readAsString());
      if (decoded is! Map<String, dynamic>) {
        return false;
      }
      if (decoded['schema'] != manifestSchema ||
          decoded['modelId'] != spec.id) {
        return false;
      }
      final Object? files = decoded['files'];
      if (files is! Map<String, dynamic>) {
        return false;
      }
      final Directory dir = await _dirFor(spec);
      for (final AsrModelFile expected in spec.files) {
        final Object? entry = files[expected.name];
        if (entry is! Map<String, dynamic>) {
          return false;
        }
        if (entry['bytes'] != expected.bytes ||
            entry['sha256'] != expected.sha256) {
          return false;
        }
        final File f =
            File('${dir.path}${Platform.pathSeparator}${expected.name}');
        if (!await f.exists() || await f.length() != expected.bytes) {
          return false;
        }
      }
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<AsrInstalledModel?> resolve(AsrModelSpec spec) async {
    if (!await isInstalled(spec)) {
      return null;
    }
    final Directory dir = await _dirFor(spec);
    return AsrInstalledModel(
      spec: spec,
      paths: <String, String>{
        for (final AsrModelFile f in spec.files)
          f.name: '${dir.path}${Platform.pathSeparator}${f.name}',
      },
    );
  }

  @override
  Future<void> remove(AsrModelSpec spec) async {
    // 删除失败必须让调用方知道（例如 Windows 上模型文件仍被引擎句柄占用），
    // 不能静默当成已删除；调用方会再用 isInstalled 复核。
    try {
      final Directory root = await _rootDir();
      final Directory dir =
          Directory('${root.path}${Platform.pathSeparator}${spec.id}');
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } on FileSystemException catch (e) {
      throw AsrException(AsrFailureKind.storage, 'remove failed: ${e.message}');
    } on Object catch (e) {
      throw AsrException(AsrFailureKind.storage, 'remove failed: $e');
    }
  }

  @override
  Future<AsrInstalledModel> download(
    AsrModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required bool Function() isCancelled,
  }) async {
    final int total = spec.totalBytes;
    try {
      final Directory dir = await _modelDir(spec);
      // 已经完整安装：直接返回，不发任何网络请求。
      final AsrInstalledModel? existing = await resolve(spec);
      if (existing != null) {
        onProgress(total, total);
        return existing;
      }
      // 旧清单作废：接下来要么重新校验文件，要么重新下载。
      final File manifestFile = await _manifestFile(spec);
      if (await manifestFile.exists()) {
        await manifestFile.delete();
      }

      int base = 0;
      final List<String> hosts = _hosts ?? asrDownloadHosts;
      for (final AsrModelFile file in spec.files) {
        if (isCancelled()) {
          throw const AsrException(
              AsrFailureKind.cancelled, 'download cancelled');
        }
        final File target =
            File('${dir.path}${Platform.pathSeparator}${file.name}');
        // 上次已下载完成但没来得及写清单：完整校验通过就复用，不再重下。
        if (await target.exists() &&
            await target.length() == file.bytes &&
            await _sha256OfFile(target) == file.sha256) {
          base += file.bytes;
          onProgress(base, total);
          continue;
        }
        if (await target.exists()) {
          await target.delete();
        }
        await _downloadFile(
          spec: spec,
          file: file,
          target: target,
          dir: dir,
          hosts: hosts,
          baseBytes: base,
          totalBytes: total,
          onProgress: onProgress,
          isCancelled: isCancelled,
        );
        base += file.bytes;
        onProgress(base, total);
      }

      final Map<String, Object> manifest = <String, Object>{
        'schema': manifestSchema,
        'modelId': spec.id,
        'files': <String, Object>{
          for (final AsrModelFile f in spec.files)
            f.name: <String, Object>{'bytes': f.bytes, 'sha256': f.sha256},
        },
      };
      final File tmpManifest =
          File('${dir.path}${Platform.pathSeparator}$manifestName.tmp');
      await tmpManifest.writeAsString(jsonEncode(manifest), flush: true);
      if (await manifestFile.exists()) {
        await manifestFile.delete();
      }
      await tmpManifest.rename(manifestFile.path);

      final AsrInstalledModel? installed = await resolve(spec);
      if (installed == null) {
        throw const AsrException(
            AsrFailureKind.storage, 'manifest verification failed');
      }
      return installed;
    } on AsrException {
      rethrow;
    } on FileSystemException catch (e) {
      throw AsrException(AsrFailureKind.storage, 'file error: ${e.message}');
    } on Object catch (e) {
      throw AsrException(AsrFailureKind.download, 'download failed: $e');
    }
  }

  Future<void> _downloadFile({
    required AsrModelSpec spec,
    required AsrModelFile file,
    required File target,
    required Directory dir,
    required List<String> hosts,
    required int baseBytes,
    required int totalBytes,
    required void Function(int received, int total) onProgress,
    required bool Function() isCancelled,
  }) async {
    // 每次尝试用独立的临时文件名：即便有并发的旧任务尚未退出，也只会清理
    // 自己的 .part，不会误删新一轮下载的文件。
    final File part = File(
      '${target.path}.${DateTime.now().microsecondsSinceEpoch}.part',
    );
    AsrFailureKind lastKind = AsrFailureKind.download;
    String lastMessage = 'no download host available';
    final List<String> urls = <String>[
      for (final String host in hosts)
        '${host.replaceAll(RegExp(r'/+$'), '')}/${spec.repository}/resolve/${spec.revision}/${file.remotePath}',
    ];
    for (final String url in urls) {
      if (isCancelled()) {
        throw const AsrException(
            AsrFailureKind.cancelled, 'download cancelled');
      }
      final Uri uri = Uri.parse(url);
      if (!_isAllowedDownloadUri(uri)) {
        // Android 9+ 默认禁止明文 HTTP；非本机回环的镜像必须走 HTTPS，
        // 否则会以难懂的 SocketException 失败。这里直接给出明确原因并尝试下一个源。
        lastKind = AsrFailureKind.download;
        lastMessage =
            'insecure download source (HTTPS required): ${uri.scheme}://${uri.host}';
        continue;
      }
      final HttpClient client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 20);
      IOSink? sink;
      HttpClientRequest? request;
      Timer? cancelTimer;
      bool abortRequested = false;
      try {
        if (await part.exists()) {
          await part.delete();
        }
        // 对端连上后迟迟不回响应头、或数据流卡住时，isCancelled 轮询仍要能
        // 及时中断 socket 并清理 .part；不能只在下一条数据到达时才检查取消。
        cancelTimer = Timer.periodic(cancelPollInterval, (_) {
          if (!isCancelled() || abortRequested) {
            return;
          }
          abortRequested = true;
          try {
            request?.abort();
          } on Object {}
          try {
            client.close(force: true);
          } on Object {}
        });
        request = await client.getUrl(uri).timeout(headerTimeout);
        request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
        request.followRedirects = true;
        request.maxRedirects = 5;
        final HttpClientResponse response =
            await request.close().timeout(headerTimeout);
        if (response.statusCode != HttpStatus.ok) {
          await response.drain<void>();
          throw AsrException(
              AsrFailureKind.download, 'HTTP ${response.statusCode} from $url');
        }
        sink = part.openWrite();
        final _DigestCapture capture = _DigestCapture();
        final ByteConversionSink hasher =
            sha256.startChunkedConversion(capture);
        int received = 0;
        await for (final List<int> chunk
            in response.timeout(idleTimeout)) {
          if (isCancelled()) {
            throw const AsrException(
                AsrFailureKind.cancelled, 'download cancelled');
          }
          received += chunk.length;
          if (received > file.bytes) {
            throw AsrException(
              AsrFailureKind.checksum,
              '${file.name} larger than expected (${file.bytes} bytes)',
            );
          }
          sink.add(chunk);
          hasher.add(chunk);
          onProgress((baseBytes + received).clamp(0, totalBytes), totalBytes);
        }
        if (isCancelled() || abortRequested) {
          throw const AsrException(
              AsrFailureKind.cancelled, 'download cancelled');
        }
        hasher.close();
        await sink.flush();
        await sink.close();
        sink = null;
        if (received != file.bytes) {
          throw AsrException(
            AsrFailureKind.checksum,
            '${file.name} size mismatch: got $received, expected ${file.bytes}',
          );
        }
        final String digest = capture.value.toString();
        if (digest != file.sha256) {
          throw AsrException(
            AsrFailureKind.checksum,
            '${file.name} sha256 mismatch: got $digest',
          );
        }
        if (isCancelled() || abortRequested) {
          throw const AsrException(
              AsrFailureKind.cancelled, 'download cancelled');
        }
        if (await target.exists()) {
          await target.delete();
        }
        await part.rename(target.path);
        return;
      } on AsrException catch (e) {
        if (isCancelled() || abortRequested) {
          throw const AsrException(
              AsrFailureKind.cancelled, 'download cancelled');
        }
        lastKind = e.kind;
        lastMessage = e.message;
        if (e.kind == AsrFailureKind.cancelled) {
          rethrow;
        }
      } on FileSystemException catch (e) {
        // 磁盘满、目录不可写、重命名失败等落盘问题不是网络问题：
        // 不应当作 download 去重试其它源，直接收敛为 storage。
        lastKind = AsrFailureKind.storage;
        lastMessage = '${e.message}${e.path == null ? '' : ': ${e.path}'}';
        throw AsrException(lastKind, lastMessage);
      } on IOException catch (e) {
        if (isCancelled() || abortRequested) {
          throw const AsrException(
              AsrFailureKind.cancelled, 'download cancelled');
        }
        // SocketException / HttpException 等换下一个主机继续。
        lastKind = AsrFailureKind.download;
        lastMessage = '$url: $e';
      } on Object catch (e) {
        if (isCancelled() || abortRequested) {
          throw const AsrException(
              AsrFailureKind.cancelled, 'download cancelled');
        }
        lastKind = AsrFailureKind.download;
        lastMessage = '$url: $e';
      } finally {
        cancelTimer?.cancel();
        try {
          await sink?.close();
        } on Object {}
        if (await part.exists()) {
          try {
            await part.delete();
          } on Object {}
        }
        client.close(force: true);
      }
    }
    throw AsrException(lastKind, lastMessage);
  }

  /// 只允许 HTTPS；本机回环地址（测试用本地 HttpServer）例外。
  static bool _isAllowedDownloadUri(Uri uri) {
    if (uri.scheme == 'https') {
      return true;
    }
    if (uri.scheme != 'http') {
      return false;
    }
    final String host = uri.host.toLowerCase();
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1';
  }

  Future<String> _sha256OfFile(File file) async {
    final _DigestCapture capture = _DigestCapture();
    final ByteConversionSink hasher = sha256.startChunkedConversion(capture);
    await for (final List<int> chunk in file.openRead()) {
      hasher.add(chunk);
    }
    hasher.close();
    return capture.value.toString();
  }
}

class _DigestCapture implements Sink<Digest> {
  Digest? _value;

  Digest get value => _value!;

  @override
  void add(Digest data) {
    _value = data;
  }

  @override
  void close() {}
}

/// 生产环境入口：模型目录由 path_provider 的应用支持目录决定。
AsrModelStore createAsrModelStore() => IoAsrModelStore();
