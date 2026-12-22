import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lvyu/core/update_checker.dart';

Map<String, Object?> _release({
  String tag = 'v0.1.2',
  List<String> assets = const <String>[],
}) {
  return <String, Object?>{
    'tag_name': tag,
    'html_url': 'https://github.com/Tsi-K/lvyu/releases/tag/$tag',
    'body': '  修好了情景课的声音  ',
    'assets': <Object?>[
      for (final String name in assets)
        <String, Object?>{
          'name': name,
          'browser_download_url': 'https://example.com/$name',
        },
    ],
  };
}

void main() {
  group('compareVersions', () {
    test('按数字而不是字典序比较', () {
      expect(compareVersions('0.1.10', '0.1.9'), greaterThan(0));
      expect(compareVersions('0.2.0', '0.1.9'), greaterThan(0));
      expect(compareVersions('v0.1.2', '0.1.2'), 0);
      expect(compareVersions('0.1.1', '0.1.2'), lessThan(0));
      expect(compareVersions('0.1.2+3', '0.1.2'), 0);
    });
  });

  group('ReleaseInfo', () {
    test('解析 assets 与版本号', () {
      final ReleaseInfo info = ReleaseInfo.fromGitHubJson(
        _release(assets: <String>['app-release.apk', 'lvyu-web-v0.1.2.zip']),
      );
      expect(info.version, '0.1.2');
      expect(info.notes, '修好了情景课的声音');
      expect(info.assets, hasLength(2));
    });

    test('按平台取安装包：android 取 apk、windows 取 windows zip、web 无包', () {
      final ReleaseInfo info =
          ReleaseInfo.fromGitHubJson(_release(assets: <String>[
        'app-release.apk',
        'lvyu-windows-v0.1.2.zip',
        'lvyu-web-v0.1.2.zip',
      ]));
      expect(info.downloadFor(UpdatePlatform.android), endsWith('.apk'));
      expect(info.downloadFor(UpdatePlatform.windows), contains('windows'));
      expect(info.downloadFor(UpdatePlatform.web), isNull);
    });

    test('v0.9.9：Android 读取版本化 APK，Windows 只取版本化安装器', () {
      final ReleaseInfo info =
          ReleaseInfo.fromGitHubJson(_release(tag: 'v0.9.4', assets: <String>[
        'lvyu-web-0.9.4.zip',
        'lvyu-windows-0.9.4.zip',
        'lvyu-windows-setup-0.9.4.exe',
        'lvyu-android-0.9.4.apk',
      ]));
      expect(
        info.downloadFor(UpdatePlatform.android),
        'https://example.com/lvyu-android-0.9.4.apk',
      );
      expect(
        info.windowsInstallerUrl,
        'https://example.com/lvyu-windows-setup-0.9.4.exe',
        reason: '安装器资产名与 Release 版本逐字一致',
      );
      expect(
        info.downloadFor(UpdatePlatform.windows),
          endsWith('lvyu-windows-setup-0.9.4.exe'),
      );
      expect(info.windowsInstallerAssetName, 'lvyu-windows-setup-0.9.4.exe');
    });

    test('v0.9.9：拒绝无版本新旧别名及版本不匹配的 setup', () {
      final ReleaseInfo info =
          ReleaseInfo.fromGitHubJson(_release(tag: 'v0.9.9', assets: <String>[
        'lvyu-windows-0.9.9.zip',
        'lvyu-windows-setup.exe',
        'luyu-windows-setup.exe',
        'luyu-windows-setup-0.9.9.exe',
        'lvyu-windows-setup-0.9.8.exe',
      ]));
      expect(info.windowsInstallerUrl, isNull);
      expect(
        info.downloadFor(UpdatePlatform.windows),
        'https://example.com/lvyu-windows-0.9.9.zip',
        reason: '没有精确匹配的版本化安装器时只能下载便携包',
      );
    });

    test('Windows 同时有匹配的版本化安装器与压缩包时优先返回安装器', () {
      final ReleaseInfo info =
          ReleaseInfo.fromGitHubJson(_release(tag: 'v0.9.9', assets: <String>[
        'lvyu-windows-0.9.9.zip',
        'lvyu-windows-setup-0.9.9.exe',
      ]));
      expect(
        info.downloadFor(UpdatePlatform.windows),
        endsWith('lvyu-windows-setup-0.9.9.exe'),
      );
    });

    test('解析 Release 资产 digest 并可按下载地址取回 SHA-256', () {
      final Map<String, Object?> json = _release(tag: 'v0.8.2');
      json['assets'] = <Object?>[
        <String, Object?>{
          'name': 'lvyu-android.apk',
          'browser_download_url': 'https://example.com/lvyu-android.apk',
          'digest': 'sha256:${List<String>.filled(32, 'AB').join()}',
        },
        <String, Object?>{
          'name': 'lvyu-web.zip',
          'browser_download_url': 'https://example.com/lvyu-web.zip',
        },
      ];
      final ReleaseInfo info = ReleaseInfo.fromGitHubJson(json);
      expect(
        info.sha256ForUrl('https://example.com/lvyu-android.apk'),
        List<String>.filled(32, 'ab').join(),
      );
      expect(info.sha256ForUrl('https://example.com/lvyu-web.zip'), isNull);
      expect(info.sha256ForUrl('https://example.com/other.apk'), isNull);
    });
  });

  group('UpdateChecker', () {
    test('远端版本更高时返回发布信息', () async {
      final http.Client client = MockClient((http.Request request) async {
        expect(request.url.path, contains('/repos/Tsi-K/lvyu/releases/latest'));
        return http.Response(
          jsonEncode(_release(tag: 'v0.1.3')),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });
      final ReleaseInfo? info =
          await UpdateChecker(client: client, currentVersion: '0.1.2').check();
      expect(info?.version, '0.1.3');
    });

    test('同版本不提示更新', () async {
      final http.Client client = MockClient(
        (http.Request request) async =>
            http.Response(jsonEncode(_release(tag: 'v0.1.2')), 200),
      );
      expect(
        await UpdateChecker(client: client, currentVersion: '0.1.2').check(),
        isNull,
      );
    });

    test('接口失败时安静返回 null', () async {
      int requests = 0;
      final http.Client client = MockClient(
        (http.Request request) async {
          requests++;
          expect(request.url.host, 'api.github.com');
          expect(request.url.path, '/repos/Tsi-K/lvyu/releases/latest');
          return http.Response('rate limited', 403);
        },
      );
      expect(await UpdateChecker(client: client).check(), isNull);
      expect(requests, 1, reason: 'v0.9.9 不再回退旧仓库路径');
    });
  });
}
