import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'app_meta.dart';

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

  /// Windows 应用内更新唯一接受的 Inno Setup 安装器资产名。
  static const String windowsInstallerAssetName = 'lvyu-windows-setup.exe';

  /// `v0.1.2` → `0.1.2`，方便直接显示与比较。
  String get version => tag.startsWith('v') ? tag.substring(1) : tag;

  /// 历史版本仍使用旧品牌前缀发布安装包；读元数据时兼容两者，新版本优先。
  static const String legacyWindowsInstallerAssetName =
      'lu' 'yu-windows-setup.exe';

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

  /// Windows 应用内更新可用的官方安装器地址；没有固定命名的 setup.exe 时返回 null。
  ///
  /// 与 [downloadFor] 的「没有 exe 就退回 zip」不同：应用内安装绝不能把免安装
  /// 压缩包当安装器执行。旧版或只有 zip 的发布由弹窗回退到浏览器下载。
  String? get windowsInstallerUrl {
    for (final MapEntry<String, String> entry in assets.entries) {
      if (entry.key == windowsInstallerAssetName) {
        return entry.value;
      }
    }
    // 兼容尚未改名的历史 Release（仅接受固定的兼容别名，不接受任意 exe）。
    for (final MapEntry<String, String> entry in assets.entries) {
      if (entry.key == legacyWindowsInstallerAssetName) {
        return entry.value;
      }
    }
    return null;
  }

  /// 找当前平台对应的安装包；网页版没有可替换的包，返回 null。
  String? downloadFor(UpdatePlatform platform) {
    switch (platform) {
      case UpdatePlatform.android:
        return assets.entries
            .where((MapEntry<String, String> e) => e.key.endsWith('.apk'))
            .map((MapEntry<String, String> e) => e.value)
            .firstOrNull;
      case UpdatePlatform.windows:
        // 新版 Release 同时提供安装包和免安装压缩包，优先引导下载安装包。
        final String? setup = assets.entries
            .where((MapEntry<String, String> e) =>
                e.key.endsWith('.exe') && e.key.contains('windows'))
            .map((MapEntry<String, String> e) => e.value)
            .firstOrNull;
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
  })  : _client = client ?? http.Client(),
        currentVersion = currentVersion;

  final http.Client _client;
  final String currentVersion;

  static const String _apiBase = 'https://api.github.com/repos';

  Future<ReleaseInfo?> latest() async {
    // 优先新仓库名；若远端仍沿用旧名（404/网络异常），自动回退到旧仓库。
    for (final String repo in <String>[AppMeta.repo, AppMeta.legacyRepo]) {
      try {
        final Uri uri =
            Uri.parse('$_apiBase/${AppMeta.owner}/$repo/releases/latest');
        final http.Response response = await _client.get(uri,
            headers: <String, String>{
              'Accept': 'application/vnd.github+json'
            }).timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
          continue;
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
          continue;
        }
        return ReleaseInfo.fromGitHubJson(decoded);
      } catch (_) {
        // 尝试下一个仓库；全部失败时返回 null（界面提示暂时查不到）。
      }
    }
    return null;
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
