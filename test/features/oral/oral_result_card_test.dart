import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/oral_scorer.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/features/oral/widgets/oral_result_card.dart';

OralScore _score({
  required int? content,
  required int acoustic,
  required int fluency,
  OralScoreMode mode = OralScoreMode.full,
}) {
  final int contentValue = content ?? 0;
  return OralScore(
    overall: mode == OralScoreMode.full
        ? (0.5 * contentValue + 0.2 * acoustic + 0.3 * fluency).round()
        : 58,
    content: content,
    acoustic: acoustic,
    steadiness: acoustic,
    fluency: fluency,
    mode: mode,
    speakingSeconds: 3.2,
    totalSeconds: 4.0,
    targetSeconds: 45,
    longestPause: 0.2,
    pauseCount: 0,
    articulationRate: 3.0,
    expectedTokens: 16,
    matchedTokens: 16,
    exactTokens: 16,
    nearTokens: 0,
    missingTokens: 0,
    wrongTokens: 0,
    extraTokens: 0,
    keywordCoverage: 1,
    keywordsTotal: 1,
    keywordsHit: 1,
    missingWords: const <String>[],
    wrongWords: const <String>[],
    extraWords: const <String>[],
    acousticReferenceMatched: false,
    hintKey: 'oral.auto.hintGood',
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

  testWidgets('事实条只放不计分的时间语境；语速/停顿/要点只留在维度证据里',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(_score(content: 95, acoustic: 90, fluency: 92)));
    await tester.pumpAndSettle();

    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    final String factsText = facts.data ?? '';
    expect(factsText, contains('说了 4 秒'));
    expect(factsText, contains('参考示例约 45 秒'));
    expect(factsText, contains('不计分'));
    expect(factsText, isNot(contains('语速')));
    expect(factsText, isNot(contains('最长停顿')));
    expect(factsText, isNot(contains('要点')));

    // 这些证据仍在各自维度里，没有丢失。
    expect(find.textContaining('语速约 3.0 音节/秒'), findsOneWidget);
    expect(find.textContaining('命中 16/16 个音节'), findsOneWidget);
  });

  testWidgets('最低维是声学表现时，建议第一条对应「先练这里」', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(_score(content: 95, acoustic: 50, fluency: 95)));
    await tester.pumpAndSettle();

    expect(find.textContaining('先练这里'), findsOneWidget);
    expect(find.text('把声音放稳、靠近麦克风'), findsOneWidget);
    // 第一条建议卡片在「补上要点」等其他建议之前。
    final double acousticY = tester.getTopLeft(find.text('把声音放稳、靠近麦克风')).dy;
    for (final String other in <String>['补上没提到的要点', '把长停顿接起来']) {
      final Finder f = find.text(other);
      if (f.evaluate().isNotEmpty) {
        expect(tester.getTopLeft(f).dy, greaterThan(acousticY));
      }
    }
  });

  testWidgets('无可用文字：内容维度显示本次未测，不拿 0 分冒充，可信度低',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(
      _score(
        content: null,
        acoustic: 90,
        fluency: 95,
        mode: OralScoreMode.acousticOnly,
      ),
      isGuide: true,
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('讲解练习 · 仅声音估算'), findsOneWidget);
    expect(find.textContaining('本次未测'), findsOneWidget);
    expect(find.textContaining('只评了声音表现'), findsOneWidget);
    expect(find.textContaining('内容未测（没有可用识别文字）'), findsOneWidget);
  });
}
