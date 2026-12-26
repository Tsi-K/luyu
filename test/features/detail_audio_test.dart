import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/design/widgets/playing_bars.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 详情页「听一遍」链路：点击句子 → 取 media.json 登记的 mp3 → 交给播放器。
///
/// 这里用 FakeSpeechPlayer 顶替浏览器音频，断言的是「页面确实调用了播放器、
/// 且拿到的是正确资源路径」。真实出声由 WebSpeechPlayer + lvyu_audio.js 负责，
/// 属于浏览器手工验收（见 README 的验收清单）。

const String _testAccountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

/// 测试里预置一份学习档案，避免首启弹窗挡住底部导航。
void seedTestAccount() {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _testAccountJson,
    // 音频用例只测播放，跳过 onboarding 后不启动高亮导览遮挡侧栏。
    'lvyu.guide.coachmark.v1.seen': true,
  });
}

void main() {
  Widget appUnderTest(FakeSpeechPlayer player) {
    seedTestAccount();
    return LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
      recorder: FakeRecorder(),
      player: player,
    );
  }

  Future<void> pumpApp(WidgetTester tester, FakeSpeechPlayer player) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appUnderTest(player));
    await tester.pumpAndSettle();
  }

  /// 「课程」页用学习路线进入四个板块，不再把目录堆在首页。
  Future<void> openBoard(WidgetTester tester, String stepLabel) async {
    final Finder nav = find.byType(AppSideRail).evaluate().isNotEmpty
        ? find.byType(AppSideRail)
        : find.byType(AppBottomNav);
    final bool wide = nav.evaluate().single.widget is AppSideRail;
    await tester.tap(find.byKey(
        ValueKey<String>(wide ? 'sideRail.item.1' : 'bottomNav.item.1')));
    await tester.pumpAndSettle();
    final Finder step = find.text(stepLabel);
    await tester.scrollUntilVisible(
      step,
      300,
      scrollable: find
          .descendant(
            of: find.byType(CoursesPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(step);
    await tester.pumpAndSettle();
  }

  testWidgets('点讲解稿句子会播放 media.json 里登记的示范音', (WidgetTester tester) async {
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await pumpApp(tester, player);

    await tester.tap(find.text('暂时跳过'));
    await tester.pumpAndSettle();
    await openBoard(tester, '第二步 · 讲一段');
    final Finder script = find.text('国油双峰塔').first;
    await tester.ensureVisible(script);
    await tester.pumpAndSettle();
    await tester.tap(script);
    await tester.pumpAndSettle();

    expect(find.text('我们现在来到的是石油双塔'), findsOneWidget);

    await tester.tap(find.text('我们现在来到的是石油双塔'));
    await tester.pumpAndSettle();

    expect(
      player.playedAssets,
      contains('assets/audio/gd_klcc_p1.mp3'),
      reason: '句子音频应走 media.json 的登记，而不是回退到 TTS',
    );
    expect(player.spoken, isEmpty);
  });

  testWidgets('播放期间显示「播放中」动效，结束后收起', (WidgetTester tester) async {
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(milliseconds: 400));
    await pumpApp(tester, player);

    await tester.tap(find.text('暂时跳过'));
    await tester.pumpAndSettle();
    await openBoard(tester, '第二步 · 讲一段');
    final Finder script = find.text('国油双峰塔').first;
    await tester.ensureVisible(script);
    await tester.pumpAndSettle();
    await tester.tap(script);
    await tester.pumpAndSettle();

    await tester.tap(find.text('我们现在来到的是石油双塔'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(PlayingBars), findsWidgets);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byType(PlayingBars), findsNothing);
  });

  testWidgets('对话页点答句会播放对应答句音频', (WidgetTester tester) async {
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await pumpApp(tester, player);

    await tester.tap(find.text('暂时跳过'));
    await tester.pumpAndSettle();
    await openBoard(tester, '第三步 · 进场景');
    final Finder scene = find.text('问路').first;
    await tester.ensureVisible(scene);
    await tester.pumpAndSettle();
    await tester.tap(scene);
    await tester.pumpAndSettle();

    final Finder firstAnswer = find.textContaining('一直走').first;
    expect(firstAnswer, findsOneWidget);
    await tester.tap(firstAnswer);
    await tester.pumpAndSettle();

    expect(player.playedAssets, isNotEmpty);
    expect(player.playedAssets.first,
        startsWith('assets/audio/dlg_directions_01'));
  });

  testWidgets('表达详情只保留顶部一个播放入口', (WidgetTester tester) async {
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await pumpApp(tester, player);

    await tester.tap(find.text('暂时跳过'));
    await tester.pumpAndSettle();
    await openBoard(tester, '第一步 · 学表达');
    final Finder row = find.text('请跟我走。').first;
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.text('听一遍'), findsOneWidget);
    expect(find.text('示范音'), findsNothing);
  });

  testWidgets('讲解稿示范音可暂停与继续，按钮与悬停提示同步给出下一步动作', (
    WidgetTester tester,
  ) async {
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(milliseconds: 500));
    await pumpApp(tester, player);

    await tester.tap(find.text('暂时跳过'));
    await tester.pumpAndSettle();
    await openBoard(tester, '第二步 · 讲一段');
    final Finder script = find.text('国油双峰塔').first;
    await tester.ensureVisible(script);
    await tester.pumpAndSettle();
    await tester.tap(script);
    await tester.pumpAndSettle();

    final Finder sentence = find.text('我们现在来到的是石油双塔');
    await tester.tap(sentence);
    await tester.pump();
    expect(player.playing.value, isTrue);
    expect(find.byTooltip('暂停'), findsOneWidget);

    await tester.tap(sentence);
    await tester.pump();
    expect(player.playing.value, isFalse);
    expect(player.paused.value, isTrue);
    expect(find.byTooltip('继续播放'), findsOneWidget);

    // 暂停期间即使经过很久也不会播完或丢失位置。
    await tester.pump(const Duration(seconds: 2));
    expect(player.paused.value, isTrue);
    expect(find.byTooltip('继续播放'), findsOneWidget);

    await tester.tap(sentence);
    await tester.pump();
    expect(player.resumeCalls, 1);
    expect(player.playing.value, isTrue);
    expect(player.paused.value, isFalse);
    expect(find.byTooltip('暂停'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(player.playing.value, isFalse);
    expect(find.byTooltip('继续播放'), findsNothing);
    expect(find.byTooltip('暂停'), findsNothing);
  });
}
