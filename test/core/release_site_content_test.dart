import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('发布流水线生成带版本号的主附件，并为旧 Windows 更新器保留兼容别名', () {
    final String workflow =
        File('.github/workflows/flutter.yml').readAsStringSync();
    expect(workflow, contains('lvyu-android-\${VERSION}.apk'));
    expect(workflow, contains('lvyu-windows-\${VERSION}.zip'));
    expect(workflow, contains('lvyu-windows-setup-\${VERSION}.exe'));
    expect(workflow, contains('lvyu-web-\${VERSION}.zip'));
    expect(workflow, contains(r'test "${GITHUB_REF_NAME}" = "v${VERSION}"'));
    expect(
      workflow,
      contains(r'cp "${WINDOWS_SETUP}" lvyu-windows-setup.exe'),
      reason: 'v0.9.8+ 客户端优先读取新品牌固定别名 lvyu-windows-setup.exe',
    );
    expect(
      workflow,
      contains(r'cp "${WINDOWS_SETUP}" luyu-windows-setup.exe'),
      reason: 'v0.9.7 及更早 Windows 客户端只查找旧拼写固定别名 luyu-windows-setup.exe',
    );
    final RegExpMatch? releaseFiles = RegExp(
      r'files: \|\s*\n([\s\S]*?)\n\s*draft:',
    ).firstMatch(workflow);
    expect(releaseFiles, isNotNull, reason: 'Release 步骤应有明确的 files 上传清单');
    final String uploaded = releaseFiles!.group(1)!;
    expect(uploaded, contains(r'${{ steps.assets.outputs.windows_setup }}'),
        reason: '带版本号的新主文件名');
    expect(uploaded, contains('lvyu-windows-setup.exe'),
        reason: 'v0.9.8+ 无版本主别名');
    expect(uploaded, contains('luyu-windows-setup.exe'),
        reason: '历史兼容别名，供 v0.9.7 及更早客户端后台更新');
    expect(workflow, contains(r'${{ steps.assets.outputs.android }}'));
    expect(workflow, contains(r'${{ steps.assets.outputs.windows_setup }}'));
    expect(workflow, contains(r'${{ steps.assets.outputs.windows_zip }}'));
    expect(workflow, contains(r'${{ steps.assets.outputs.web_zip }}'));
    expect(workflow, contains('Resolve release notes'));
    expect(
        workflow, contains(r'FILE="docs/release-notes-${GITHUB_REF_NAME}.md"'));
    expect(workflow, isNot(contains('build_release_notes.py')));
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
    expect(downloadJs, contains("localStorage.setItem('lvyu.download.lang'"));
    expect(downloadJs, contains('api.github.com/repos/'));
    expect(downloadJs, contains('lvyu-android-'));
    expect(downloadJs, contains('lvyu-windows-setup-'));
    expect(downloadJs, contains(r'lvyu-windows-setup\.exe'));
    expect(downloadJs, contains('lvyu-web-'));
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
      startsWith('# Lvyu (旅语)\n\n[简体中文](README.zh-CN.md) | **English**'),
      reason: '主 README 默认应为英文',
    );
    expect(File('README.en.md').existsSync(), isFalse,
        reason: '英文已迁入主 README，避免两份英文正文漂移');
  });

  test('发布说明只维护单语中文：v0.9.3 至 v0.9.7 不再保留英 / 马译文', () {
    for (final String version in <String>[
      '0.9.3',
      '0.9.4',
      '0.9.5',
      '0.9.6',
      '0.9.7',
    ]) {
      final File zh = File('docs/release-notes-v$version.md');
      expect(zh.existsSync(), isTrue, reason: zh.path);
      final String text = zh.readAsStringSync();
      expect(text.startsWith('# '), isTrue, reason: zh.path);
      expect(text.length, greaterThan(2000), reason: zh.path);
      for (final String suffix in <String>['.en', '.ms']) {
        final File translated = File('docs/release-notes-v$version$suffix.md');
        expect(translated.existsSync(), isFalse,
            reason: '${translated.path} 应已移除，Release 说明不再维护多语');
      }
    }
    expect(File('docs/release-notes-v0.9.6.md').readAsStringSync(),
        contains('unverifiedSpeech'));
  });

  test('v0.9.8 的「关于 / 升级公告」内置本版中文单语说明，原字节同步无乱码', () {
    final File zh = File('docs/release-notes-v0.9.8.md');
    final File bundled = File('assets/release_notes/notes.md');
    expect(zh.existsSync(), isTrue, reason: zh.path);
    expect(bundled.existsSync(), isTrue, reason: bundled.path);
    final List<int> source = zh.readAsBytesSync();
    expect(bundled.readAsBytesSync(), source, reason: '内置说明应按原字节同步，不经过有损转码');
    final String text = zh.readAsStringSync();
    expect(text.length, greaterThan(3500),
        reason: 'v0.9.8 发布说明应完整覆盖改名、指引、视觉与后台更新');
    expect(text.startsWith('# 旅语 Lvyu v0.9.8'), isTrue);
    expect(text, contains('0.9.8+44'));
    expect(text, contains('applicationId'));
    expect(text, contains('四步会客'));
    expect(text, contains('升级后首开弹窗'));
    expect(text, contains('后台下载'));
    expect(text.contains('\uFFFD'), isFalse, reason: '发布说明不能含替换字符造成的乱码');
    expect(File('docs/release-notes-v0.9.8.en.md').existsSync(), isFalse);
    expect(File('docs/release-notes-v0.9.8.ms.md').existsSync(), isFalse);
  });

  test('发布工作流直接读取单语中文说明；README 与下载页继续保留三语', () {
    final String workflow =
        File('.github/workflows/flutter.yml').readAsStringSync();
    expect(workflow, contains('Resolve release notes'));
    expect(
        workflow, contains(r'FILE="docs/release-notes-${GITHUB_REF_NAME}.md"'));
    expect(workflow, contains(r'test -s "$FILE"'));
    expect(workflow, contains(r'body_path: ${{ steps.notes.outputs.file }}'));
    expect(workflow, isNot(contains('Build trilingual release notes')));
    expect(workflow, isNot(contains('build_release_notes.py')));
    expect(workflow, isNot(contains('--out release-notes-body.md')));
    expect(File('tools/build_release_notes.py').existsSync(), isFalse,
        reason: '三语合并脚本随发布说明口径回退一并移除');
    expect(File('web/download.i18n.js').existsSync(), isTrue);
    for (final String readme in <String>[
      'README.md',
      'README.zh-CN.md',
      'README.ms.md',
    ]) {
      expect(File(readme).existsSync(), isTrue, reason: readme);
    }
  });
}
