import 'dart:async';

import 'package:http/http.dart' as http;

import 'app_meta.dart';

/// 应用内更新下载的 HTTP 重定向/请求头不符合预期时抛出。
///
/// 调用方把它归为 [AppUpdateFailure.server]，而不是普通网络错误：
/// 这类失败重试同一地址通常也不会成功，需要看发布资产或中间网络配置。
class UpdateDownloadException implements Exception {
  const UpdateDownloadException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// GitHub Release 资产的下载请求头与重定向上限。
///
/// GitHub 的 `browser_download_url` 不会直接返回 APK，而是返回 302 到
/// `release-assets.githubusercontent.com` 的短时签名地址。这里显式逐跳跟随：
/// - 每一跳都重新带上 `Accept`、`Range` 与固定的 `User-Agent`，不依赖底层
///   HTTP 客户端在跨域重定向时是否保留这些请求头（Android 断点续传尤其依赖
///   第二跳仍带 `Range`，否则会从 0 重下或得到非预期状态码）；
/// - 只允许 HTTPS，拒绝被中间网络降级到明文 `http://` 的重定向；
/// - 限制跳数并把缺少 `Location`、循环/过多跳数变成明确的服务器错误。
const int maxUpdateDownloadRedirects = 5;

const Set<int> _redirectStatuses = <int>{301, 302, 303, 307, 308};

/// 为一次更新包下载发送 GET 并返回最终（非重定向）响应。
///
/// [rangeStart] 大于 0 时发送 `Range: bytes=<rangeStart>-` 且在所有重定向跳上
/// 原样保留；调用方仍需自行校验响应是 200 还是 206 以及 `Content-Range`。
/// 不读取最终响应体，流由调用方消费或取消。
Future<http.StreamedResponse> sendUpdateDownloadRequest(
  http.Client client, {
  required Uri url,
  int? rangeStart,
  Duration responseTimeout = const Duration(seconds: 30),
  int maxRedirects = maxUpdateDownloadRedirects,
}) async {
  Uri current = url;
  for (int hop = 0; hop <= maxRedirects; hop++) {
    if (current.scheme.toLowerCase() != 'https' || current.host.isEmpty) {
      throw UpdateDownloadException(
        'refusing non-HTTPS update download URL: ${_display(current)}',
      );
    }
    final http.Request request = http.Request('GET', current)
      ..followRedirects = false
      ..maxRedirects = 0;
    request.headers['Accept'] = 'application/octet-stream';
    // 明确不要传输压缩：否则透明代理/服务端的 gzip 会让 Content-Length
    // 与实际解密后的字节流长度不一致，被误判为长度不足。
    request.headers['Accept-Encoding'] = 'identity';
    request.headers['User-Agent'] = 'Lvyu-Updater/${AppMeta.version}';
    if (rangeStart != null && rangeStart > 0) {
      request.headers['Range'] = 'bytes=$rangeStart-';
    }

    final http.StreamedResponse response =
        await client.send(request).timeout(responseTimeout);
    if (!_redirectStatuses.contains(response.statusCode)) {
      return response;
    }

    final String? rawLocation = response.headers['location'];
    // 重定向响应体通常为空；读掉它以释放连接，读失败也不影响后续跳转。
    try {
      await response.stream.drain<void>().timeout(const Duration(seconds: 5));
    } on Object {
      // 忽略中间响应体的读取失败，下面仍按 Location 处理。
    }
    if (rawLocation == null || rawLocation.trim().isEmpty) {
      throw UpdateDownloadException(
        'HTTP ${response.statusCode} redirect from ${_display(current)} '
        'has no Location header',
      );
    }
    Uri next;
    try {
      next = current.resolve(rawLocation.trim());
    } on FormatException catch (e) {
      throw UpdateDownloadException(
        'invalid redirect Location from ${_display(current)}: ${e.message}',
      );
    }
    if (next.scheme.toLowerCase() != 'https' || next.host.isEmpty) {
      throw UpdateDownloadException(
        'refusing insecure redirect from ${_display(current)} '
        'to ${_display(next)}',
      );
    }
    if (hop == maxRedirects) {
      throw UpdateDownloadException(
        'too many redirects (> $maxRedirects) while downloading '
        '${_display(url)}',
      );
    }
    current = next;
  }
  // 循环体在最后一跳一定返回或抛出，这里只是让分析器确信函数有返回值。
  throw UpdateDownloadException(
      'too many redirects while downloading ${_display(url)}');
}

/// 仅显示协议、主机与路径；不把签名查询串或用户信息写进错误详情。
String _display(Uri uri) {
  final String host = uri.host.isEmpty ? '<empty-host>' : uri.host;
  final String scheme = uri.scheme.isEmpty ? '<no-scheme>' : uri.scheme;
  return '$scheme://$host${uri.path}';
}
