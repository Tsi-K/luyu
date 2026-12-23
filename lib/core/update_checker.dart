import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'app_meta.dart';
import 'update_http_client.dart';

/// 当前构建要匹配的安装包类型。
enum UpdatePlatform { android, windows, web, other }

UpdatePlatform detectUpdatePlatform() {
  if (kIsWeb) {
    return UpdatePlatform.web;
  }
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return UpdatePlatform.android;
    case TargetPlatform.windows:
      return UpdatePlatform.windows;
    default:
      return UpdatePlatform.other;
  }
}

/// 一个已发布的版本，从 GitHub Releases API 的 latest 响应里读出。
@immutable
class ReleaseInfo {
  const ReleaseInfo({
    required this.tag,
    required this.pageUrl,
    required this.notes,
    required this.assets,
    this.digests = const <String, String>{},
  });

  final String tag;
  final String pageUrl;
  final String notes;

  /// 文件名 → 下载地址。
  final Map<String, String> assets;

  /// 文件名 → SHA-256（十六进制）。GitHub Release API 提供 `digest` 字段时才有；
  /// 旧资产或自建镜像缺省为空。下载后用于完整性校验，签名与包名仍由原生检查。
  final Map<String, String> digests;

  /// Windows 应用内更新唯一接受的版本化 Inno Setup 安装器资产名。
  ///
  /// v0.9.9 起不再发布 `luyu-windows-setup.exe` 或 `lvyu-windows-setup.exe`
  /// 无版本别名：每个 Release 只保留 `lvyu-windows-setup-<version>.exe`。
  static String windowsInstallerAssetNameFor(String version) =>
      'lvyu-windows-setup-${version.replaceFirst(RegExp('^v'), '')}.exe';

  String get windowsInstallerAssetName => windowsInstallerAssetNameFor(version);

  /// `v0.1.2` → `0.1.2`，方便直接显示与比较。
  String get version => tag.startsWith('v') ? tag.substring(1) : tag;

  /// 当前 Release 的官方 Android 安装包资产名。
  ///
  /// CI 只发布 `lvyu-android-<version>.apk`（与 `web/download.js` 的匹配规则一致）；
  /// 不保留无版本别名 `luyu-android.apk` / `lvyu-android.apk`。
  static String androidApkAssetNameFor(String version) =>
      'lvyu-android-${version.replaceFirst(RegExp('^v'), '')}.apk';

  String get androidApkAssetName => androidApkAssetNameFor(version);

  static bool _isHttpsAssetUrl(String? url) {
    if (url == null || url.trim().isEmpty) {
      return false;
    }
    final Uri? uri = Uri.tryParse(url.trim());
    return uri != null &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.host.isNotEmpty;
  }

  static ReleaseInfo fromGitHubJson(Map<String, Object?> json) {
    final Object? rawAssets = json['assets'];
    final Object? list =
        rawAssets is Map<String, Object?> ? rawAssets['nodes'] : rawAssets;
    final Map<String, String> assets = <String, String>{};
    final Map<String, String> digests = <String, String>{};
    if (list is List<Object?>) {
      for (final Object? item in list) {
        if (item is! Map<String, Object?>) {
          continue;
        }
        final String? name = item['name'] as String?;
        final String? url = item['browser_download_url'] as String?;
        if (name != null && url != null) {
          assets[name] = url;
          final String? digest = item['digest'] as String?;
          if (digest != null && digest.toLowerCase().startsWith('sha256:')) {
            digests[name] = digest.substring('sha256:'.length).toLowerCase();
          }
        }
      }
    }
    return ReleaseInfo(
      tag: (json['tag_name'] as String?) ?? '',
      pageUrl: (json['html_url'] as String?) ?? AppMeta.releasesUrl,
      notes: ((json['body'] as String?) ?? '').trim(),
      assets: assets,
      digests: digests,
    );
  }

  /// 某个下载地址对应的期望 SHA-256；发布资产没有摘要时返回 null。
  String? sha256ForUrl(String url) {
    for (final MapEntry<String, String> entry in assets.entries) {
      if (entry.value == url) {
        return digests[entry.key];
      }
    }
    return null;
  }

  /// Windows 应用内更新可用的官方安装器地址；只接受与本 Release 版本精确
  /// 对应的 `lvyu-windows-setup-<version>.exe`，没有时返回 null。
  ///
  /// 与 [downloadFor] 的「没有 exe 就退回 zip」不同：应用内安装绝不能把免安装
  /// 压缩包当安装器执行。旧版或只有 zip 的发布由弹窗回退到浏览器下载。
  String? get windowsInstallerUrl {
    if (version.isEmpty) {
    return null;
  }
    return assets[windowsInstallerAssetName];
  }

  /// 找当前平台对应的安装包；网页版没有可替换的包，返回 null。
  String? downloadFor(UpdatePlatform platform) {
    switch (platform) {
      case UpdatePlatform.android:
        // 优先取与 Release 版本逐字一致的官方资产。绝不能按 API 返回顺序
        // 取「第一个 .apk」：同一 Release 混入旧版/调试/分架构 APK 时会下错包。
        final String officialName = androidApkAssetName;
        final String? exact = assets[officialName];
        if (exact != null) {
          return _isHttpsAssetUrl(exact) ? exact.trim() : null;
        }
        // 兼容历史资产名（如 luyu-android.apk、lvyu-android.apk）与旧测试夹具；
        // 但不再接受版本号不匹配的 lvyu-android-<other>.apk，也不接受明文 http。
        final RegExp otherVersioned = RegExp(r'^l[vu]yu-android-\d');
        for (final MapEntry<String, String> entry in assets.entries) {
          if (!entry.key.endsWith('.apk') ||
              otherVersioned.hasMatch(entry.key)) {
            continue;
          }
          if (_isHttpsAssetUrl(entry.value)) {
            return entry.value.trim();
          }
        }
        return null;
      case UpdatePlatform.windows:
        // 只取与 Release 版本一致的官方安装包；没有时再引导免安装压缩包。
        final String? setup = windowsInstallerUrl;
        if (setup != null) {
          return setup;
        }
        return assets.entries
            .where((MapEntry<String, String> e) =>
                e.key.endsWith('.zip') && e.key.contains('windows'))
            .map((MapEntry<String, String> e) => e.value)
            .firstOrNull;
      case UpdatePlatform.web:
      case UpdatePlatform.other:
        return null;
    }
  }
}

/// 比较两个 `0.1.2` 这样的版本号：a < b 返回负数，相等 0，a > b 正数。
int compareVersions(String a, String b) {
  final List<int> left = _parts(a);
  final List<int> right = _parts(b);
  final int n = left.length > right.length ? left.length : right.length;
  for (int i = 0; i < n; i++) {
    final int l = i < left.length ? left[i] : 0;
    final int r = i < right.length ? right[i] : 0;
    if (l != r) {
      return l.compareTo(r);
    }
  }
  return 0;
}

List<int> _parts(String version) {
  final String clean = version.trim().replaceFirst(RegExp('^v'), '');
  final String core = clean.split('-').first.split('+').first;
  return core
      .split('.')
      .map((String s) => int.tryParse(s) ?? 0)
      .toList(growable: false);
}

/// 检查 GitHub 上是否有比当前构建更新的版本。
///
/// 只用公开接口，不需要 token；失败时返回 null 而不是抛异常——
/// 页面里把 null 显示成「暂时查不到，可打开 Releases 看看」。
class UpdateChecker {
  UpdateChecker({
    http.Client? client,
    String currentVersion = AppMeta.version,
  })  : _client = client ?? createUpdateHttpClient(),
        currentVersion = currentVersion;

  final http.Client _client;
  final String currentVersion;

  static const String _apiBase = 'https://api.github.com/repos';

  Future<ReleaseInfo?> latest() async {
      try {
      final Uri uri = Uri.parse(
          '$_apiBase/${AppMeta.owner}/${AppMeta.repo}/releases/latest');
        final http.Response response = await _client.get(uri,
            headers: <String, String>{
              'Accept': 'application/vnd.github+json'
            }).timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
        return null;
        }
        final String? contentType = response.headers['content-type'];
        final RegExpMatch? charsetMatch = contentType == null
            ? null
            : RegExp(r'charset=([\w-]+)').firstMatch(contentType);
        final String body = decodeReleaseBody(
          response.bodyBytes,
          contentCharset: charsetMatch?.group(1),
        );
        final Object? decoded = jsonDecode(body);
        if (decoded is! Map<String, Object?>) {
        return null;
        }
        return ReleaseInfo.fromGitHubJson(decoded);
      } catch (_) {
      // 网络异常/非 JSON/超时：界面提示暂时查不到，可使用 Release 页面。
    return null;
  }
  }

  /// 是否有更新。拿不到发布信息时返回 null。
  Future<ReleaseInfo?> check() async {
    final ReleaseInfo? info = await latest();
    if (info == null || info.tag.isEmpty) {
      return null;
    }
    return compareVersions(info.version, currentVersion) > 0 ? info : null;
  }
}

/// 发布说明的字符安全整理：不把正文交给检查器或平台默认编码去做有损转换。
///
/// 更新器按 UTF-8 解析 GitHub API；如响应非 UTF-8 且响应头声明了另一种
/// 字符集，按声明的字符集显式解码，避免把多字节中文错误显示成乱码。
String decodeReleaseBody(List<int> bytes, {String? contentCharset}) {
  final String? charset = contentCharset?.trim().toLowerCase();
  if (charset != null &&
      charset.isNotEmpty &&
      charset != 'utf-8' &&
      charset != 'utf8') {
    try {
      return utf8.decode(bytes, allowMalformed: false);
    } on FormatException {
      try {
        return const Latin1Decoder(allowInvalid: true).convert(bytes);
      } on Object {
        return const Latin1Decoder(allowInvalid: true).convert(bytes);
      }
    }
  }
  return utf8.decode(bytes, allowMalformed: false);
}
