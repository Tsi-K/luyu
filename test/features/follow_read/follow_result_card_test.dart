import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/follow_score.dart';
import 'package:luyu/audio/scoring/score_status.dart';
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

  testWidgets('跟读结果卡只展示读音对齐 70% 与流利节奏 30%，不再出现声学/DTW',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore(
      status: ScoreStatus.scored,
      overall: 66,
      content: 55,
      fluency: 90,
      pauseScore: 100,
      paceScore: 70,
      tipKey: 'score.tip.complete',
      expectedTokens: 12,
      matchedTokens: 7,
      exactTokens: 7,
      nearTokens: 0,
      missingTokens: 5,
      missingWords: <String>['双塔'],
      speakingSeconds: 1.2,
      totalSeconds: 2.4,
      longestPause: 0.3,
      articulationRate: 3.2,
    )));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('score.resultCard')), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('score.unscoredCard')), findsNothing);
    expect(find.textContaining('跟读 · 本机参考分'), findsOneWidget);
    expect(find.textContaining('读音对齐'), findsWidgets);
    expect(find.textContaining('流利节奏'), findsWidgets);
    expect(find.text('70%'), findsOneWidget);
    expect(find.text('30%'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.dim.content')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.dim.fluency')),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('score.dim.acoustic')), findsNothing);
    expect(find.text('声学相似'), findsNothing);
    expect(find.text('声学表现'), findsNothing);
    expect(find.textContaining('不比较音色、声调或声学相似度'), findsWidgets);
    expect(find.textContaining('DTW'), findsNothing);
    expect(find.textContaining('仅声学'), findsNothing);
    expect(find.textContaining('仅声音'), findsNothing);
    expect(find.textContaining('本次未测'), findsNothing);

    expect(
      find.textContaining('完全命中 7/12 个音节 · 近音 0 · 漏 5 · 错 0 · 多 0'),
      findsOneWidget,
    );
    expect(
      find.textContaining('有效发声 1.2 秒 · 最长停顿 0.3 秒（偏长 0 次） · 语速约 3.2 音节/秒'),
      findsOneWidget,
    );
    expect(find.textContaining('先练这里'), findsOneWidget);
    expect(find.text('补上漏掉的字词'), findsOneWidget);
    expect(find.textContaining('双塔'), findsWidgets);
    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    expect(facts.data, '说了 2.4 秒');
    expect(facts.data, isNot(contains('语速')));
    expect(facts.data, isNot(contains('停顿')));
  });

  testWidgets('先练哪里按加权失分决定：内容 80 vs 流利 70 时先标内容', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore(
      status: ScoreStatus.scored,
      overall: 77,
      content: 80,
      fluency: 70,
      pauseScore: 60,
      paceScore: 70,
      expectedTokens: 10,
      matchedTokens: 8,
      exactTokens: 8,
      missingTokens: 2,
      missingWords: <String>['双塔'],
      speakingSeconds: 2.0,
      totalSeconds: 2.4,
      longestPause: 1.8,
      articulationRate: 3.2,
    )));
    await tester.pumpAndSettle();
    // 内容失分 20×70%=14，大于流利失分 30×30%=9，所以标的不是数值更低的流利。
    final Finder content =
        find.byKey(const ValueKey<String>('score.dim.content'));
    final Finder fluency =
        find.byKey(const ValueKey<String>('score.dim.fluency'));
    expect(
      find.descendant(of: content, matching: find.text('先练这里')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: fluency, matching: find.text('先练这里')),
      findsNothing,
    );
    expect(find.text('补上漏掉的字词'), findsOneWidget);
    // 流利仍低于 85，第二条建议对应节奏问题（偏长停顿）。
    expect(find.text('把长停顿接起来'), findsOneWidget);
  });

  testWidgets('流利节奏最弱时第一条建议对应具体原因（长停顿）', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore(
      status: ScoreStatus.scored,
      overall: 87,
      content: 100,
      fluency: 57,
      pauseScore: 40,
      paceScore: 50,
      expectedTokens: 12,
      matchedTokens: 12,
      exactTokens: 12,
      speakingSeconds: 2.4,
      totalSeconds: 4.0,
      longestPause: 2.0,
      pauseCount: 1,
      articulationRate: 5.2,
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('先练这里'), findsOneWidget);
    final Finder card = find.byKey(const ValueKey<String>('score.resultCard'));
    expect(
      find.descendant(of: card, matching: find.text('把长停顿接起来')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.textContaining('最长停了 2 秒')),
      findsOneWidget,
    );
  });

  testWidgets('可信度按证据充分度分高/中/低，与是否声学接近无关', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FollowScore scored(int content, double speaking, int overall) =>
        FollowScore(
          status: ScoreStatus.scored,
          overall: overall,
          content: content,
          fluency: 90,
          pauseScore: 90,
          paceScore: 90,
          expectedTokens: 12,
          matchedTokens: (content / 100 * 12).round(),
          exactTokens: (content / 100 * 12).round(),
          speakingSeconds: speaking,
          totalSeconds: speaking + 0.2,
          articulationRate: 3.3,
        );

    await tester.pumpWidget(wrap(scored(92, 1.5, 91)));
    await tester.pumpAndSettle();
    expect(find.textContaining('读音对齐和节奏都有足够证据'), findsOneWidget);

    await tester.pumpWidget(wrap(scored(70, 1.2, 76)));
    await tester.pumpAndSettle();
    expect(find.textContaining('但重合有限'), findsOneWidget);

    await tester.pumpWidget(wrap(scored(30, 1.2, 48)));
    await tester.pumpAndSettle();
    expect(find.textContaining('重合很少'), findsOneWidget);
  });

  testWidgets('无 ASR：不出分、不渲染数字主分或可信度，只展示录音事实与下载模型指引',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    int retries = 0;
    await tester.pumpWidget(wrap(
      const FollowScore(
        status: ScoreStatus.noTranscript,
        overall: null,
        content: null,
        fluency: null,
        tipKey: 'score.tip.noAsr',
        expectedTokens: 12,
        speakingSeconds: 1.2,
        totalSeconds: 2.4,
      ),
      onRetry: () => retries++,
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.text('/ 100'), findsNothing);
    expect(find.textContaining('跟读 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('本次未出分'), findsWidgets);
    expect(find.textContaining('只评了声学相似'), findsNothing);
    expect(find.textContaining('仅声学估算'), findsNothing);
    expect(find.textContaining('可信度'), findsNothing);
    expect(find.textContaining('本次未测'), findsNothing);
    expect(find.textContaining('没有可用的识别文字，无法核对读音内容'), findsOneWidget);
    expect(find.text('开启识别或下载离线模型后再测'), findsOneWidget);
    expect(find.textContaining('设置 → 语音'), findsOneWidget);
    expect(find.textContaining('离线识别模型'), findsOneWidget);
    expect(find.text('先回放，再对照示范练一遍'), findsOneWidget);
    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    expect(facts.data, contains('录音 2.4 秒'));
    expect(facts.data, contains('检测到发声 1.2 秒（不计分）'));
    expect(facts.data, isNot(contains('语速')));
    expect(facts.data, isNot(contains('停顿')));

    await tester.tap(find.text('重新录制'));
    await tester.pump();
    expect(retries, 1);
  });

  testWidgets('全程无声：不出分，指引检查麦克风，不展示任何伪 0 分', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore(
      status: ScoreStatus.silent,
      overall: null,
      content: null,
      fluency: null,
      tipKey: 'score.tip.silent',
      totalSeconds: 2.4,
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('几乎没有检测到说话声'), findsOneWidget);
    expect(find.text('检查麦克风后重新录一遍'), findsOneWidget);
    final Finder fact = find.byKey(const ValueKey<String>('score.facts'));
    expect(tester.widget<Text>(fact).data, '录音 2.4 秒');
    expect(find.textContaining('检测到发声'), findsNothing);
  });

  testWidgets('有识别文字但录音音量不足：原因不再称没有检测到说话声，保留重录指引', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore(
      status: ScoreStatus.unverifiedSpeech,
      overall: null,
      content: null,
      fluency: null,
      tipKey: 'score.tip.unverifiedSpeech',
      totalSeconds: 2.4,
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('已识别到文字'), findsWidgets);
    expect(find.textContaining('录音音量过低或有效语音太短'), findsWidgets);
    expect(find.textContaining('几乎没有检测到说话声'), findsNothing);
    expect(find.text('检查麦克风后重新录一遍'), findsOneWidget);
    expect(find.textContaining('检测到发声'), findsNothing);
  });

  testWidgets('录音过短无法评分：只提示原因并保留重录，不渲染数字分数卡', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const FollowScore.error(
      'score.tooShort',
      status: ScoreStatus.tooShort,
    )));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.text('太短了，至少读 0.6 秒再试'), findsOneWidget);
    expect(find.text('重新录制'), findsOneWidget);
  });
}
