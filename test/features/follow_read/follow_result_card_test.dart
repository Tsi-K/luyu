import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/follow_score.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/features/follow_read/follow_read_bar.dart';

void main() {
  late SettingsController settings;
  late LearningController learning;

  setUp(() {
    settings = SettingsController(language: AppLanguage.zh);
    learning = LearningController();
  });

  tearDown(() {
    settings.dispose();
    learning.dispose();
  });

  Widget wrap(FollowScore score, {VoidCallback? onRetry}) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FollowResultCard(
              score: score,
              onRetry: onRetry ?? () {},
              duration: const Duration(milliseconds: 2400),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('跟读结果卡展示新三维与客观证据；内容最弱时先练目标句', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore(
      overall: 62,
      content: 55,
      acoustic: 68,
      fluency: 90,
      mode: FollowScoreMode.full,
      syllables: <int>[70, 65, 80, 90],
      tipKey: 'score.tip.complete',
      expectedTokens: 12,
      matchedTokens: 7,
      exactTokens: 7,
      missingTokens: 5,
      missingWords: <String>['双塔'],
      acousticDistance: 8.2,
      acousticReferenceMatched: true,
      speakingSeconds: 1.2,
      totalSeconds: 2.4,
      longestPause: 0.3,
      articulationRate: 3.2,
    )));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsOneWidget);
    expect(find.textContaining('跟读 · 本机参考分'), findsOneWidget);
    expect(find.textContaining('读音内容'), findsWidgets);
    expect(find.textContaining('声学相似'), findsWidgets);
    expect(find.textContaining('流利度'), findsWidgets);
    expect(find.textContaining('命中 7/12 个音节 · 漏 5'), findsOneWidget);
    expect(find.textContaining('DTW 距离 8.2'), findsOneWidget);
    expect(find.textContaining('语速约 3.2 音节/秒'), findsOneWidget);
    expect(find.textContaining('先练这里'), findsOneWidget);
    expect(find.text('把目标句读完整、读准'), findsOneWidget);
    expect(find.textContaining('双塔'), findsWidgets);
    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    expect(facts.data, contains('说了 2.4 秒'));
    expect(facts.data, isNot(contains('语速')));
    expect(facts.data, isNot(contains('最长停顿')));
  });

  testWidgets('无 ASR：读音内容显示本次未测、可信度低，并建议下次测内容',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore(
      overall: 60,
      content: null,
      acoustic: 93,
      fluency: 90,
      mode: FollowScoreMode.acousticOnly,
      syllables: <int>[90, 90, 90],
      tipKey: 'score.tip.noAsr',
      totalSeconds: 2.4,
      acousticDistance: 0.6,
      acousticReferenceMatched: true,
    )));
    await tester.pumpAndSettle();

    expect(find.textContaining('跟读 · 仅声学估算'), findsOneWidget);
    expect(find.textContaining('本次未测'), findsOneWidget);
    expect(find.textContaining('只评了声学相似与停顿'), findsWidgets);
    expect(find.textContaining('未取得可用识别文字'), findsOneWidget);
    expect(find.text('下次把读音内容也测上'), findsOneWidget);
    expect(find.text('读音内容'), findsWidgets);
  });

  testWidgets('声学相似最弱时建议模仿示范，第一条建议与先练这里对应',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore(
      overall: 82,
      content: 100,
      acoustic: 58,
      fluency: 95,
      mode: FollowScoreMode.full,
      syllables: <int>[60, 55, 70, 80],
      tipKey: 'score.tip.good',
      expectedTokens: 12,
      matchedTokens: 12,
      exactTokens: 12,
      acousticDistance: 14.0,
      acousticReferenceMatched: true,
      speakingSeconds: 2.4,
      totalSeconds: 2.6,
      articulationRate: 3.5,
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('先练这里'), findsOneWidget);
    expect(find.text('让声音更贴近示范'), findsOneWidget);
  });

  testWidgets('录音过短无法评分：只提示原因，不渲染分数卡', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore.error('score.tooShort')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.text('太短了，至少读 0.6 秒再试'), findsOneWidget);
    expect(find.text('重新录制'), findsOneWidget);
  });
}
