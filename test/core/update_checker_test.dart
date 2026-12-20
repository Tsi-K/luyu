import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luyu/core/update_checker.dart';

Map<String, Object?> _release({
  String tag = 'v0.1.2',
  List<String> assets = const <String>[],
}) {
  return <String, Object?>{
    'tag_name': tag,
    'html_url': 'https://github.com/Tsi-K/luyu/releases/tag/$tag',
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
        _release(assets: <String>['app-release.apk', 'luyu-web-v0.1.2.zip']),
      );
      expect(info.version, '0.1.2');
      expect(info.notes, '修好了情景课的声音');
      expect(info.assets, hasLength(2));
    });

    test('按平台取安装包：android 取 apk、windows 取 windows zip、web 无包', () {
      final ReleaseInfo info =
          ReleaseInfo.fromGitHubJson(_release(assets: <String>[
        'app-release.apk',
        'luyu-windows-v0.1.2.zip',
        'luyu-web-v0.1.2.zip',
      ]));
      expect(info.downloadFor(UpdatePlatform.android), endsWith('.apk'));
      expect(info.downloadFor(UpdatePlatform.windows), contains('windows'));
      expect(info.downloadFor(UpdatePlatform.web), isNull);
    });

    test('Windows 同时有安装包与压缩包时优先返回安装包', () {
      final ReleaseInfo info =
          ReleaseInfo.fromGitHubJson(_release(assets: <String>[
        'luyu-windows.zip',
        'luyu-windows-setup.exe',
      ]));
      expect(
        info.downloadFor(UpdatePlatform.windows),
        endsWith('luyu-windows-setup.exe'),
      );
    });

    test('版本化附件兼容：Android 读取带版本号 APK，Windows 旧更新器仍读兼容别名', () {
      final ReleaseInfo info =
          ReleaseInfo.fromGitHubJson(_release(tag: 'v0.9.4', assets: <String>[
        'luyu-web-0.9.4.zip',
        'luyu-windows-0.9.4.zip',
        'luyu-windows-setup-0.9.4.exe',
        'luyu-windows-setup.exe',
        'luyu-android-0.9.4.apk',
      ]));
      expect(
        info.downloadFor(UpdatePlatform.android),
        'https://example.com/luyu-android-0.9.4.apk',
      );
      expect(
        info.windowsInstallerUrl,
        'https://example.com/luyu-windows-setup.exe',
        reason: 'v0.9.3 及更早 Windows 更新器固定查找这个兼容别名',
      );
      expect(
        info.downloadFor(UpdatePlatform.windows),
        anyOf(
          endsWith('luyu-windows-setup-0.9.4.exe'),
          endsWith('luyu-windows-setup.exe'),
        ),
      );
    });

    test('解析 Release 资产 digest 并可按下载地址取回 SHA-256', () {
      final Map<String, Object?> json = _release(tag: 'v0.8.2');
      json['assets'] = <Object?>[
        <String, Object?>{
          'name': 'luyu-android.apk',
          'browser_download_url': 'https://example.com/luyu-android.apk',
          'digest': 'sha256:${List<String>.filled(32, 'AB').join()}',
        },
        <String, Object?>{
          'name': 'luyu-web.zip',
          'browser_download_url': 'https://example.com/luyu-web.zip',
        },
      ];
      final ReleaseInfo info = ReleaseInfo.fromGitHubJson(json);
      expect(
        info.sha256ForUrl('https://example.com/luyu-android.apk'),
        List<String>.filled(32, 'ab').join(),
      );
      expect(info.sha256ForUrl('https://example.com/luyu-web.zip'), isNull);
      expect(info.sha256ForUrl('https://example.com/other.apk'), isNull);
    });
  });

  group('UpdateChecker', () {
    test('远端版本更高时返回发布信息', () async {
      final http.Client client = MockClient((http.Request request) async {
        expect(request.url.path, contains('/repos/Tsi-K/luyu/releases/latest'));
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
      final http.Client client = MockClient(
        (http.Request request) async => http.Response('rate limited', 403),
      );
      expect(await UpdateChecker(client: client).check(), isNull);
    });
  });
}
