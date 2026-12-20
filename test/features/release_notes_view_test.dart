import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/core/update_checker.dart';
import 'package:luyu/design/app_theme.dart';
import 'package:luyu/features/profile/release_notes_view.dart';
import 'package:luyu/features/profile/update_dialog.dart';

const String _trilingual = '''
# Luyu (旅语) v9.9.9

**Language / 语言 / Bahasa:** [English](#english) · [简体中文](#zh) · [Bahasa Melayu](#ms)

<a id="english"></a>

## English

Released: 2026-12-20 · Version `9.9.9+1`

## 1. English fix

- **Voice detection** now reads raw PCM energy; see [Docs](https://example.com/docs).
- Reopen the page to test scrolling.

<a id="zh"></a>

## 简体中文

发布日：2026-12-20 · 版本 `9.9.9+1`

## 1. 中文修复

- **语音检测**改为读取原始 PCM 能量；详见 [文档](https://example.com/docs)。

<a id="ms"></a>

## Bahasa Melayu

Diterbitkan: 2026-12-20 · Versi `9.9.9+1`

## 1. Pembaikan Melayu

- **Pengesanan suara** kini membaca tenaga PCM mentah; lihat [Dokumen](https://example.com/docs).
''';

String _richText(WidgetTester tester) => tester
    .widgetList<RichText>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('update.notesPanel')),
        matching: find.byType(RichText),
      ),
    )
    .map((RichText r) => r.text.toPlainText())
    .join('\n');

Future<void> _openDialog(
  WidgetTester tester, {
  required String body,
  AppLanguage language = AppLanguage.en,
  Size size = const Size(460, 760),
  List<Uri>? opened,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final SettingsController settings = SettingsController(language: language);
  final LearningController learning = LearningController();
  addTearDown(() {
    settings.dispose();
    learning.dispose();
  });
  final UpdateChecker checker = UpdateChecker(
    client: MockClient((http.Request request) async {
      return http.Response(
        jsonEncode(<String, Object?>{
          'tag_name': 'v9.9.9',
          'html_url': 'https://github.com/Tsi-K/luyu/releases/tag/v9.9.9',
          'body': body,
          'assets': <Object?>[],
        }),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    }),
    currentVersion: '0.9.6',
  );
  await tester.pumpWidget(
    AppScope(
      settings: settings,
      learning: learning,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => Center(
              child: FilledButton(
                key: const Key('openUpdate'),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (BuildContext ctx) => UpdateDialog(
                    checker: checker,
                    openUrl: (Uri uri) async {
                      opened?.add(uri);
                      return true;
                    },
                  ),
                ),
                child: const Text('检查更新'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('openUpdate')));
  await tester.pumpAndSettle();
}

List<String> _longEnglishBody() => <String>[
      'English',
      '## 1. Scrolling release notes',
      ...<String>[
        for (int i = 1; i <= 36; i++)
          '- **Item $i**: a long release-note line that must remain scrollable '
              'inside the update dialog on every screen size.',
      ],
      '## 2. Next section',
      '- The end marker is reachable by scrolling.',
    ];

void main() {
  test('发布说明解析：按三语锚点拆分，去掉锚点且保留段内 Markdown', () {
    final Map<AppLanguage, String> sections = releaseNoteSections(_trilingual);
    expect(
        sections.keys,
        containsAll(
            <AppLanguage>[AppLanguage.en, AppLanguage.zh, AppLanguage.ms]));
    expect(sections[AppLanguage.en], contains('## 1. English fix'));
    expect(sections[AppLanguage.en], isNot(contains('中文修复')));
    expect(sections[AppLanguage.en], isNot(contains('Pembaikan Melayu')));
    expect(sections[AppLanguage.en], isNot(contains('<a id=')));
    expect(sections[AppLanguage.en], isNot(contains('## English')));
    expect(sections[AppLanguage.zh], contains('## 1. 中文修复'));
    expect(sections[AppLanguage.zh], isNot(contains('English fix')));
    expect(sections[AppLanguage.ms], contains('## 1. Pembaikan Melayu'));
    expect(sections[AppLanguage.ms], isNot(contains('中文修复')));
    expect(releaseNoteSections('应用内更新、语音与字体修复'), isEmpty);
  });

  testWidgets('更新弹窗按界面语言渲染排版后的发布说明，并可切换三语标签', (
    WidgetTester tester,
  ) async {
    final List<Uri> opened = <Uri>[];
    await _openDialog(tester, body: _trilingual, opened: opened);
    expect(find.byKey(const ValueKey<String>('update.notesPanel')),
        findsOneWidget);
    expect(find.text('1. English fix'), findsOneWidget);
    String plain = _richText(tester);
    expect(plain, contains('Voice detection now reads raw PCM energy'));
    expect(plain, contains('Docs'));
    expect(plain, isNot(contains('**')));
    expect(plain, isNot(contains('<a id')));
    expect(plain, isNot(contains('[English](')));
    expect(plain, isNot(contains('中文修复')));
    expect(plain, isNot(contains('Pembaikan Melayu')));

    // Markdown 链接渲染成可点文字，点击后仍走外部打开回调。
    await tester.tap(find.text('Docs'));
    await tester.pumpAndSettle();
    expect(opened, <Uri>[Uri.parse('https://example.com/docs')]);

    await tester
        .tap(find.byKey(const ValueKey<String>('update.notes.lang.zh')));
    await tester.pumpAndSettle();
    expect(find.text('1. 中文修复'), findsOneWidget);
    plain = _richText(tester);
    expect(plain, contains('语音检测改为读取原始 PCM 能量'));
    expect(plain, contains('文档'));
    expect(plain, isNot(contains('English fix')));
    expect(plain, isNot(contains('**')));

    await tester
        .tap(find.byKey(const ValueKey<String>('update.notes.lang.ms')));
    await tester.pumpAndSettle();
    expect(find.text('1. Pembaikan Melayu'), findsOneWidget);
    plain = _richText(tester);
    expect(plain, contains('Pengesanan suara kini membaca tenaga PCM mentah'));
    expect(plain, isNot(contains('中文修复')));
    // 只切换发布说明的预览语言，不改变应用界面语言或更新状态。
    expect(find.text('Latest version v9.9.9'), findsOneWidget);
    expect(find.text('You are up to date'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('马来文界面默认显示马来文段；单语旧发布说明没有语言标签也能展示', (
    WidgetTester tester,
  ) async {
    await _openDialog(
      tester,
      body: _trilingual,
      language: AppLanguage.ms,
    );
    expect(find.text('1. Pembaikan Melayu'), findsOneWidget);
    expect(find.text('1. English fix'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _openDialog(
      tester,
      body: '应用内更新、语音与字体修复',
      language: AppLanguage.zh,
    );
    expect(find.byKey(const ValueKey<String>('update.notesPanel')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('update.notes.lang.zh')),
        findsNothing);
    expect(_richText(tester), contains('应用内更新、语音与字体修复'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('长发布说明在更新弹窗内部可滚动，不截断也不溢出', (
    WidgetTester tester,
  ) async {
    final String body = _longEnglishBody().join('\n');
    await _openDialog(
      tester,
      body: body,
      size: const Size(420, 640),
    );
    final Finder scrollView =
        find.byKey(const ValueKey<String>('update.notesScroll'));
    expect(scrollView, findsOneWidget);
    expect(tester.takeException(), isNull);
    final SingleChildScrollView view =
        tester.widget<SingleChildScrollView>(scrollView);
    expect(view.controller, isNotNull);
    expect(view.controller!.offset, 0);

    await tester.drag(scrollView, const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(view.controller!.offset, greaterThan(80),
        reason: '长发布说明应在弹窗自身面板内下滑，而不是被截断');
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey<String>('update.primaryAction')),
        findsOneWidget);
  });
}
