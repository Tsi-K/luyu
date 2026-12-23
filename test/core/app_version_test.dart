import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_meta.dart';

/// 发版回归：安装包版本（pubspec.yaml → Windows 资源 / Inno Setup）与
/// 检查更新用的版本（[AppMeta.version]）必须同源，避免出现「更新提示永远
/// 提醒同一个版本」或安装包版本号与界面不一致。
void main() {
  test('AppMeta.version 与 pubspec.yaml 的三段版本号一致且带正整数构建号', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final RegExpMatch? match = RegExp(
      r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+([0-9]+))?\s*$',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match, isNotNull, reason: 'pubspec.yaml 缺少形如 0.8.0+24 的 version');
    expect(AppMeta.version, match!.group(1));
    expect(RegExp(r'^\d+\.\d+\.\d+$').hasMatch(AppMeta.version), isTrue,
        reason: '发布版本统一使用三段版本号，不再使用四段热修号');
    expect(
      match.group(2),
      isNotNull,
      reason: 'pubspec.yaml 的 version 需要 +构建号（供 Windows 资源版本与产物区分）',
    );
    expect(int.parse(match.group(2)!), greaterThan(0));
  });

  test('v0.9.14 头像截取、生词学习、阿游新形象、更新回退与下拉选择版本的版本号为 0.9.14+50', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    expect(
      RegExp(r'^version:\s*0\.9\.14\+50\s*$', multiLine: true).hasMatch(pubspec),
      isTrue,
    );
    expect(AppMeta.version, '0.9.14');
    expect(pubspec, contains('name: lvyu'));
    expect(pubspec, isNot(contains('name: luyu')));
  });
}
