import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:lvyu/features/courses/scenario_browser_page.dart';
import 'package:lvyu/features/role_phrases/role_phrases_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v0.6.1：等级说明可查、岗位可改，岗位短句有独立入口与内容。
void main() {
  const String accountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
      '"roleId":"guide","createdAt":"2026-01-01T00:00:00.000"}';

  Widget appUnderTest() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': accountJson,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    return LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
      recorder: FakeRecorder(),
      player: FakeSpeechPlayer(),
    );
  }

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();
  }

  testWidgets('情景对话页分级筛选旁能打开分级标准和三档说明', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('第三步 · 进场景'));
    await tester.pumpAndSettle();
    expect(find.byType(ScenarioBrowserPage), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('scenario.levelGuide')),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ScenarioBrowserPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text('等级说明'), findsOneWidget);
    await tester.tap(find.text('等级说明'));
    await tester.pumpAndSettle();

    expect(find.text('分级标准'), findsOneWidget);
    expect(find.text('A1'), findsWidgets);
    expect(find.text('入门'), findsOneWidget);
    expect(find.text('A2'), findsWidgets);
    expect(find.text('基础'), findsOneWidget);
    expect(find.text('B1'), findsWidgets);
    expect(find.text('进阶'), findsOneWidget);
    expect(find.text('Pre-A1'), findsNothing);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    expect(find.text('分级标准'), findsNothing);
  });

  testWidgets('个人页可改岗位，保存后档案与课程推荐同步更新', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.4')));
    await tester.pumpAndSettle();

    expect(find.textContaining('导游 / 领队'), findsWidgets);
    expect(find.textContaining('A1 · 入门'), findsWidgets);

    await tester.tap(find.text('学习档案'));
    await tester.pumpAndSettle();
    expect(find.text('岗位'), findsOneWidget);
    // v0.9.14：岗位改为下拉选择，先展开再选「免税零售」。
    final Finder roleSelect =
        find.byKey(const ValueKey<String>('account.roleSelect'));
    expect(roleSelect, findsOneWidget);
    await tester.ensureVisible(roleSelect);
    await tester.tap(roleSelect);
    await tester.pumpAndSettle();
    expect(find.text('免税零售'), findsWidgets);
    await tester.tap(find.text('免税零售').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('保存'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.textContaining('免税零售'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('home.module.courses')),
        findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.1')));
    await tester.pumpAndSettle();
    expect(find.byType(CoursesPage), findsOneWidget);
    expect(find.text('推荐情景课'), findsOneWidget);
  });

  testWidgets('岗位短句页按等级分组，点句子进入详情并可听示范', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey<String>('sideRail.item.4')));
    await tester.pumpAndSettle();
    expect(find.text('岗位短句'), findsOneWidget);
    await tester.tap(find.text('岗位短句'));
    await tester.pumpAndSettle();

    expect(find.text('导游 / 领队'), findsOneWidget);
    expect(find.text('A1 · 入门'), findsOneWidget);
    expect(find.text('请跟我走。'), findsWidgets);
    expect(find.text('A2 · 基础'), findsOneWidget);
    final Finder roleScroll = find
        .descendant(
          of: find.byType(RolePhrasesPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('B1 · 进阶'),
      240,
      scrollable: roleScroll,
    );
    expect(find.text('B1 · 进阶'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('请跟我走。').first,
      -240,
      scrollable: roleScroll,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('请跟我走。').first);
    await tester.pumpAndSettle();
    expect(find.text('听一遍'), findsWidgets);
  });
}
