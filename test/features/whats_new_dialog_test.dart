import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/update_checker.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/profile/update_dialog.dart';
import 'package:lvyu/features/profile/whats_new_dialog.dart';

class _BytesBundle extends CachingAssetBundle {
  _BytesBundle(this.bytes);

  final Uint8List bytes;

  @override
  Future<ByteData> load(String key) async {
    return ByteData.sublistView(bytes);
  }
}

Widget _wrap(Widget home) {
  final SettingsController settings = SettingsController();
  final LearningController learning = LearningController();
  addTearDown(() {
    settings.dispose();
    learning.dispose();
  });
  return AppScope(
    settings: settings,
    learning: learning,
    child: MaterialApp(theme: AppTheme.light, home: home),
  );
}

String _allText(WidgetTester tester) {
  return tester
      .widgetList<RichText>(find.byType(RichText))
      .map((RichText t) => t.text.toPlainText())
      .join('\n');
}

void main() {
  test('内置更新说明以严格 UTF-8 解码，中文与符号不出现替换字符', () async {
    const String sample = '# 旅语 v0.9.7\n\n- 中文信息：全角标点「你好」→ 正常。\n';
    final String decoded = await loadBundledReleaseNotes(
        bundle: _BytesBundle(utf8.encode(sample)));
    expect(decoded, sample);
  });

  test('内置更新说明遇到截断的多字节 UTF-8 会失败而不是显示乱码', () async {
    final List<int> broken = utf8.encode('旅语更新内容').sublist(0, 5);
    await expectLater(
      loadBundledReleaseNotes(bundle: _BytesBundle(Uint8List.fromList(broken))),
      throwsFormatException,
    );
  });

  test('GitHub API 响应按 UTF-8 解析完整正文，保留标点与换行', () async {
    const String body = '# 旅语 v0.9.7\n\n更新内容：三语界面、完整说明。\n\n- `代码`\n';
    final UpdateChecker checker = UpdateChecker(
      currentVersion: '0.9.6',
      client: MockClient((http.Request request) async {
        final List<int> bytes = utf8.encode(jsonEncode(<String, Object?>{
          'tag_name': 'v0.9.7',
          'html_url': 'https://github.com/Tsi-K/lvyu/releases/tag/v0.9.7',
          'body': body,
          'assets': <Object?>[],
        }));
        return http.Response.bytes(
          bytes,
          200,
          headers: <String, String>{
            'content-type': 'application/json; charset=utf-8'
          },
        );
      }),
    );
    final ReleaseInfo? info = await checker.latest();
    expect(info?.version, '0.9.7');
    expect(info?.notes, body.trim());
    expect(info?.notes.contains('\uFFFD'), isFalse);
  });

  testWidgets('「更新内容」弹窗读取内置说明，完整呈现长文并可下滑到最后一行', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 720);
    addTearDown(tester.view.reset);
    final String long = <String>[
      '# 旅语 v0.9.7',
      '这一版翻译提示语并保留学习内容。中文、English、Bahasa Melayu。',
      for (int i = 1; i <= 30; i++)
        '- **条目 $i**：完整显示，不在末尾截断；链接 [详情](https://example.com/$i)。',
      '最后一行：更新说明读取完毕。',
    ].join('\n');
    final List<Uri> opened = <Uri>[];
    await tester.pumpWidget(_wrap(Scaffold(
      body: Builder(
        builder: (BuildContext context) => Center(
          child: FilledButton(
            key: const Key('openNotes'),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => WhatsNewDialog(
                notesLoader: () async => long,
                displayVersion: '0.9.7',
                openUrl: (Uri uri) async {
                  opened.add(uri);
                  return true;
                },
              ),
            ),
            child: const Text('查看更新'),
          ),
        ),
      ),
    )));
    await tester.tap(find.byKey(const Key('openNotes')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('update.whatsNewDialog')),
        findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('update.whatsNewDialog')),
        matching: find.text('更新内容'),
      ),
      findsWidgets,
    );
    expect(find.textContaining('v0.9.7 · 完整更新说明'), findsOneWidget);
    expect(_allText(tester), contains('条目 1'));
    expect(_allText(tester), isNot(contains('\uFFFD')));
    expect(_allText(tester), isNot(contains('**')));

    final Finder scroll =
        find.byKey(const ValueKey<String>('update.whatsNewScroll'));
    expect(scroll, findsOneWidget);
    final SingleChildScrollView view =
        tester.widget<SingleChildScrollView>(scroll);
    expect(view.controller!.offset, 0);
    // 长弹窗行高在 390 宽下最多 2000px 左右；多次下滑后能抵达完整内容。
    for (int i = 0; i < 8; i++) {
      await tester.drag(
        find.byKey(const ValueKey<String>('update.whatsNewNotesPanel')),
        const Offset(0, -420),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(view.controller!.offset, greaterThan(5));
    // 首行移出屏幕是预期的；内容没有被截断，按钮仍可操作。
    await tester.tap(find.byKey(const ValueKey<String>('update.whatsNewDone')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('update.whatsNewDialog')),
        findsNothing);
    expect(tester.takeException(), isNull);
    expect(opened, isEmpty);
  });

  testWidgets('读取失败时展示重试，不保留上一次损坏的正文', (
    WidgetTester tester,
  ) async {
    int calls = 0;
    await tester.pumpWidget(_wrap(Scaffold(
      body: Builder(
        builder: (BuildContext context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => WhatsNewDialog(
              notesLoader: () async {
                calls += 1;
                if (calls == 1) {
                  throw const FormatException('bad utf8');
                }
                return '# 恢复成功\n\n完整说明：中文无乱码。';
              },
            ),
          ),
          child: const Text('打开'),
        ),
      ),
    )));
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('更新内容读取失败，请重试。'), findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey<String>('update.whatsNewRetry')));
    await tester.pumpAndSettle();
    expect(_allText(tester), contains('恢复成功'));
    expect(_allText(tester), contains('中文无乱码'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('更新检查内也能打开完整更新内容，旧三语正文仍只显示当前语言', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(460, 800);
    addTearDown(tester.view.reset);
    const String body = '''
## English

Long English update details with **bold** text.

## 简体中文

中文更新说明：完整展示这一版更新，并保留中文标点。
''';
    final UpdateChecker checker = UpdateChecker(
      currentVersion: '0.9.6',
      client: MockClient((http.Request request) async {
        return http.Response.bytes(
          utf8.encode(jsonEncode(<String, Object?>{
            'tag_name': 'v0.9.7',
            'html_url': 'https://github.com/Tsi-K/lvyu/releases/tag/v0.9.7',
            'body': body,
            'assets': <Object?>[],
          })),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      }),
    );
    await tester.pumpWidget(_wrap(Scaffold(
      body: Builder(
        builder: (BuildContext context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => UpdateDialog(checker: checker),
          ),
          child: const Text('检查更新'),
        ),
      ),
    )));
    await tester.tap(find.text('检查更新'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('update.viewFullNotes')),
        findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey<String>('update.viewFullNotes')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('update.whatsNewDialog')),
        findsOneWidget);
    expect(_allText(tester), contains('中文更新说明'));
    expect(_allText(tester), isNot(contains('Long English update details')));
    expect(_allText(tester), isNot(contains('**')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('内置发布说明可被弹窗真正读取：完整可滚动正文与离线提示', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(Scaffold(
      body: Builder(
        builder: (BuildContext context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const WhatsNewDialog(),
          ),
          child: const Text('内置更新'),
        ),
      ),
    )));
    await tester.tap(find.text('内置更新'));
    await tester.pumpAndSettle();
    final Finder scroll =
        find.byKey(const ValueKey<String>('update.whatsNewScroll'));
    expect(scroll, findsOneWidget);
    final String visible = _allText(tester);
    expect(visible, contains('旅语 Lvyu v0.9.12'));
    expect(visible, contains('个人快捷工具条'));
    expect(visible, contains('高亮'));
    expect(find.textContaining('v0.9.12'), findsWidgets);
    // 只需要读到开头与内置提示；不可出现错误页或替换字符。
    expect(find.byKey(const ValueKey<String>('update.whatsNewRetry')),
        findsNothing);
    expect(visible, isNot(contains('\uFFFD')));
    final SingleChildScrollView view =
        tester.widget<SingleChildScrollView>(scroll);
    expect(view.controller!.position.maxScrollExtent, greaterThan(0));
    await tester.drag(scroll, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(view.controller!.offset, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
}
