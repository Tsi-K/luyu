import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('发布流水线只生成带版本号的主附件，不再上传任何 Windows 无版本别名', () {
    final String workflow =
        File('.github/workflows/flutter.yml').readAsStringSync();
    expect(workflow, contains('lvyu-android-\${VERSION}.apk'));
    expect(workflow, contains('lvyu-windows-\${VERSION}.zip'));
    expect(workflow, contains('lvyu-windows-setup-\${VERSION}.exe'));
    expect(workflow, contains('lvyu-web-\${VERSION}.zip'));
    expect(workflow, contains(r'test "${GITHUB_REF_NAME}" = "v${VERSION}"'));
    final String iss =
        File('windows/installer/lvyu_setup.iss').readAsStringSync();
    expect(
      iss,
      contains('OutputBaseFilename=lvyu-windows-setup-{#AppVersion}'),
    );
    expect(workflow, contains('dist/lvyu-windows-setup-*.exe'));
    expect(
      workflow,
      isNot(contains('luyu-windows-setup.exe')),
      reason: '旧品牌无版本别名已移除',
    );
    expect(
      workflow,
      contains(
        r'cp dist/windows-installer/lvyu-windows-setup-*.exe "${WINDOWS_SETUP}"',
      ),
    );
    final RegExpMatch releaseFiles = RegExp(
      r'files: \|\s*\n([\s\S]*?)\n\s*draft:',
    ).firstMatch(workflow)!;
    final String uploaded = releaseFiles.group(1)!;
    expect(
      uploaded,
      contains(r'${{ steps.assets.outputs.windows_setup }}'),
      reason: '唯一 Windows 安装器附件是带版本号的主文件名',
    );
    expect(
      uploaded,
      isNot(contains('lvyu-windows-setup.exe')),
      reason: '不再保留新品牌无版本别名',
    );
    expect(
      uploaded,
      isNot(contains('luyu-windows-setup.exe')),
      reason: '不再保留旧品牌兼容别名',
    );
    expect(uploaded, contains(r'${{ steps.assets.outputs.android }}'));
    expect(uploaded, contains(r'${{ steps.assets.outputs.windows_zip }}'));
    expect(uploaded, contains(r'${{ steps.assets.outputs.web_zip }}'));
    expect(workflow, contains('Resolve release notes'));
    expect(
      workflow,
      contains(r'FILE="docs/release-notes-${GITHUB_REF_NAME}.md"'),
    );
    expect(workflow, isNot(contains('build_release_notes.py')));
  });

  test('官方下载页迁入获认可的南洋手帖设计，保留项目来源、三语与动态最新版本解析', () {
    final String html = File('web/download.html').readAsStringSync();
    expect(html, contains('华中科技大学《中文教材与教学资源》课程项目'));
    expect(html, isNot(contains('马来亚大学')));
    expect(html, isNot(contains('APP 内容开发')));
    expect(html, isNot(contains('学生作品')));
    for (final String screenshot in <String>[
      'product-home.png',
      'product-courses.png',
      'product-dialogue.png',
      'map-desktop.png',
      'map-west-390.png',
    ]) {
      expect(html, contains(screenshot));
      expect(
        File('web/download-assets/images/$screenshot').existsSync(),
        isTrue,
        reason: screenshot,
      );
    }
    // This is the live official page: no standalone-review labels, no index ban.
    for (final String retired in <String>[
      '独立设计预览',
      '独立视觉预览',
      '设计预览',
      '视觉提案',
      '未替换正式下载页',
      'design/download-preview/',
      'preview.css',
      'preview.js',
      'preview.i18n.js',
      'name="robots"',
    ]) {
      expect(html, isNot(contains(retired)), reason: retired);
    }
    for (final String approvedDesign in <String>[
      '一句中文，',
      '说进风景里。',
      'hero-stamp',
      'window-wall',
      'chapter--clay',
      'chapter--gold',
      'chapter--night',
      'ticket--win',
      'ticket--android',
      'ticket--web',
      'shot-dialog',
      'journey-dock',
    ]) {
      expect(html, contains(approvedDesign), reason: approvedDesign);
    }
    expect(html, contains('href="download.css"'));
    expect(html, contains('src="download.i18n.js?v=1"'));
    expect(html, contains('src="download.js?v=1"'));
    expect(html, contains('data-lang="zh"'));
    expect(html, contains('data-lang="en"'));
    expect(html, contains('data-lang="ms"'));
    expect(html, contains('title="Bahasa Melayu"'));
    expect(html, contains('id="hero-primary"'));
    expect(html, contains('id="smart-download"'));
    expect(html, contains('data-release-version'));
    expect(html, contains('data-release-number'));
    expect(html, contains('data-release-page'));
    expect(html, contains('data-download="windows"'));
    expect(html, contains('data-download="windowsZip"'));
    expect(html, contains('data-download="android"'));
    expect(html, contains('data-download="webZip"'));
    expect(html, contains('data-file="windows"'));
    expect(html, contains('data-size="android"'));
    expect(html, contains('data-i18n="footer.note"'));
    expect(html, contains('官方下载'));

    final String downloadJs = File('web/download.js').readAsStringSync();
    expect(downloadJs, contains('initialLanguage'));
    expect(downloadJs, contains('applyLanguage'));
    expect(downloadJs, contains('var LANG_KEY = "lvyu.download.lang"'));
    expect(downloadJs, contains('localStorage.setItem(LANG_KEY, lang)'));
    expect(downloadJs, isNot(contains('lvyu.preview.lang')));
    expect(downloadJs, isNot(contains('LVYU_PREVIEW_I18N')));
    expect(downloadJs, contains('api.github.com/repos/'));
    expect(downloadJs, contains('"/releases/latest"'));
    expect(downloadJs, contains('lvyu-android-'));
    expect(downloadJs, contains('lvyu-windows-setup-'));
    expect(downloadJs, contains('lvyu-windows-'));
    expect(downloadJs, isNot(contains('luyu-windows-setup')));
    expect(downloadJs, isNot(contains('lvyu-windows-setup.exe')));
    expect(downloadJs, contains(r'\d+(?:\.\d+)+\.exe'));
    expect(downloadJs, contains('lvyu-web-'));
    expect(downloadJs, contains('ASSET_PATTERNS'));
    expect(downloadJs, contains('normaliseApiRelease'));
    expect(downloadJs, contains('loadLatestRelease'));
    expect(downloadJs, contains('releaseTokensFor'));
    expect(downloadJs, contains('formatText'));
    expect(downloadJs, contains('platformDestination'));
    expect(downloadJs, contains('SNAPSHOT'));
    expect(downloadJs, contains('data-release-version'));
    expect(downloadJs, contains('data-download='));
    expect(downloadJs, contains('data-release-page'));
    expect(downloadJs, contains('demo-audio'));

    final String i18n = File('web/download.i18n.js').readAsStringSync();
    expect(i18n, contains('window.LVYU_DOWNLOAD_I18N = {'));
    expect(i18n, contains('strings: {'));
    expect(
      i18n,
      contains(
        'Vocational Mandarin learning for Malaysia\'s tourism and hospitality front line.',
      ),
    );
    expect(
      i18n,
      contains(
        'Pembelajaran Mandarin vokasional untuk barisan hadapan pelancongan dan hospitaliti Malaysia.',
      ),
    );
    expect(i18n, contains('Official downloads'));
    expect(i18n, contains('Muat turun rasmi'));
    expect(i18n, contains('header.releasePill'));
    expect(i18n, contains('hero.note'));
    expect(i18n, contains('footer.note'));
    expect(i18n, contains('release.badgeKnown'));
    for (final String token in <String>[
      '{version}',
      '{releaseDate}',
      '{windowsZipSize}',
      '{webZipSize}',
    ]) {
      expect(i18n, contains(token), reason: token);
    }
    for (final String retired in <String>[
      'standalone download-page preview',
      '视觉提案',
      '独立设计预览',
      '独立视觉预览',
      'Independent visual preview',
      'design preview',
      'Design preview',
      'Cadangan visual',
      'Pratonton reka bentuk',
      'Pratonton visual bebas',
    ]) {
      expect(i18n, isNot(contains(retired)), reason: retired);
    }

    // 无 JS／API 受阻时显示的是已发布的 v0.10.2 真实快照，不是旧版或虚构版本。
    expect(downloadJs, contains('version: "0.10.2"'));
    expect(downloadJs, contains('versionLabel: "v0.10.2"'));
    expect(downloadJs, contains('dateDisplay: "2026.12.25"'));
    for (final String snapshotFact in <String>[
      'lvyu-windows-setup-0.10.2.exe", size: 63938868',
      'lvyu-windows-0.10.2.zip", size: 81509760',
      'lvyu-android-0.10.2.apk", size: 260856819',
      'lvyu-web-0.10.2.zip", size: 78611949',
    ]) {
      expect(downloadJs, contains(snapshotFact), reason: snapshotFact);
    }
    expect(html, contains('官方下载 · v0.10.2'));
    expect(html, contains('发布于 2026.12.25'));
    expect(html, contains('data-size="web">78.6 MB'));
    expect(html, contains('lvyu-web-0.10.2.zip'));
    expect(html, contains('releases/tag/v0.10.2'));

    final String css = File('web/download.css').readAsStringSync();
    expect(css, contains('download-assets/fonts/NotoSerifSC-SemiBold.ttf'));
    expect(css, contains('download-assets/brand/kisi-tile-ivory.svg'));
    expect(css, isNot(contains('url("assets/')));
    expect(css, isNot(contains('视觉提案')));
  });

  test('官方下载页的示范短句与真实随包音频统一为工作服务「欢迎光临」', () {
    final String html = File('web/download.html').readAsStringSync();
    final String i18n = File('web/download.i18n.js').readAsStringSync();
    final String downloadJs = File('web/download.js').readAsStringSync();
    for (final String approved in <String>[
      '<p class="phrase-zh" lang="zh-Hans">欢迎光临。</p>',
      '<p class="phrase-pinyin">huān yíng guāng lín.</p>',
      '<p class="postcard-zh" lang="zh-Hans">欢迎光临。</p>',
      '<p class="postcard-pinyin">huān yíng guāng lín.</p>',
      '<p class="postcard-tr">Welcome! <i>·</i> Selamat datang.</p>',
      '<span><b>欢迎光临。</b><small>huān yíng guāng lín.</small></span>',
      '工作服务 · 文旅一线',
      'aria-label="播放示范音：欢迎光临。"',
      'src="download-assets/audio/exp_service_02.mp3"',
    ]) {
      expect(html, contains(approved), reason: approved);
    }
    expect(html, isNot(contains('exp_role_guide_01')));
    // 首页实拍已换成同一条工作服务短句的新真机/WASM 画面，旧句与旧替代
    // 文本都不再留在正式页源文件中。
    expect(html, isNot(contains('请跟我走')));
    expect(html, isNot(contains('qǐng gēn wǒ zǒu')));
    expect(i18n, isNot(contains('请跟我走')));
    expect(i18n, isNot(contains('Please follow me')));
    expect(i18n, isNot(contains('Sila ikut saya')));
    for (final String alt in <String>[
      '旅语首页实拍：今日开口一句“欢迎光临”，以及课程、闯关、进度三条学习主线',
      'Lvyu home screen capture: Today\'s line “欢迎光临”, plus Courses, Journey and Progress',
      'Tangkapan halaman utama Lvyu: Ayat hari ini “欢迎光临”, serta Kursus, Pengembaraan dan Kemajuan',
    ]) {
      expect(i18n, contains(alt), reason: alt);
    }
    expect(
      'src="download-assets/images/product-home.png?v=2"'
          .allMatches(html)
          .length,
      3,
      reason: '两处首页实拍与弹窗默认图都应引用新版截图并避开旧缓存',
    );
    expect(
      html,
      isNot(contains('src="download-assets/images/product-home.png"')),
    );
    expect(
      downloadJs,
      contains('src: "download-assets/images/product-home.png?v=2"'),
    );
    expect(
      downloadJs,
      isNot(contains('src: "download-assets/images/product-home.png"')),
    );
    for (final String updated in <String>[
      '"practice.lede": "从迎客时最常说的一句「欢迎光临」开始。',
      '"phrase.badge": "工作服务 · 文旅一线"',
      '"audio.ariaPlay": "播放示范音：欢迎光临。"',
      '"audio.ariaPause": "暂停示范音：欢迎光临。"',
      '"closing.lede": "从一句「欢迎光临」开始。',
      'Start with one of the warmest everyday lines in hospitality: “欢迎光临” — Welcome.',
      '"phrase.badge": "Workplace service · Front line"',
      '"audio.ariaPlay": "Play demo audio: 欢迎光临。"',
      'Start with one welcoming line — “欢迎光临” (Welcome).',
      'Mulakan dengan ayat sambutan yang biasa didengar di tempat kerja: “欢迎光临” — Selamat datang.',
      '"phrase.badge": "Perkhidmatan kerja · Barisan hadapan"',
      '"audio.ariaPlay": "Mainkan audio demo: 欢迎光临。"',
      'Mulakan dengan satu ayat sambutan — “欢迎光临” (Selamat datang).',
    ]) {
      expect(i18n, contains(updated), reason: updated);
    }
    expect(i18n, isNot(contains('exp_role_guide_01')));
    expect(downloadJs, isNot(contains('exp_role_guide_01')));

    final File bundledAudio = File('assets/audio/exp_service_02.mp3');
    final File webAudio = File('web/download-assets/audio/exp_service_02.mp3');
    expect(webAudio.existsSync(), isTrue);
    expect(bundledAudio.existsSync(), isTrue);
    expect(webAudio.readAsBytesSync(), bundledAudio.readAsBytesSync());
    expect(webAudio.lengthSync(), greaterThan(9000));
    expect(
      File('web/download-assets/audio/exp_role_guide_01.mp3').existsSync(),
      isFalse,
      reason: '旧示范音已替换，不应继续作为正式页资源保留',
    );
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
    expect(
      File('README.en.md').existsSync(),
      isFalse,
      reason: '英文已迁入主 README，避免两份英文正文漂移',
    );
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
        expect(
          translated.existsSync(),
          isFalse,
          reason: '${translated.path} 应已移除，Release 说明不再维护多语',
        );
      }
    }
    expect(
      File('docs/release-notes-v0.9.6.md').readAsStringSync(),
      contains('unverifiedSpeech'),
    );
  });

  test('v0.10.2 的「关于 / 升级公告」内置本版中文单语说明，原字节同步无乱码', () {
    final File zh = File('docs/release-notes-v0.10.2.md');
    final File bundled = File('assets/release_notes/notes.md');
    expect(zh.existsSync(), isTrue, reason: zh.path);
    expect(bundled.existsSync(), isTrue, reason: bundled.path);
    expect(
      bundled.readAsBytesSync(),
      zh.readAsBytesSync(),
      reason: '内置说明应按原字节同步，不经过有损转码',
    );
    final String text = zh.readAsStringSync();
    expect(text.length, greaterThan(2000));
    expect(text.startsWith('# 旅语 Lvyu v0.10.2'), isTrue);
    expect(text, contains('0.10.2+56'));
    expect(text, contains('欢迎光临'));
    expect(text, contains('exp_service_02.mp3'));
    expect(text, contains('1.800 秒'));
    expect(text, contains('400 毫秒'));
    expect(text, contains('startup_surface_test.dart'));
    expect(text, contains('三语替代文本'));
    expect(text, contains('旧数据迁移'));
    expect(text.contains('\uFFFD'), isFalse, reason: '发布说明不能含替换字符造成的乱码');
    expect(File('docs/release-notes-v0.10.2.en.md').existsSync(), isFalse);
    expect(File('docs/release-notes-v0.10.2.ms.md').existsSync(), isFalse);
    expect(File('docs/release-notes-v0.10.1.md').existsSync(), isTrue,
        reason: '上一版发布说明保留为历史记录');
    expect(File('docs/release-notes-v0.10.0.md').existsSync(), isTrue);
  });

  test('发布工作流直接读取单语中文说明；README 与下载页继续保留三语', () {
    final String workflow =
        File('.github/workflows/flutter.yml').readAsStringSync();
    expect(workflow, contains('Resolve release notes'));
    expect(
      workflow,
      contains(r'FILE="docs/release-notes-${GITHUB_REF_NAME}.md"'),
    );
    expect(workflow, contains(r'test -s "$FILE"'));
    expect(workflow, contains(r'body_path: ${{ steps.notes.outputs.file }}'));
    expect(workflow, isNot(contains('Build trilingual release notes')));
    expect(workflow, isNot(contains('build_release_notes.py')));
    expect(workflow, isNot(contains('--out release-notes-body.md')));
    expect(
      File('tools/build_release_notes.py').existsSync(),
      isFalse,
      reason: '三语合并脚本随发布说明口径回退一并移除',
    );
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
