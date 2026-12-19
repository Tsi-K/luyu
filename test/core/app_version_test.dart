import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_meta.dart';

/// 发版回归：安装包版本（pubspec.yaml → Windows 资源 / Inno Setup）与
/// 检查更新用的版本（[AppMeta.version]）必须同源，避免出现「更新提示永远
/// 提醒同一个版本」或安装包版本号与界面不一致。
void main() {
  test('AppMeta.version 与 pubspec.yaml 的版本号同源且带正整数构建号', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final RegExpMatch? match = RegExp(
      r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+([0-9]+))?\s*$',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match, isNotNull, reason: 'pubspec.yaml 缺少形如 0.8.0+24 的 version');
    final String base = match!.group(1)!;
    expect(
      AppMeta.version == base || AppMeta.version.startsWith('$base.'),
      isTrue,
      reason: 'AppMeta.version 应为 pubspec 版本或同源的四段热修版本',
    );
    expect(
      match.group(2),
      isNotNull,
      reason: 'pubspec.yaml 的 version 需要 +构建号（供 Windows 资源版本与产物区分）',
    );
    expect(int.parse(match.group(2)!), greaterThan(0));
  });

  test('0.8.5.2 Android 热修版本号与安装器匹配修复的版本为 0.8.5+31', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    expect(
      RegExp(r'^version:\s*0\.8\.5\+31\s*$', multiLine: true).hasMatch(pubspec),
      isTrue,
    );
    expect(AppMeta.version, '0.8.5.2');
  });
}
