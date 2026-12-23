import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// 应用内更新（检查 + 下载）默认使用的 HTTP 客户端。
///
/// `dart:io` 的 [HttpClient] 不会自动读取 Android 的系统 HTTP 代理：浏览器和
/// 系统 DownloadManager 会走 Wi-Fi/企业网络里配置的代理，而默认的
/// `http.Client()` 是直连。若用户正是通过系统代理访问 GitHub，就会出现
/// 「浏览器能以高带宽下载 Release，应用内更新却连接失败」。
///
/// 这里在 Android 上通过原生桥读取当前默认网络的代理（[MethodChannel] 名称
/// 仍为 `my.lvyu/updater` 的 `getHttpProxy`），只对更新请求设置 `findProxy`；
/// 没有代理、PAC 或普通直连/VPN（TUN）网络保持 DIRECT。非 Android 平台与
/// 单元测试（没有原生实现时）也安静回退为 DIRECT，不影响其它网络功能。
http.Client createUpdateHttpClient() => _SystemProxyHttpClient();

const MethodChannel _updaterChannel = MethodChannel('my.lvyu/updater');

class _ProxyConfig {
  const _ProxyConfig(this.host, this.port);

  final String host;
  final int port;
}

/// 首次发送请求时才创建真正的 [IOClient]，确保代理配置已从 Android 读取完毕；
/// 这样构造函数仍保持同步，现有控制器与测试注入接口不需要改动。
class _SystemProxyHttpClient extends http.BaseClient {
  IOClient? _inner;
  Future<IOClient>? _opening;

  Future<IOClient> _ensureOpen() {
    return _opening ??= _open();
  }

  Future<IOClient> _open() async {
    final HttpClient raw = HttpClient();
    if (Platform.isAndroid) {
      final _ProxyConfig? proxy = await _readAndroidSystemProxy();
      if (proxy != null) {
        final String rule = 'PROXY ${proxy.host}:${proxy.port}';
        raw.findProxy = (Uri uri) {
          if (_isLoopback(uri.host)) {
            return 'DIRECT';
          }
          return rule;
        };
      }
    }
    final IOClient client = IOClient(raw);
    _inner = client;
    return client;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final IOClient client = await _ensureOpen();
    return client.send(request);
  }

  @override
  void close() {
    final IOClient? client = _inner;
    _inner = null;
    _opening = null;
    client?.close();
  }
}

bool _isLoopback(String host) {
  final String lower = host.toLowerCase();
  return lower == 'localhost' ||
      lower == '127.0.0.1' ||
      lower == '::1' ||
      lower.startsWith('127.');
}

Future<_ProxyConfig?> _readAndroidSystemProxy() async {
  if (!Platform.isAndroid) {
    return null;
  }
  try {
    final Map<Object?, Object?>? raw =
        await _updaterChannel.invokeMapMethod<Object?, Object?>('getHttpProxy');
    if (raw == null) {
      return null;
    }
    final Object? rawHost = raw['host'];
    final Object? rawPort = raw['port'];
    final String host = rawHost is String ? rawHost.trim() : '';
    final int? port = rawPort is int
        ? rawPort
        : (rawPort is String ? int.tryParse(rawPort) : null);
    if (host.isEmpty || port == null || port <= 0 || port > 65535) {
      return null;
    }
    // PAC 脚本地址不是可直接连接的 host:port，原生侧解析不了时返回 null。
    return _ProxyConfig(host, port);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  } on Object {
    return null;
  }
}
