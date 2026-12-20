import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('发布流水线生成带版本号的主附件，并为旧 Windows 更新器保留兼容别名', () {
    final String workflow =
        File('.github/workflows/flutter.yml').readAsStringSync();
    expect(workflow, contains('luyu-android-\${VERSION}.apk'));
    expect(workflow, contains('luyu-windows-\${VERSION}.zip'));
    expect(workflow, contains('luyu-windows-setup-\${VERSION}.exe'));
    expect(workflow, contains('luyu-web-\${VERSION}.zip'));
    expect(workflow, contains(r'test "${GITHUB_REF_NAME}" = "v${VERSION}"'));
    expect(
      workflow,
      contains(r'cp "${WINDOWS_SETUP}" luyu-windows-setup.exe'),
      reason: '旧版 Windows 应用内更新固定查找 luyu-windows-setup.exe',
    );
    expect(workflow, contains(r'${{ steps.assets.outputs.android }}'));
    expect(workflow, contains(r'${{ steps.assets.outputs.windows_setup }}'));
    expect(workflow, contains(r'${{ steps.assets.outputs.windows_zip }}'));
    expect(workflow, contains(r'${{ steps.assets.outputs.web_zip }}'));
    expect(workflow, contains('python tools/build_release_notes.py'));
    expect(workflow, contains(r'${GITHUB_REF_NAME}'));
  });

  test('下载页使用正确项目来源、产品化内容与动态最新版本解析', () {
    final String html = File('web/download.html').readAsStringSync();
    expect(html, contains('华中科技大学《中文教材与教学资源》课程项目'));
    expect(html, isNot(contains('马来亚大学')));
    expect(html, isNot(contains('APP 内容开发')));
    expect(html, isNot(contains('学生作品')));
    for (final String screenshot in <String>[
      'product-home.png',
      'product-courses.png',
      'product-dialogue.png',
    ]) {
      expect(html, contains(screenshot));
      expect(File('web/$screenshot').existsSync(), isTrue, reason: screenshot);
    }
    expect(html, contains('/releases/latest'));
    expect(html, contains('data-set-lang="zh"'));
    expect(html, contains('data-set-lang="en"'));
    expect(html, contains('data-set-lang="ms"'));
    expect(html, contains('title="Bahasa Melayu"'));
    expect(html, contains('src="download.i18n.js"'));
    expect(html, contains('src="download.js"'));
    final String downloadJs = File('web/download.js').readAsStringSync();
    expect(downloadJs, contains('initialLanguage'));
    expect(downloadJs, contains('applyLanguage'));
    expect(downloadJs, contains("localStorage.setItem('luyu.download.lang'"));
    expect(downloadJs, contains('api.github.com/repos/'));
    expect(downloadJs, contains('luyu-android-'));
    expect(downloadJs, contains('luyu-windows-setup-'));
    expect(downloadJs, contains(r'luyu-windows-setup\.exe'));
    expect(downloadJs, contains('luyu-web-'));
    final String i18n = File('web/download.i18n.js').readAsStringSync();
    expect(i18n, contains('strings: {'));
    expect(i18n, contains('ui: {'));
    expect(i18n, contains('Vocational Mandarin Learning'));
    expect(i18n, contains('Pembelajaran Mandarin Vokasional'));
    expect(
        i18n, contains('Vocational Mandarin · Malaysia\'s tourism front line'));
    expect(i18n,
        contains('Mandarin Vokasional · Barisan hadapan pelancongan Malaysia'));
  });

  test('中英马 README 各有语言切换、项目来源且不再罗列版本更新流水账', () {
    final Map<String, String> docs = <String, String>{
      'README.zh-CN.md': '华中科技大学《中文教材与教学资源》课程项目',
      'README.md': 'Huazhong University of Science and Technology',
      'README.ms.md': 'Universiti Sains dan Teknologi Huazhong',
    };
    final Map<String, List<String>> otherLanguageLinks = <String, List<String>>{
      'README.zh-CN.md': <String>['README.md', 'README.ms.md'],
      'README.md': <String>['README.zh-CN.md', 'README.ms.md'],
      'README.ms.md': <String>['README.zh-CN.md', 'README.md'],
    };
    for (final MapEntry<String, String> entry in docs.entries) {
      final String text = File(entry.key).readAsStringSync();
      expect(text, contains(entry.value), reason: entry.key);
      for (final String link in otherLanguageLinks[entry.key]!) {
        expect(text, contains(link), reason: '${entry.key} 缺少语言切换 $link');
      }
      expect(text, contains('CHANGELOG.md'), reason: entry.key);
      expect(text, isNot(contains('马来亚大学')), reason: entry.key);
      expect(text, isNot(contains('v0.8.')), reason: '${entry.key} 不应包含旧版本流水账');
      expect(text.length, lessThan(16000), reason: '${entry.key} 应保持精简');
    }
    expect(
      File('README.md').readAsStringSync(),
      startsWith('# Luyu (旅语)\n\n[简体中文](README.zh-CN.md) | **English**'),
      reason: '主 README 默认应为英文',
    );
    expect(File('README.en.md').existsSync(), isFalse,
        reason: '英文已迁入主 README，避免两份英文正文漂移');
  });

  test('v0.9.3 Release 说明有中英马三份，可合并为三语发布正文', () {
    for (final String suffix in <String>['', '.en', '.ms']) {
      final File file = File('docs/release-notes-v0.9.3$suffix.md');
      expect(file.existsSync(), isTrue, reason: file.path);
      final String text = file.readAsStringSync();
      expect(text.startsWith('# '), isTrue, reason: file.path);
      expect(text.length, greaterThan(3000), reason: file.path);
    }
    final String workflow =
        File('.github/workflows/flutter.yml').readAsStringSync();
    expect(workflow, contains('Build trilingual release notes'));
    expect(workflow, contains('--out release-notes-body.md'));
    expect(File('tools/build_release_notes.py').existsSync(), isTrue);
    expect(File('web/download.i18n.js').existsSync(), isTrue);
  });

  test('v0.9.4 Release 说明有中英马三份并包含本版四项更新', () {
    for (final String suffix in <String>['', '.en', '.ms']) {
      final File file = File('docs/release-notes-v0.9.4$suffix.md');
      expect(file.existsSync(), isTrue, reason: file.path);
      final String text = file.readAsStringSync();
      expect(text.startsWith('# '), isTrue, reason: file.path);
      expect(text.length, greaterThan(2000), reason: file.path);
      expect(text, contains('0.9.4+40'), reason: file.path);
    }
    expect(File('docs/release-notes-v0.9.4.md').readAsStringSync(),
        contains('更多练法'));
    expect(File('docs/release-notes-v0.9.4.en.md').readAsStringSync(),
        contains('More ways to practise'));
    expect(File('docs/release-notes-v0.9.4.ms.md').readAsStringSync(),
        contains('Lebih banyak cara berlatih'));
  });

  test('v0.9.5 Release 说明有中英马三份并包含浮窗默认与课程统一页', () {
    for (final String suffix in <String>['', '.en', '.ms']) {
      final File file = File('docs/release-notes-v0.9.5$suffix.md');
      expect(file.existsSync(), isTrue, reason: file.path);
      final String text = file.readAsStringSync();
      expect(text.startsWith('# '), isTrue, reason: file.path);
      expect(text.length, greaterThan(2000), reason: file.path);
      expect(text, contains('0.9.5+41'), reason: file.path);
    }
    expect(File('docs/release-notes-v0.9.5.md').readAsStringSync(),
        contains('默认停靠右下角'));
    expect(File('docs/release-notes-v0.9.5.en.md').readAsStringSync(),
        contains('docked bottom-right'));
    expect(File('docs/release-notes-v0.9.5.ms.md').readAsStringSync(),
        contains('berlabuh kanan bawah'));
  });

  test('v0.9.6 Release 说明有中英马三份并包含语音、更新弹窗与个人化更新', () {
    for (final String suffix in <String>['', '.en', '.ms']) {
      final File file = File('docs/release-notes-v0.9.6$suffix.md');
      expect(file.existsSync(), isTrue, reason: file.path);
      final String text = file.readAsStringSync();
      expect(text.startsWith('# '), isTrue, reason: file.path);
      expect(text.length, greaterThan(2000), reason: file.path);
      expect(text, contains('0.9.6+42'), reason: file.path);
    }
    expect(File('docs/release-notes-v0.9.6.md').readAsStringSync(),
        contains('unverifiedSpeech'));
    expect(File('docs/release-notes-v0.9.6.en.md').readAsStringSync(),
        contains('update-notes parsing'));
    expect(File('docs/release-notes-v0.9.6.ms.md').readAsStringSync(),
        contains('nota keluaran'));
  });
}
