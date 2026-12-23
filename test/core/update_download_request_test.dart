import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lvyu/core/app_meta.dart';
import 'package:lvyu/core/update_download_request.dart';

class _RecordingClient extends http.BaseClient {
  _RecordingClient(this.onSend);

  final Future<http.StreamedResponse> Function(
      http.BaseRequest request, int call) onSend;
  final List<http.BaseRequest> requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    return onSend(request, requests.length);
  }
}

const String _apkUrl =
    'https://github.com/Tsi-K/lvyu/releases/download/v0.9.12/lvyu-android-0.9.12.apk';
const String _signedUrl =
    'https://release-assets.githubusercontent.com/github-production-release-asset/1479584869/b40631b5?sp=r&sv=2018-11-09&sr=b&sig=signed-token';

void main() {
  test('302 到 release-assets 时逐跳带齐 Accept/Range/UA/identity，返回最终 206 流',
      () async {
    final List<int> payload = utf8.encode('resumed-apk-bytes');
    final _RecordingClient client =
        _RecordingClient((http.BaseRequest request, int call) async {
      if (call == 1) {
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          302,
          headers: <String, String>{'location': _signedUrl},
          request: request,
        );
      }
      return http.StreamedResponse(
        Stream<List<int>>.value(payload),
        206,
        contentLength: payload.length,
        headers: <String, String>{
          'content-range': 'bytes 1024-${1024 + payload.length - 1}/4096',
          'content-type': 'application/vnd.android.package-archive',
        },
        request: request,
      );
    });

    final http.StreamedResponse response = await sendUpdateDownloadRequest(
      client,
      url: Uri.parse(_apkUrl),
      rangeStart: 1024,
    );

    expect(client.requests, hasLength(2));
    expect(client.requests[0].url.toString(), _apkUrl);
    expect(client.requests[0].followRedirects, isFalse,
        reason: '关闭底层隐式重定向，由更新下载器显式控制每一跳');
    expect(client.requests[0].maxRedirects, 0);
    expect(client.requests[1].url.host, 'release-assets.githubusercontent.com');
    expect(client.requests[1].url.queryParameters['sig'], 'signed-token');
    for (final http.BaseRequest request in client.requests) {
      expect(request.method, 'GET');
      expect(request.headers['Accept'], 'application/octet-stream');
      expect(request.headers['Accept-Encoding'], 'identity');
      expect(request.headers['User-Agent'], 'Lvyu-Updater/${AppMeta.version}');
      expect(request.headers['Range'], 'bytes=1024-',
          reason: '跨域重定向后的 release-assets 请求必须保留断点续传 Range');
    }
    expect(response.statusCode, 206);
    expect(response.headers['content-range'], startsWith('bytes 1024-'));
    expect(await response.stream.toBytes(), payload);
  });

  test('301/307 相对与绝对 Location 均可用；首次下载不发送 Range', () async {
    final _RecordingClient client =
        _RecordingClient((http.BaseRequest request, int call) async {
      if (call == 1) {
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          301,
          headers: <String, String>{
            'location': '/github-production-release-asset/first?sig=one',
          },
          request: request,
        );
      }
      if (call == 2) {
        return http.StreamedResponse(
          const Stream<List<int>>.empty(),
          307,
          headers: <String, String>{
            'location':
                'https://release-assets.githubusercontent.com/final?sig=two',
          },
          request: request,
        );
      }
      return http.StreamedResponse(
        Stream<List<int>>.value(<int>[1, 2, 3]),
        200,
        contentLength: 3,
        request: request,
      );
    });

    final http.StreamedResponse response = await sendUpdateDownloadRequest(
      client,
      url: Uri.parse(_apkUrl),
    );

    expect(client.requests, hasLength(3));
    expect(client.requests[1].url.host, 'github.com');
    expect(
        client.requests[1].url.path, '/github-production-release-asset/first');
    expect(client.requests[1].url.queryParameters['sig'], 'one');
    expect(client.requests[2].url.host, 'release-assets.githubusercontent.com');
    expect(client.requests[2].url.queryParameters['sig'], 'two');
    for (final http.BaseRequest request in client.requests) {
      expect(request.headers.containsKey('Range'), isFalse);
    }
    expect(response.statusCode, 200);
    expect(await response.stream.toBytes(), <int>[1, 2, 3]);
  });

  test('拒绝明文降级重定向与明文初始地址', () async {
    final _RecordingClient redirecting =
        _RecordingClient((http.BaseRequest request, int call) async {
      return http.StreamedResponse(
        const Stream<List<int>>.empty(),
        302,
        headers: <String, String>{
          'location': 'http://release-assets.example.com/lvyu.apk',
        },
        request: request,
      );
    });
    await expectLater(
      sendUpdateDownloadRequest(redirecting, url: Uri.parse(_apkUrl)),
      throwsA(isA<UpdateDownloadException>().having(
        (UpdateDownloadException e) => e.message,
        'message',
        contains('insecure redirect'),
      )),
    );
    expect(redirecting.requests, hasLength(1), reason: '不能向明文 http 目标发起第二跳');

    final _RecordingClient idle =
        _RecordingClient((http.BaseRequest request, int call) async {
      fail('明文初始地址不应发出任何请求');
    });
    await expectLater(
      sendUpdateDownloadRequest(
        idle,
        url: Uri.parse('http://mirror.example.com/lvyu.apk'),
      ),
      throwsA(isA<UpdateDownloadException>().having(
        (UpdateDownloadException e) => e.message,
        'message',
        contains('non-HTTPS'),
      )),
    );
    expect(idle.requests, isEmpty);
  });

  test('缺少 Location 的 302 或重定向过多都给出明确的服务器错误', () async {
    final _RecordingClient missingLocation =
        _RecordingClient((http.BaseRequest request, int call) async {
      return http.StreamedResponse(
        const Stream<List<int>>.empty(),
        302,
        request: request,
      );
    });
    await expectLater(
      sendUpdateDownloadRequest(missingLocation, url: Uri.parse(_apkUrl)),
      throwsA(isA<UpdateDownloadException>().having(
        (UpdateDownloadException e) => e.message,
        'message',
        contains('no Location'),
      )),
    );

    final _RecordingClient looping =
        _RecordingClient((http.BaseRequest request, int call) async {
      return http.StreamedResponse(
        const Stream<List<int>>.empty(),
        302,
        headers: <String, String>{'location': 'https://example.com/loop'},
        request: request,
      );
    });
    await expectLater(
      sendUpdateDownloadRequest(
        looping,
        url: Uri.parse(_apkUrl),
        maxRedirects: 2,
      ),
      throwsA(isA<UpdateDownloadException>().having(
        (UpdateDownloadException e) => e.message,
        'message',
        contains('too many redirects'),
      )),
    );
    expect(looping.requests, hasLength(3));

    final _RecordingClient failing =
        _RecordingClient((http.BaseRequest request, int call) async {
      throw const SocketException('connection reset');
    });
    await expectLater(
      sendUpdateDownloadRequest(failing, url: Uri.parse(_apkUrl)),
      throwsA(isA<SocketException>()),
      reason: '普通网络异常继续交给调用方归类为 network',
    );
  });
}
