import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/scoring/oral_scorer.dart';
import 'package:lvyu/audio/scoring/speech_energy.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/router.dart';
import 'package:lvyu/features/academy/academy_catalog.dart';
import 'package:lvyu/features/academy/academy_controller.dart';
import 'package:lvyu/features/academy/academy_home_page.dart';
import 'package:lvyu/features/academy/academy_models.dart';
import 'package:lvyu/features/academy/culture_bridge_page.dart';
import 'package:lvyu/features/academy/culture_catalog.dart';
import 'package:lvyu/features/academy/foundation_catalog.dart';
import 'package:lvyu/features/academy/foundation_pages.dart';
import 'package:lvyu/features/academy/journey_node_page.dart';
import 'package:lvyu/features/academy/legacy_handover_page.dart';
import 'package:lvyu/features/academy/review_page.dart';
import 'package:lvyu/features/academy/roleplay_catalog.dart';
import 'package:lvyu/features/academy/roleplay_pages.dart';
import 'package:lvyu/features/academy/stage_player_page.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"槟城","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Widget _app({FakeSpeechPlayer? player}) => LvyuApp(
      askProfile: false,
      player: player,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    );

Future<void> _pumpApp(WidgetTester tester,
    {Size size = const Size(414, 896), FakeSpeechPlayer? player}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(player: player));
  await tester.pumpAndSettle();
}

BuildContext _homeContext(WidgetTester tester) =>
    tester.element(find.byType(HomePage, skipOffstage: false));

AcademyController _academy(WidgetTester tester) => _homeContext(tester).academy;

Finder _scrollOf(Type page) => find
    .descendant(of: find.byType(page), matching: find.byType(Scrollable))
    .first;

Future<void> _reveal(WidgetTester tester, Finder target, Type page,
    {bool up = false}) async {
  await tester.scrollUntilVisible(
    target,
    up ? -260 : 260,
    scrollable: _scrollOf(page),
    maxScrolls: 100,
  );
  await tester.pumpAndSettle();
}

Future<void> _tapRevealed(WidgetTester tester, Finder target, Type page,
    {bool up = false}) async {
  await _reveal(tester, target, page, up: up);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('手机端：通关图总览 → 继续闯关 → 听辨答错回炉 → 答对拿星并写入存档', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    Routes.openAcademy(home);
    await tester.pumpAndSettle();

    expect(find.byType(AcademyHomePage), findsOneWidget);
    expect(find.text('南洋通关'), findsWidgets);
    expect(find.byKey(const ValueKey<String>('academy.hero')), findsOneWidget);
    expect(find.text('阿游的每日任务'), findsOneWidget);

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('academy.continue')),
      AcademyHomePage,
    );
    expect(find.byType(StagePlayerPage), findsOneWidget);
    expect(find.text('听音选人'), findsWidgets);

    // 故意选错：第二项是点单场景的干扰项。
    final Finder wrong = find.byKey(const ValueKey<String>('stage.option.1'));
    await _tapRevealed(tester, wrong, StagePlayerPage);
    expect(
        find.byKey(const ValueKey<String>('feedback.wrong')), findsOneWidget);
    final AcademyController c = _academy(tester);
    expect(c.allReviewItems, hasLength(1));
    expect(c.allReviewItems.first.category, ReviewCategory.vocabulary);
    expect(c.starsFor('job.pickup.listening'), 0);

    final Finder right = find.byKey(const ValueKey<String>('stage.option.0'));
    await _tapRevealed(tester, right, StagePlayerPage);
    expect(
        find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(c.starsFor('job.pickup.listening'), 2);
    expect(c.dailyDone('vocab'), isFalse);
    // 重复点其他选项不会扣星或重复记错题。
    await tester.tap(right, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(c.allReviewItems, hasLength(1));
    expect(c.starsFor('job.pickup.listening'), 2);

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('stage.done')),
      StagePlayerPage,
    );
    expect(find.byType(StagePlayerPage), findsNothing);
    expect(find.byType(AcademyHomePage), findsOneWidget);
    // 下一阶段自动变成词汇桥。
    expect(c.nextStage?.id, 'job.pickup.vocab');
    expect(tester.takeException(), isNull);
  });

  testWidgets('词汇桥：两张卡片配成四对，一次全对拿三星并完成今日词汇打卡', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    final JourneyNode node = nodeById('job.pickup')!;
    Routes.openJourneyNode(home, node);
    await tester.pumpAndSettle();
    expect(find.byType(JourneyNodePage), findsOneWidget);
    expect(find.text('8 步闯关'), findsOneWidget);
    // 节点页有 6 个阶段：先确认 Boss 关存在，再滚回词汇桥打开。
    await _reveal(
      tester,
      find.byKey(const ValueKey<String>('journey.stage.job.pickup.boss')),
      JourneyNodePage,
    );
    expect(find.byKey(const ValueKey<String>('journey.stage.job.pickup.boss')),
        findsOneWidget);
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('journey.stage.job.pickup.vocab')),
      JourneyNodePage,
      up: true,
    );
    expect(find.byType(StagePlayerPage), findsOneWidget);
    expect(find.text('词汇桥 · 词汇桥'), findsNothing);

    for (int i = 0; i < 4; i++) {
      final Finder left = find.byKey(ValueKey<String>('vocab.left.$i'));
      await _reveal(tester, left, StagePlayerPage);
      await tester.tap(left);
      await tester.pumpAndSettle();
      final Finder right = find.byKey(ValueKey<String>('vocab.right.$i'));
      await _reveal(tester, right, StagePlayerPage);
      await tester.tap(right);
      await tester.pumpAndSettle();
    }
    final AcademyController c = _academy(tester);
    expect(c.starsFor('job.pickup.vocab'), 3);
    expect(c.dailyDone('vocab'), isTrue);
    expect(c.allReviewItems, isEmpty);
    expect(
        find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('stage.done')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('每日任务卡：2/3 时只提示剩余任务，三项全齐才显示任务完成', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    final JourneyNode pickup = kJobNodes.first;
    JourneyStage stageOf(JourneyStageKind kind) =>
        pickup.stages.firstWhere((JourneyStage s) => s.kind == kind);
    void record(JourneyStageKind kind, {int stars = 3}) {
      final JourneyStage stage = stageOf(kind);
      c.recordStage(
        stageId: stage.id,
        nodeId: pickup.id,
        kind: kind,
        stars: stars,
        at: c.now,
      );
    }

    Routes.openAcademy(home);
    await tester.pumpAndSettle();
    final Finder status = find.byKey(
      const ValueKey<String>('academy.daily.status'),
    );
    await _reveal(tester, status, AcademyHomePage);
    String statusText() => tester
        .widgetList<Text>(
          find.descendant(of: status, matching: find.byType(Text)),
        )
        .map((Text t) => t.data ?? '')
        .join(' ');

    expect(c.dailyDoneCount, 0);
    expect(c.dailyChallengeDone, isFalse);
    expect(statusText(), contains('今日任务还差 3 项'));
    expect(statusText(), contains('词汇、情景对话、语音打卡'));
    expect(find.textContaining('全部完成'), findsNothing);

    // 听辨关拿星只算独立的“今日已闯关”，不能替代三项任务。
    record(JourneyStageKind.listening, stars: 2);
    await tester.pumpAndSettle();
    expect(c.dailyChallengeDone, isTrue);
    expect(c.dailyDoneCount, 0);
    expect(statusText(), contains('今日任务还差 3 项'));
    expect(find.textContaining('全部完成'), findsNothing);

    record(JourneyStageKind.vocab);
    await tester.pumpAndSettle();
    expect(c.dailyDoneCount, 1);
    expect(statusText(), contains('今日任务还差 2 项'));
    expect(statusText(), contains('情景对话、语音打卡'));
    expect(find.textContaining('全部完成'), findsNothing);

    // 截图复现态：2/3，且当天已拿星（dailyChallengeDone=true）。
    record(JourneyStageKind.speaking);
    await tester.pumpAndSettle();
    expect(c.dailyDoneCount, 2);
    expect(c.allDailyDone, isFalse);
    expect(c.dailyChallengeDone, isTrue);
    expect(statusText(), contains('今日任务还差 1 项：情景对话。'));
    expect(statusText(), isNot(contains('全部完成')));
    expect(statusText(), isNot(contains('今日挑战已完成')));
    expect(statusText(), isNot(contains('明天再来领新任务')));
    expect(statusText(), isNot(contains('每日挑战')));

    record(JourneyStageKind.dialogue);
    await tester.pumpAndSettle();
    expect(c.dailyDoneCount, 3);
    expect(c.allDailyDone, isTrue);
    expect(statusText(), contains('今日三项任务全部完成'));
    expect(statusText(), isNot(contains('还差')));
    expect(statusText(), isNot(contains('每日挑战')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('每日任务卡与提醒跟随界面语言：English / Bahasa Melayu 不混用中文', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    final JourneyNode pickup = kJobNodes.first;
    for (final JourneyStageKind kind in <JourneyStageKind>[
      JourneyStageKind.listening,
      JourneyStageKind.vocab,
      JourneyStageKind.speaking,
    ]) {
      final JourneyStage stage =
          pickup.stages.firstWhere((JourneyStage s) => s.kind == kind);
      c.recordStage(
        stageId: stage.id,
        nodeId: pickup.id,
        kind: kind,
        stars: kind == JourneyStageKind.listening ? 2 : 3,
        at: c.now,
      );
    }
    expect(c.dailyDoneCount, 2);
    expect(c.dailyChallengeDone, isTrue);

    home.settings.setLanguage(AppLanguage.en);
    Routes.openAcademy(home);
    await tester.pumpAndSettle();
    expect(find.textContaining('2/3 check-ins done today. Next stop:'),
        findsOneWidget);
    final Finder status = find.byKey(
      const ValueKey<String>('academy.daily.status'),
    );
    await _reveal(tester, status, AcademyHomePage);
    String statusText() => tester
        .widgetList<Text>(
          find.descendant(of: status, matching: find.byType(Text)),
        )
        .map((Text t) => t.data ?? '')
        .join(' ');
    expect(find.text('Daily tasks with Ayou'), findsOneWidget);
    expect(
      find.text(
        'One dialogue: role-play a turn, a boss stage or a visitor mission',
      ),
      findsOneWidget,
    );
    expect(statusText(), 'You have 1 daily task left: Dialogue.');

    home.settings.setLanguage(AppLanguage.ms);
    await tester.pumpAndSettle();
    expect(find.text('Tugasan harian Ayou'), findsOneWidget);
    expect(statusText(), 'Tinggal 1 tugasan harian: Dialog.');
    final Finder malayAdvice = find
        .textContaining('2/3 daftar selesai hari ini. Perhentian seterusnya:');
    await _reveal(tester, malayAdvice, AcademyHomePage, up: true);
    expect(malayAdvice, findsOneWidget);
    await _reveal(tester, status, AcademyHomePage);

    final JourneyStage dialogue = pickup.stages
        .firstWhere((JourneyStage s) => s.kind == JourneyStageKind.dialogue);
    c.recordStage(
      stageId: dialogue.id,
      nodeId: pickup.id,
      kind: JourneyStageKind.dialogue,
      stars: 3,
      at: c.now,
    );
    await tester.pumpAndSettle();
    expect(c.allDailyDone, isTrue);
    expect(
      statusText(),
      'Ketiga-tiga tugasan hari ini selesai — tahniah! Kembali esok untuk meneruskan.',
    );

    home.settings.setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    expect(
      statusText(),
      'All three daily tasks are complete — well done! Come back tomorrow to keep going.',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('角色扮演：三轮选对回应 → 五维得分 → 通关话术卡可复制 → 下一关推荐', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        copied = '${(call.arguments as Map<dynamic, dynamic>)['text']}';
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    final BuildContext home = _homeContext(tester);
    final RolePlayMission mission = kRolePlayMissions.first;
    Routes.openRolePlay(home);
    await tester.pumpAndSettle();
    expect(find.byType(RolePlayPage), findsOneWidget);
    expect(find.text('游客来了'), findsWidgets);
    await _tapRevealed(
      tester,
      find.byKey(ValueKey<String>('roleplay.mission.${mission.id}')),
      RolePlayPage,
    );
    expect(find.byType(RolePlayMissionPage), findsOneWidget);

    for (int round = 0; round < mission.rounds.length; round++) {
      final Finder best =
          find.byKey(ValueKey<String>('roleplay.reply.$round.0'));
      await _tapRevealed(tester, best, RolePlayMissionPage);
      expect(
          find.byKey(const ValueKey<String>('roleplay.next')), findsOneWidget);
      await _tapRevealed(
        tester,
        find.byKey(const ValueKey<String>('roleplay.next')),
        RolePlayMissionPage,
      );
    }
    expect(
        find.byKey(const ValueKey<String>('roleplay.result')), findsOneWidget);
    final AcademyController c = _academy(tester);
    expect(c.rolePlayBest(mission.id), mission.maxScore);
    expect(c.rolePlayClearedCount, 1);
    expect(c.dailyDone('dialogue'), isTrue);
    expect(c.allReviewItems, isEmpty);
    expect(find.text('可复制话术卡'), findsOneWidget);
    expect(find.text(mission.phraseCard.first), findsOneWidget);

    final Finder copy = find.byKey(const ValueKey<String>('roleplay.copy'));
    await _reveal(tester, copy, RolePlayMissionPage);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(copied, isNotNull);
    expect(copied, contains('游客来了话术卡'));
    expect(copied, contains(mission.phraseCard.first));
    expect(find.textContaining('话术卡已复制'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('roleplay.nextMission')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('文化桥答错进文化错题 → 改对通关 → 错题回炉答对后推进到 3 天间隔', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    Routes.openCultureBridge(home);
    await tester.pumpAndSettle();
    expect(find.byType(CultureBridgePage), findsOneWidget);
    final CultureCase first = kCultureCases.first;

    final Finder wrong =
        find.byKey(ValueKey<String>('culture.option.${first.id}.1'));
    await _tapRevealed(tester, wrong, CultureBridgePage);
    final AcademyController c = _academy(tester);
    expect(c.cultureSolved(first.id), isFalse);
    expect(c.allReviewItems, hasLength(1));
    final String reviewId = c.allReviewItems.first.id;
    expect(c.allReviewItems.first.category, ReviewCategory.culture);
    expect(find.text('再想一想'), findsOneWidget);

    final Finder right =
        find.byKey(ValueKey<String>('culture.option.${first.id}.0'));
    await _tapRevealed(tester, right, CultureBridgePage);
    expect(c.cultureSolved(first.id), isTrue);
    expect(c.cultureCorrect, 1);
    expect(c.allReviewItems, hasLength(1), reason: '改对后错题仍要按间隔回炉');
    expect(find.textContaining('记住：'), findsOneWidget);

    // 回炉站：今天没有到期题，可提前回炉全部错题。
    Routes.openReview(home);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewPage), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('review.empty')), findsOneWidget);
    await _tapRevealed(tester, find.text('提前回炉全部错题'), ReviewPage);
    expect(
        find.byKey(ValueKey<String>('review.card.$reviewId')), findsOneWidget);
    final Finder answer = find.byKey(const ValueKey<String>('review.option.0'));
    await _tapRevealed(tester, answer, ReviewPage);
    final ReviewItem updated = c.reviewById(reviewId)!;
    expect(updated.step, 1);
    expect(
        updated.dueAt
            .difference(DateTime(c.now.year, c.now.month, c.now.day))
            .inDays,
        3);
    expect(
        find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(find.textContaining('下次复习在'), findsOneWidget);
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('review.next')),
      ReviewPage,
    );
    expect(find.byKey(const ValueKey<String>('review.sessionDone')),
        findsOneWidget);
    expect(c.reviewSessions, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('零基础启蒙营：拼音课走完听讲、两道单选题，记星并完成词汇打卡', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    Routes.openFoundation(home);
    await tester.pumpAndSettle();
    expect(find.byType(FoundationPage), findsOneWidget);
    expect(find.textContaining('6 节小课'), findsOneWidget);

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('foundation.lesson.foundation.pinyin')),
      FoundationPage,
    );
    final Finder next = find.byKey(const ValueKey<String>('foundation.next'));
    await _reveal(tester, next, FoundationLessonPage);
    await tester.tap(next);
    await tester.pumpAndSettle();

    // 第二题：先选错一次，得到解释后再选对。
    final Finder wrong =
        find.byKey(const ValueKey<String>('foundation.option.1'));
    await _reveal(tester, wrong, FoundationLessonPage);
    await tester.tap(wrong);
    await tester.pumpAndSettle();
    expect(find.text('再听一听、想一想'), findsOneWidget);
    final Finder right =
        find.byKey(const ValueKey<String>('foundation.option.0'));
    await _reveal(tester, right, FoundationLessonPage);
    await tester.tap(right);
    await tester.pumpAndSettle();
    expect(find.text('答对了！'), findsOneWidget);
    await _reveal(tester, next, FoundationLessonPage);
    await tester.tap(next);
    await tester.pumpAndSettle();

    final Finder right2 =
        find.byKey(const ValueKey<String>('foundation.option.0'));
    await _reveal(tester, right2, FoundationLessonPage);
    await tester.tap(right2);
    await tester.pumpAndSettle();
    await _reveal(tester, next, FoundationLessonPage);
    await tester.tap(next);
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('foundation.done')), findsOneWidget);
    final AcademyController c = _academy(tester);
    expect(c.foundationStars('foundation.pinyin'), 2);
    expect(c.foundationCleared, 1);
    expect(c.dailyDone('vocab'), isTrue);
    await _reveal(
      tester,
      find.byKey(const ValueKey<String>('foundation.back')),
      FoundationLessonPage,
    );
    await tester.tap(find.byKey(const ValueKey<String>('foundation.back')));
    await tester.pumpAndSettle();
    expect(find.byType(FoundationPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('语音挑战：录音后用端侧离线识别回填文字与关键词覆盖，自评三星并完成语音打卡', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _account,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(414, 896);
    addTearDown(tester.view.reset);
    final FakeRecorder recorder =
        FakeRecorder(clipDuration: const Duration(seconds: 6));
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      reply: '欢迎来到马来西亚，我是您的导游，请问您是王先生吗',
    );
    await tester.pumpWidget(LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
      recorder: recorder,
      recognizer: recognizer,
      player: FakeSpeechPlayer(),
    ));
    await tester.pumpAndSettle();
    final BuildContext home = _homeContext(tester);
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages
        .firstWhere((JourneyStage s) => s.kind == JourneyStageKind.speaking);
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();
    expect(find.byType(StagePlayerPage), findsOneWidget);
    expect(find.text('语音挑战 · 语音挑战'), findsNothing);

    final Finder start = find.text('开始说');
    await _reveal(tester, start, StagePlayerPage);
    await tester.tap(start);
    await tester.pump();
    await tester.pump();
    expect(find.text('说完了'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.tap(find.text('说完了'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    // 离线转写文字出现在页面，并换算成要点关键词覆盖（仅参考，不计分）。
    expect(find.textContaining('欢迎来到马来西亚，我是您的导游'), findsWidgets);
    final AcademyController c = _academy(tester);
    expect(c.starsFor(stage.id), 0);

    final Finder full = find.byKey(const ValueKey<String>('speaking.full'));
    await _reveal(tester, full, StagePlayerPage);
    expect(find.textContaining('已听到要点'), findsOneWidget);
    expect(find.textContaining('4/4'), findsOneWidget);
    await tester.tap(full);
    await tester.pumpAndSettle();
    expect(c.starsFor(stage.id), 3);
    expect(c.dailyDone('speaking'), isTrue);
    expect(c.allReviewItems, isEmpty);
    expect(
        find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('语音挑战与听辨门优先播放神经语音 mp3，不再调用系统 TTS', (
    WidgetTester tester,
  ) async {
    expect(
      File('assets/audio/academy_job_checkin_speaking.mp3').existsSync(),
      isTrue,
      reason: '语音挑战示范句的神经语音 mp3 必须随包提供',
    );
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await _pumpApp(tester, player: player);
    final BuildContext home = _homeContext(tester);
    final JourneyNode checkin = nodeById('job.checkin')!;
    final JourneyStage speaking = checkin.stages.firstWhere(
      (JourneyStage s) => s.kind == JourneyStageKind.speaking,
    );
    Routes.openStage(home, checkin, speaking);
    await tester.pumpAndSettle();
    final Finder listen = find.byKey(const ValueKey<String>('stage.listen'));
    await _reveal(tester, listen, StagePlayerPage);
    await tester.tap(listen);
    await tester.pump();
    expect(
      player.playedAssets,
      contains('assets/audio/academy_job_checkin_speaking.mp3'),
      reason: '语音挑战示范音应走已经登记在 media.json 的神经语音资源',
    );
    expect(player.spoken, isEmpty, reason: '有 mp3 时不能退回系统 TTS');

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    final JourneyNode pickup = nodeById('job.pickup')!;
    final JourneyStage listening = pickup.stages.firstWhere(
      (JourneyStage s) => s.kind == JourneyStageKind.listening,
    );
    Routes.openStage(home, pickup, listening);
    await tester.pumpAndSettle();
    await _reveal(tester, listen, StagePlayerPage);
    await tester.tap(listen);
    await tester.pump();
    expect(
      player.playedAssets,
      contains('assets/audio/academy_job_pickup_listening.mp3'),
    );
    expect(player.spoken, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('语音挑战：端侧识别终稿对照目标句、要点与节奏给出本机参考分并保存最高分', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _account,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1900);
    addTearDown(tester.view.reset);
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages
        .firstWhere((JourneyStage s) => s.kind == JourneyStageKind.speaking);
    final SpeakingTask task = stage.speaking!;
    final Uint8List wav = _toneWav(3.0);
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: wav,
      clipDuration: const Duration(seconds: 3),
    );
    final FakeClipRecognizer recognizer =
        FakeClipRecognizer(reply: task.targetZh);
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await tester.pumpWidget(LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
      recorder: recorder,
      recognizer: recognizer,
      player: player,
    ));
    await tester.pumpAndSettle();
    final BuildContext home = _homeContext(tester);
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();

    final Finder start = find.text('开始说');
    await _reveal(tester, start, StagePlayerPage);
    await tester.tap(start);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('说完了'));
    await tester.pumpAndSettle();

    final OralScore expected = OralScorer.score(
      wavBytes: wav,
      referenceText: task.targetZh,
      keywords: task.keywords,
      targetSec: task.targetSeconds,
      transcript: task.targetZh,
    )!;
    expect(expected.isScored, isTrue);
    expect(
        find.byKey(const ValueKey<String>('score.resultCard')), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('score.unscoredCard')), findsNothing);
    expect(find.textContaining('语音挑战 · 本机参考分'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.dim.content')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.dim.keywords')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.dim.fluency')),
        findsOneWidget);
    expect(find.textContaining('内容对齐'), findsWidgets);
    expect(find.textContaining('要点覆盖'), findsWidgets);
    expect(find.textContaining('流利节奏'), findsWidgets);
    expect(find.text('语音挑战 · 本机参考分'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('score.mainValue')))
          .data,
      '${expected.overall}',
    );
    final AcademyController academy = _academy(tester);
    expect(home.learning.bestScoreFor(stage.id), expected.overall);

    // 自评星级入口保留：本机参考分只做练习反馈，不替代学习者自评。
    final Finder full = find.byKey(const ValueKey<String>('speaking.full'));
    await _reveal(tester, full, StagePlayerPage);
    expect(find.textContaining('本机参考分对照目标句'), findsOneWidget);
    await tester.tap(full);
    await tester.pumpAndSettle();
    expect(academy.starsFor(stage.id), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('语音挑战：端侧模型不可用时不出分、不写伪低分，仍可回放与自评', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _account,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1700);
    addTearDown(tester.view.reset);
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages
        .firstWhere((JourneyStage s) => s.kind == JourneyStageKind.speaking);
    final FakeClipRecognizer recognizer =
        FakeClipRecognizer(installed: const <String>[]);
    await tester.pumpWidget(LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
      recorder: FakeRecorder(
        clipBytes: _toneWav(3.0),
        clipDuration: const Duration(seconds: 3),
      ),
      recognizer: recognizer,
      player: FakeSpeechPlayer(),
    ));
    await tester.pumpAndSettle();
    final BuildContext home = _homeContext(tester);
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();

    final Finder start = find.text('开始说');
    await _reveal(tester, start, StagePlayerPage);
    await tester.tap(start);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('说完了'));
    await tester.pumpAndSettle();

    expect(home.learning.bestScoreFor(stage.id), isNull);
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('语音挑战 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('还没有下载识别模型'), findsOneWidget);
    final Finder full = find.byKey(const ValueKey<String>('speaking.full'));
    await _reveal(tester, full, StagePlayerPage);
    expect(full, findsOneWidget);
    await tester.tap(full);
    await tester.pumpAndSettle();
    expect(_academy(tester).starsFor(stage.id), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文与马来文语音挑战：操作提示和发音建议本地化，中文目标句保留', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    final SettingsController settings = AppScope.of(home).settings;
    final JourneyNode node = nodeById('job.checkin')!;
    final JourneyStage stage = node.stages.firstWhere(
      (JourneyStage s) => s.kind == JourneyStageKind.speaking,
    );
    final String target = stage.speaking!.targetZh;
    settings.setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();

    expect(find.text('Hotel check-in · Voice challenge'), findsWidgets);
    expect(
      find.text('Say the whole line, play it back and refine'),
      findsOneWidget,
    );
    expect(
      find.text('Use a front-desk tone and say this sentence clearly.'),
      findsOneWidget,
    );
    expect(find.text('Listen'), findsOneWidget);
    expect(find.text('About 15 sec'), findsOneWidget);
    expect(
      find.textContaining('Keep 「欢迎光临」 light and upbeat'),
      findsOneWidget,
    );
    expect(find.text('Your turn to speak'), findsOneWidget);
    expect(find.text('Target 0:15'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text(target), findsOneWidget, reason: '中文目标句仍是学习内容');
    for (final String zh in <String>[
      '语音挑战',
      '听示范',
      '轮到你开口',
      '用前台接待的语气，清楚地说出这句话。',
    ]) {
      expect(find.text(zh), findsNothing, reason: '英文界面不应出现中文提示：$zh');
    }

    settings.setLanguage(AppLanguage.ms);
    await tester.pumpAndSettle();
    expect(find.text('Daftar masuk hotel · Cabaran bertutur'), findsWidgets);
    expect(
      find.text(
          'Gunakan nada penyambut tetamu dan sebut ayat ini dengan jelas.'),
      findsOneWidget,
    );
    expect(find.text('Dengar'), findsOneWidget);
    expect(find.text('Giliran anda bertutur'), findsOneWidget);
    expect(find.text('Sasaran 0:15'), findsOneWidget);
    expect(find.text('Mula'), findsOneWidget);
    expect(find.text(target), findsOneWidget);
    expect(find.text('轮到你开口'), findsNothing);
    expect(find.textContaining('用前台接待的语气'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('关卡「听示范」可暂停、继续并从同一位置恢复播放', (
    WidgetTester tester,
  ) async {
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 2));
    await _pumpApp(tester, player: player);
    final BuildContext home = _homeContext(tester);
    final JourneyNode checkin = nodeById('job.checkin')!;
    final JourneyStage speaking = checkin.stages.firstWhere(
      (JourneyStage s) => s.kind == JourneyStageKind.speaking,
    );
    Routes.openStage(home, checkin, speaking);
    await tester.pumpAndSettle();
    final Finder listen = find.byKey(const ValueKey<String>('stage.listen'));
    await _reveal(tester, listen, StagePlayerPage);
    final double buttonWidth = tester.getSize(listen).width;

    await tester.tap(listen);
    await tester.pump();
    expect(player.playing.value, isTrue);
    expect(find.text('暂停'), findsOneWidget);
    expect(tester.getSize(listen).width, closeTo(buttonWidth, 0.01),
        reason: '播放中按钮宽度不能缩窄，否则鼠标停在原处就会点不到暂停');

    await tester.tap(listen);
    await tester.pump();
    expect(player.paused.value, isTrue);
    expect(find.text('继续播放'), findsOneWidget);
    expect(tester.getSize(listen).width, closeTo(buttonWidth, 0.01));
    await tester.pump(const Duration(seconds: 3));
    expect(player.paused.value, isTrue);

    await tester.tap(listen);
    await tester.pump();
    expect(player.resumeCalls, 1);
    expect(player.playing.value, isTrue);
    expect(find.text('暂停'), findsOneWidget);

    await player.stop();
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('stage.listen')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('零基础启蒙营与错题回炉的示范音同样可暂停、继续', (
    WidgetTester tester,
  ) async {
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 2));
    await _pumpApp(tester, player: player);
    final BuildContext home = _homeContext(tester);
    final FoundationLesson lesson = kFoundationLessons.first;
    Routes.openFoundation(home, lesson: lesson);
    await tester.pumpAndSettle();
    final Finder lessonSpeak = find.byKey(ValueKey<String>(
      'foundation.speak.${lesson.steps.first.examples.first.zh}',
    ));
    await _reveal(tester, lessonSpeak, FoundationLessonPage);
    await tester.tap(lessonSpeak);
    await tester.pump();
    expect(player.playing.value, isTrue);
    expect(find.byTooltip('暂停'), findsOneWidget);
    await tester.tap(lessonSpeak);
    await tester.pump();
    expect(player.paused.value, isTrue);
    expect(find.byTooltip('继续播放'), findsOneWidget);
    await tester.tap(lessonSpeak);
    await tester.pump();
    expect(player.resumeCalls, 1);
    await player.stop();
    await tester.pump();

    Navigator.of(tester.element(find.byType(FoundationLessonPage))).pop();
    await tester.pumpAndSettle();
    final DateTime now = DateTime.now();
    final ReviewItem seed = ReviewItem(
      id: 'review.speech.demo',
      category: ReviewCategory.pronunciation,
      format: ReviewFormat.listeningMeaning,
      prompt: '哪一句是「请跟我走」？',
      options: const <String>['请跟我走。', '请慢走。'],
      correctIndex: 0,
      explanation: '「请跟我走」是带路的礼貌说法。',
      dueAt: now,
      createdAt: now,
      answer: '请跟我走。',
      pinyin: 'qǐng gēn wǒ zǒu',
    );
    _academy(tester)
        .recordMistake(seed, at: now.subtract(const Duration(days: 2)));
    Routes.openReview(home);
    await tester.pumpAndSettle();
    final Finder listen = find.byKey(const ValueKey<String>('review.listen'));
    await _reveal(tester, listen, ReviewPage);
    await tester.tap(listen);
    await tester.pump();
    expect(player.playing.value, isTrue);
    expect(find.text('暂停'), findsOneWidget);
    await tester.tap(listen);
    await tester.pump();
    expect(player.paused.value, isTrue);
    expect(find.text('继续播放'), findsOneWidget);
    await tester.tap(listen);
    await tester.pump();
    expect(player.resumeCalls, 2);
    expect(player.playing.value, isTrue);
    await player.stop();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('再练：听辨关重置答题状态，可从两星刷新到三星', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages
        .firstWhere((JourneyStage s) => s.id == 'job.pickup.listening');
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('stage.option.1')),
      StagePlayerPage,
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('stage.option.0')),
      StagePlayerPage,
    );
    final AcademyController c = _academy(tester);
    expect(c.starsFor(stage.id), 2);

    await tester.tap(find.text('再练'));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('stage.option.0')), findsOneWidget);
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('stage.option.0')),
      StagePlayerPage,
    );
    expect(c.starsFor(stage.id), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('再练：词汇桥清空配对与反馈，可重新配对', (WidgetTester tester) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage =
        node.stages.firstWhere((JourneyStage s) => s.id == 'job.pickup.vocab');
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();

    for (int i = 0; i < 4; i++) {
      await _tapRevealed(
        tester,
        find.byKey(ValueKey<String>('vocab.left.$i')),
        StagePlayerPage,
      );
      await _tapRevealed(
        tester,
        find.byKey(ValueKey<String>('vocab.right.$i')),
        StagePlayerPage,
      );
    }
    final AcademyController c = _academy(tester);
    expect(c.starsFor(stage.id), 3);
    expect(find.textContaining('全部配对成功'), findsOneWidget);

    await tester.tap(find.text('再练'));
    await tester.pumpAndSettle();
    expect(find.textContaining('全部配对成功'), findsNothing);
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('vocab.left.0')),
      StagePlayerPage,
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('vocab.right.0')),
      StagePlayerPage,
    );
    expect(find.textContaining('配对成功：接机牌'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('再练：句型拼图清空已拼词块与判定，可重新拼句', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages
        .firstWhere((JourneyStage s) => s.id == 'job.pickup.sentence');
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('sentence.token.1')),
      StagePlayerPage,
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('sentence.submit')),
      StagePlayerPage,
    );
    for (int i = 0; i < 5; i++) {
      await _tapRevealed(
        tester,
        find.byKey(ValueKey<String>('sentence.token.$i')),
        StagePlayerPage,
      );
    }
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('sentence.submit')),
      StagePlayerPage,
    );
    final AcademyController c = _academy(tester);
    expect(c.starsFor(stage.id), 2);

    await tester.tap(find.text('再练'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('sentence.token.0')),
      findsOneWidget,
    );
    expect(find.text('点下面的词块，按顺序拼成一句话'), findsOneWidget);
    for (int i = 0; i < 5; i++) {
      await _tapRevealed(
        tester,
        find.byKey(ValueKey<String>('sentence.token.$i')),
        StagePlayerPage,
      );
    }
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('sentence.submit')),
      StagePlayerPage,
    );
    expect(c.starsFor(stage.id), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('再练：角色对话回到第一轮并清空已选回应', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages
        .firstWhere((JourneyStage s) => s.id == 'job.pickup.dialogue');
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.0.reply.0')),
      StagePlayerPage,
    );
    final AcademyController c = _academy(tester);
    expect(c.starsFor(stage.id), 3);

    await tester.tap(find.text('再练'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('beat.0.reply.0')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('beat.next')), findsNothing);
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.0.reply.1')),
      StagePlayerPage,
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.0.reply.0')),
      StagePlayerPage,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('经典交班台：从学习总览回访 3 张值班卡，档位显示 CEFR 三级且可进入旧回合', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    final BuildContext home = _homeContext(tester);
    Routes.openAcademy(home);
    await tester.pumpAndSettle();
    final Finder legacyLink =
        find.byKey(const ValueKey<String>('academy.legacyHandover'));
    await _reveal(tester, legacyLink, AcademyHomePage);
    await tester.tap(legacyLink);
    await tester.pumpAndSettle();
    expect(find.text('经典交班台'), findsOneWidget);
    expect(find.textContaining('3 张值班卡'), findsWidgets);
    final Finder first =
        find.byKey(const ValueKey<String>('legacy.task.frontdesk-chen'));
    await _reveal(tester, first, LegacyHandoverPage);
    expect(first, findsOneWidget);
    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(find.textContaining('A1 · '), findsWidgets);
    expect(find.textContaining('A2 · '), findsWidgets);
    expect(find.textContaining('B1 · '), findsWidgets);
    expect(find.textContaining('A0'), findsNothing);
    expect(find.textContaining('Pre-A1'), findsNothing);
  });

  testWidgets('宽屏 1280×800：通关图、角色扮演、文化桥、回炉站、启蒙营均无溢出', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, size: const Size(1280, 800));
    final BuildContext home = _homeContext(tester);
    for (final void Function(BuildContext) open
        in <void Function(BuildContext)>[
      Routes.openAcademy,
      Routes.openRolePlay,
      Routes.openCultureBridge,
      Routes.openReview,
      Routes.openFoundation,
    ]) {
      open(home);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();
    }
    // 节点详情页也做一次宽屏检查。
    Routes.openJourneyNode(home, nodeById('place.melaka')!);
    await tester.pumpAndSettle();
    expect(find.text('7 步走读'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Uint8List _toneWav(double seconds) {
  final int n = (seconds * SpeechEnergy.sampleRate).round();
  final ByteData data = ByteData(44 + n * 2);
  void str(int offset, String value) {
    for (int i = 0; i < value.length; i++) {
      data.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + n * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, SpeechEnergy.sampleRate, Endian.little);
  data.setUint32(28, SpeechEnergy.sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, n * 2, Endian.little);
  for (int i = 0; i < n; i++) {
    final double value =
        0.2 * math.sin(2 * math.pi * 220 * i / SpeechEnergy.sampleRate);
    data.setInt16(44 + i * 2, (value * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
