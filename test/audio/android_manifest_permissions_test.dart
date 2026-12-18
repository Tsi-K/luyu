@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Android release 构建只合并 `src/main/AndroidManifest.xml`；
/// debug / profile 清单里的权限不会进入正式包。这里用静态断言守住
/// 「正式包能联网下载离线识别模型」这一发布前提。
void main() {
  test('主清单声明 INTERNET 与 RECORD_AUDIO，release 包才能下载模型并录音', () {
    final File manifest = File('android/app/src/main/AndroidManifest.xml');
    expect(manifest.existsSync(), isTrue);
    final String xml = manifest.readAsStringSync();
    expect(xml, contains('android.permission.INTERNET'));
    expect(xml, contains('android.permission.RECORD_AUDIO'));
  });
}
