import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/oral_scorer.dart';
import 'package:luyu/audio/scoring/score_status.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/features/oral/widgets/oral_result_card.dart';

OralScore _score({
  int content = 95,
  double keywordCoverage = 0,
  int keywordsTotal = 0,
  int keywordsHit = 0,
  List<String> missingKeywords = const <String>[],
  int fluency = 92,
  int pauseScore = 100,
  int paceScore = 100,
  int? overall,
  ScoreStatus status = ScoreStatus.scored,
  double speakingSeconds = 3.2,
  double totalSeconds = 4.0,
  int targetSeconds = 45,
  double longestPause = 0.2,
  int pauseCount = 0,
  double articulationRate = 3.0,
  int expectedTokens = 16,
  int exactTokens = 15,
  int nearTokens = 0,
  int missingTokens = 0,
  int wrongTokens = 1,
  int extraTokens = 0,
  List<String> missingWords = const <String>[],
  List<String> wrongWords = const <String>[],
  List<String> extraWords = const <String>[],
  String hintKey = 'oral.auto.hintGood',
}) {
  final bool scored = status == ScoreStatus.scored;
  final int? keyPoints =
      keywordsTotal > 0 ? (keywordCoverage * 100).round() : null;
  final int? computedOverall = !scored
      ? null
      : overall ??
          (keywordsTotal > 0
              ? ((45 * content + 25 * keyPoints! + 30 * fluency) / 100).round()
              : ((65 * content + 35 * fluency) / 100).round());
  return OralScore(
    status: status,
    overall: computedOverall,
    content: scored ? content : null,
    fluency: scored ? fluency : null,
    pauseScore: scored ? pauseScore : null,
    paceScore: scored ? paceScore : null,
    speakingSeconds: speakingSeconds,
    totalSeconds: totalSeconds,
    targetSeconds: targetSeconds,
    longestPause: longestPause,
    pauseCount: pauseCount,
    articulationRate: articulationRate,
    expectedTokens: expectedTokens,
    matchedTokens: exactTokens + nearTokens,
    exactTokens: exactTokens,
    nearTokens: nearTokens,
    missingTokens: missingTokens,
    wrongTokens: wrongTokens,
    extraTokens: extraTokens,
    keywordCoverage: keywordCoverage,
    keywordsTotal: keywordsTotal,
    keywordsHit: keywordsHit,
    missingKeywords: missingKeywords,
    missingWords: missingWords,
    wrongWords: wrongWords,
    extraWords: extraWords,
    hintKey: hintKey,
  );
}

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

  Widget wrap(OralScore score, {bool isGuide = false}) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: OralResultCard(score: score, isGuide: isGuide),
          ),
        ),
      ),
    );
  }

  testWidgets('有要点题展示三维与各自权重/证据；不再出现声学、DTW 或未测占位', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(
      _score(
        content: 94,
        keywordCoverage: 0.80,
        keywordsTotal: 5,
        keywordsHit: 4,
        missingKeywords: const <String>['观景台'],
        fluency: 100,
        pauseScore: 100,
        paceScore: 100,
        longestPause: 0.2,
        articulationRate: 3.0,
        exactTokens: 15,
        wrongTokens: 1,
        wrongWords: const <String>['三→四'],
      ),
      isGuide: true,
    ));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('score.resultCard')), findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('score.unscoredCard')), findsNothing);
    expect(find.textContaining('讲解练习 · 本机参考分'), findsOneWidget);
    expect(find.textContaining('内容对齐'), findsWidgets);
    expect(find.textContaining('要点覆盖'), findsWidgets);
    expect(find.textContaining('流利节奏'), findsWidgets);
    expect(find.byKey(const ValueKey<String>('score.dim.content')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.dim.keywords')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.dim.fluency')),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('score.dim.acoustic')), findsNothing);
    expect(find.text('声学表现'), findsNothing);
    expect(find.text('声学相似'), findsNothing);
    expect(find.textContaining('不比较音色、声调或声学相似度'), findsWidgets);
    expect(find.textContaining('DTW'), findsNothing);
    expect(find.textContaining('仅声音'), findsNothing);
    expect(find.textContaining('本次未测'), findsNothing);
    expect(find.text('45%'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('30%'), findsOneWidget);

    expect(
      find.textContaining('完全命中 15/16 个音节 · 近音 0 · 漏 0 · 错 1 · 多 0'),
      findsOneWidget,
    );
    expect(
      find.textContaining('说到 4/5 个要点 · 平均覆盖 80%'),
      findsOneWidget,
    );
    expect(
      find.textContaining('有效发声 3.2 秒 · 最长停顿 0.2 秒（偏长 0 次） · 语速约 3.0 音节/秒'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('score.mainValue')))
          .data,
      '92', // .45×94 + .25×80 + .30×100 = 92.3
    );

    // 加权失分：内容 6×45%=2.7，要点 20×25%=5.0，节奏 0 → 先练要点。
    final Finder keywordDim =
        find.byKey(const ValueKey<String>('score.dim.keywords'));
    expect(
      find.descendant(of: keywordDim, matching: find.text('先练这里')),
      findsOneWidget,
    );
    final Finder card = find.byKey(const ValueKey<String>('score.resultCard'));
    expect(
      find.descendant(of: card, matching: find.text('补上没提到的要点')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.textContaining('观景台')),
      findsWidgets,
    );

    // 事实条只放不计分的时长与参考示例时长；语速/停顿/要点留在各自维度证据。
    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    expect(facts.data, contains('说了 4 秒'));
    expect(facts.data, contains('参考示例约 45 秒（不计分）'));
    expect(facts.data, isNot(contains('语速')));
    expect(facts.data, isNot(contains('最长停顿')));
    expect(facts.data, isNot(contains('要点')));
  });

  testWidgets('无要点题动态重归一化为内容 65% + 流利节奏 35%，不渲染要点空维', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(_score(
      content: 80,
      fluency: 70,
      pauseScore: 60,
      paceScore: 89,
      exactTokens: 13,
      missingTokens: 3,
      wrongTokens: 0,
      missingWords: const <String>['双塔'],
      longestPause: 1.8,
      pauseCount: 1,
      articulationRate: 5.2,
    )));
    await tester.pumpAndSettle();

    expect(find.text('65%'), findsOneWidget);
    expect(find.text('35%'), findsOneWidget);
    expect(find.text('25%'), findsNothing);
    expect(
        find.byKey(const ValueKey<String>('score.dim.keywords')), findsNothing);
    expect(find.textContaining('要点覆盖'), findsNothing);
    expect(find.textContaining('说到 0/0 个要点'), findsNothing);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('score.mainValue')))
          .data,
      '77', // .65×80 + .35×70 = 76.5
    );
    // 内容失分 20×65%=13 > 流利失分 30×35%=10.5，先给漏词建议。
    expect(find.text('把漏掉的字词补全'), findsOneWidget);
    expect(find.textContaining('双塔'), findsWidgets);
  });

  testWidgets('流利节奏最弱时第一条建议对应具体原因（长停顿）并排在前面', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(_score(
      content: 95,
      fluency: 62,
      pauseScore: 50,
      paceScore: 83,
      exactTokens: 16,
      wrongTokens: 0,
      longestPause: 2.0,
      pauseCount: 1,
      articulationRate: 5.5,
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('先练这里'), findsOneWidget);
    final Finder card = find.byKey(const ValueKey<String>('score.resultCard'));
    final Finder pauseTitle =
        find.descendant(of: card, matching: find.text('把长停顿接起来'));
    expect(pauseTitle, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.textContaining('最长停了 2 秒')),
      findsOneWidget,
    );
    expect(find.text('把漏掉的字词补全'), findsNothing);
    expect(find.text('保持这个状态'), findsNothing);
  });

  testWidgets('可信度按证据充分度分高/中/低，不再依赖声学阈值', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(_score(
      content: 90,
      fluency: 95,
      pauseScore: 100,
      paceScore: 86,
      speakingSeconds: 1.5,
      exactTokens: 16,
      wrongTokens: 0,
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('重合充分'), findsOneWidget);

    await tester.pumpWidget(wrap(_score(
      content: 70,
      fluency: 92,
      speakingSeconds: 1.0,
      exactTokens: 14,
      missingTokens: 2,
      missingWords: const <String>['一句'],
      wrongTokens: 0,
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('只作大致参考'), findsOneWidget);

    await tester.pumpWidget(wrap(_score(
      content: 30,
      fluency: 92,
      speakingSeconds: 1.0,
      exactTokens: 5,
      missingTokens: 11,
      missingWords: const <String>['一句完整回答'],
      wrongTokens: 0,
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('只作很粗的线索'), findsOneWidget);
  });

  testWidgets('无 ASR：不出分、不显示可信度，只展示录音事实、下载模型与可做事项',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(
      _score(
        status: ScoreStatus.noTranscript,
        speakingSeconds: 3.2,
        totalSeconds: 4.0,
        targetSeconds: 45,
        keywordsTotal: 5,
        hintKey: 'oral.auto.hintNoAsr',
      ),
      isGuide: true,
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(
        find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.text('/ 100'), findsNothing);
    expect(find.textContaining('讲解练习 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('本次未出分'), findsWidgets);
    expect(find.textContaining('声学'), findsNothing);
    expect(find.textContaining('仅声音估算'), findsNothing);
    expect(find.textContaining('可信度'), findsNothing);
    expect(find.textContaining('本次未测'), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.confidenceLevel')),
        findsNothing);
    expect(find.textContaining('没有可用的识别文字，无法核对内容与要点'), findsOneWidget);
    expect(find.text('开启识别或下载离线模型后再测'), findsOneWidget);
    expect(find.textContaining('设置 → 语音'), findsOneWidget);
    expect(find.textContaining('离线识别模型'), findsOneWidget);
    expect(find.text('先回放，再对照示例练一遍'), findsOneWidget);
    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    expect(facts.data, contains('说了 4 秒'));
    expect(facts.data, contains('检测到发声 3.2 秒（不计分）'));
    expect(facts.data, contains('参考示例约 45 秒（不计分）'));
    expect(facts.data, isNot(contains('语速')));
    expect(facts.data, isNot(contains('最长停顿')));
    expect(facts.data, isNot(contains('要点')));
  });

  testWidgets('全程无声：口语闯关不出分，指引检查麦克风而非下载模型', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(_score(
      status: ScoreStatus.silent,
      speakingSeconds: 0,
      totalSeconds: 2.0,
      targetSeconds: 45,
      keywordsTotal: 1,
      hintKey: 'oral.auto.hintSilent',
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('口语闯关 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('几乎没有检测到说话声'), findsOneWidget);
    expect(find.text('检查麦克风后重新录一遍'), findsOneWidget);
    expect(find.text('开启识别或下载离线模型后再测'), findsNothing);
    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    expect(facts.data, contains('说了 2 秒'));
    expect(facts.data, isNot(contains('检测到发声')));
  });

  testWidgets('有识别文字但录音音量不足：不出分原因说明音量问题，不称没有检测到说话声', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(_score(
      status: ScoreStatus.unverifiedSpeech,
      speakingSeconds: 0,
      totalSeconds: 5.0,
      targetSeconds: 12,
      keywordsTotal: 1,
      hintKey: 'oral.auto.hintUnverifiedSpeech',
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('口语闯关 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('已识别到文字'), findsWidgets);
    expect(find.textContaining('录音音量过低或有效语音太短'), findsWidgets);
    expect(find.textContaining('几乎没有检测到说话声'), findsNothing);
    expect(find.text('检查麦克风后重新录一遍'), findsOneWidget);
    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    expect(facts.data, contains('说了 5 秒'));
    expect(facts.data, isNot(contains('检测到发声')));
  });

  testWidgets('三语：英文与马来文的结果卡使用新维度与未出分指引，不残留旧声学文案', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(480, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    settings.setLanguage(AppLanguage.en);
    await tester.pumpWidget(wrap(_score(
      content: 94,
      keywordCoverage: 0.80,
      keywordsTotal: 5,
      keywordsHit: 4,
      missingKeywords: const <String>['viewing deck'],
      fluency: 100,
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('Content alignment'), findsWidgets);
    expect(find.textContaining('Key-point coverage'), findsWidgets);
    expect(find.textContaining('Flow & pace'), findsWidgets);
    expect(find.textContaining('Acoustic'), findsNothing);
    expect(find.textContaining('DTW'), findsNothing);
    expect(find.textContaining('Sound-only'), findsNothing);

    await tester.pumpWidget(wrap(
      _score(
        status: ScoreStatus.noTranscript,
        targetSeconds: 45,
        hintKey: 'oral.auto.hintNoAsr',
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(find.textContaining('No usable transcript was recognised'),
        findsOneWidget);
    expect(
      find.text(
          'Turn on recognition or download an offline model, then try again'),
      findsOneWidget,
    );
    expect(find.textContaining('Settings → Audio'), findsOneWidget);
    expect(find.textContaining('Acoustic'), findsNothing);
    expect(find.textContaining('Confidence'), findsNothing);

    settings.setLanguage(AppLanguage.ms);
    await tester.pumpWidget(wrap(_score(
      content: 94,
      keywordCoverage: 0.80,
      keywordsTotal: 5,
      keywordsHit: 4,
      missingKeywords: const <String>['dek pandangan'],
      fluency: 100,
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('Penjajaran kandungan'), findsWidgets);
    expect(find.textContaining('Liputan isi utama'), findsWidgets);
    expect(find.textContaining('Kelancaran & rentak'), findsWidgets);
    expect(find.textContaining('Akustik'), findsNothing);
    expect(find.textContaining('DTW'), findsNothing);
    expect(find.textContaining('Anggaran suara'), findsNothing);

    await tester.pumpWidget(wrap(_score(
      status: ScoreStatus.noTranscript,
      targetSeconds: 45,
      hintKey: 'oral.auto.hintNoAsr',
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')),
        findsOneWidget);
    expect(find.textContaining('Tiada transkripsi berguna dikesan'),
        findsOneWidget);
    expect(
      find.text(
          'Hidupkan pengecaman atau muat turun model luar talian, kemudian cuba lagi'),
      findsOneWidget,
    );
    expect(find.textContaining('Tetapan → Audio'), findsOneWidget);
    expect(find.textContaining('Akustik'), findsNothing);
    expect(find.textContaining('Keyakinan'), findsNothing);
  });
}
