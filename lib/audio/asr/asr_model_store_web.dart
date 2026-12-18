import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'asr_model_store.dart';
import 'asr_models.dart';

/// Web 端的模型获取：浏览器把模型流式下载到内存、边下边算 SHA-256，
/// 校验通过后保存在本次会话的内存里；引擎再把它写入 WASM 的 MEMFS。
///
/// 浏览器无法直接写宿主磁盘，因此刷新页面后需要重新下载（约 82 MB / 240 MB）。
/// 音频本身始终留在浏览器内，不会上传到任何服务器。
class WebAsrModelStore implements AsrModelStore {
  WebAsrModelStore({List<String>? hosts, http.Client Function()? clientFactory})
      : _hosts = hosts,
        _clientFactory = clientFactory ?? http.Client.new;

  final List<String>? _hosts;
  final http.Client Function() _clientFactory;

  /// 本次会话内已校验通过的模型。
  final Map<String, AsrInstalledModel> _installed =
      <String, AsrInstalledModel>{};

  @override
  Future<bool> isInstalled(AsrModelSpec spec) async =>
      _installed.containsKey(spec.id);

  @override
  Future<AsrInstalledModel?> resolve(AsrModelSpec spec) async =>
      _installed[spec.id];

  @override
  Future<void> remove(AsrModelSpec spec) async {
    _installed.remove(spec.id);
  }

  @override
  Future<AsrInstalledModel> download(
    AsrModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required bool Function() isCancelled,
  }) async {
    final AsrInstalledModel? existing = _installed[spec.id];
    if (existing != null) {
      onProgress(spec.totalBytes, spec.totalBytes);
      return existing;
    }
    final int total = spec.totalBytes;
    final List<String> hosts = _hosts ?? asrDownloadHosts;
    final Map<String, String> paths = <String, String>{};
    final Map<String, Uint8List> bytes = <String, Uint8List>{};
    int base = 0;
    try {
      for (final AsrModelFile file in spec.files) {
        if (isCancelled()) {
          throw const AsrException(
              AsrFailureKind.cancelled, 'download cancelled');
        }
        final Uint8List data = await _fetchFile(
          spec: spec,
          file: file,
          hosts: hosts,
          baseBytes: base,
          totalBytes: total,
          onProgress: onProgress,
          isCancelled: isCancelled,
        );
        final String virtualPath = '/luyu_asr/${spec.id}/${file.name}';
        paths[file.name] = virtualPath;
        bytes[file.name] = data;
        base += file.bytes;
        onProgress(base, total);
      }
    } on AsrException {
      rethrow;
    } on Object catch (e) {
      throw AsrException(AsrFailureKind.download, 'download failed: $e');
    }
    final AsrInstalledModel installed = AsrInstalledModel(
      spec: spec,
      paths: paths,
      bytesByPath: bytes,
    );
    _installed[spec.id] = installed;
    return installed;
  }

  Future<Uint8List> _fetchFile({
    required AsrModelSpec spec,
    required AsrModelFile file,
    required List<String> hosts,
    required int baseBytes,
    required int totalBytes,
    required void Function(int received, int total) onProgress,
    required bool Function() isCancelled,
  }) async {
    AsrFailureKind lastKind = AsrFailureKind.download;
    String lastMessage = 'no download host available';
    for (final String host in hosts) {
      if (isCancelled()) {
        throw const AsrException(
            AsrFailureKind.cancelled, 'download cancelled');
      }
      final String url =
          '${host.replaceAll(RegExp(r'/+$'), '')}/${spec.repository}/resolve/${spec.revision}/${file.remotePath}';
      final http.Client client = _clientFactory();
      try {
        final http.Request request = http.Request('GET', Uri.parse(url));
        final http.StreamedResponse response =
            await client.send(request).timeout(const Duration(seconds: 30));
        if (response.statusCode != 200) {
          await response.stream.drain<void>();
          throw AsrException(
              AsrFailureKind.download, 'HTTP ${response.statusCode} from $url');
        }
        final BytesBuilder builder = BytesBuilder(copy: false);
        final _DigestCapture capture = _DigestCapture();
        final ByteConversionSink hasher =
            sha256.startChunkedConversion(capture);
        int received = 0;
        await for (final List<int> chunk
            in response.stream.timeout(const Duration(seconds: 45))) {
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
          builder.add(chunk);
          hasher.add(chunk);
          onProgress((baseBytes + received).clamp(0, totalBytes), totalBytes);
        }
        hasher.close();
        final Uint8List data = builder.takeBytes();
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
        return data;
      } on AsrException catch (e) {
        lastKind = e.kind;
        lastMessage = e.message;
        if (e.kind == AsrFailureKind.cancelled) {
          rethrow;
        }
      } on Object catch (e) {
        lastKind = AsrFailureKind.download;
        lastMessage = '$url: $e';
      } finally {
        client.close();
      }
    }
    throw AsrException(lastKind, lastMessage);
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

/// 生产环境入口（Web）。
AsrModelStore createAsrModelStore() => WebAsrModelStore();
