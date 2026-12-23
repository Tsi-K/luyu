import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_scope.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_scope.dart';
import 'package:lvyu/content/content_validator.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/vocab/vocab_l10n.dart';
import 'package:lvyu/features/vocab/vocab_page.dart';
import 'package:lvyu/features/vocab/vocab_study_entry.dart';

import '../../support/harness.dart';

LexiconEntry _entry(
  String id, {
  required String zh,
  required String pinyin,
  required String en,
  required String ms,
  required String example,
  String pos = '名',
}) {
  return LexiconEntry(
    id: id,
    zh: zh,
    pinyin: pinyin,
    pos: pos,
    en: en,
    ms: ms,
    example: example,
    refId: '',
  );
}

final List<LexiconEntry> _entries = <LexiconEntry>[
  _entry(
    'vocab.bihua',
    zh: '壁画',
    pinyin: 'bìhuà',
    en: 'mural',
    ms: 'mural',
    example: '这条街的壁画很有名。',
  ),
  _entry(
    'vocab.tingliu',
    zh: '停留',
    pinyin: 'tíngliú',
    en: 'to stay',
    ms: 'berhenti',
    example: '我们在这里停留十五分钟。',
  ),
  _entry(
    'vocab.renshi',
    zh: '认识',
    pinyin: 'rènshi',
    en: 'to know',
    ms: 'kenal',
    example: '',
  ),
];

Widget _wrap({
  required SettingsController settings,
  required LearningController learning,
  required Widget child,
  List<LexiconEntry>? entries,
}) {
  return AppScope(
    settings: settings,
    learning: learning,
    child: ContentScope(
      result: ContentLoadResult(
        bundle: buildBundle(entries: entries ?? _entries),
        issues: const <ContentIssue>[],
      ),
      child: AudioScope(
        recorder: FakeRecorder(),
        player: FakeSpeechPlayer(),
        recognizer: FakeRecognizer(supported: false),
        child: MaterialApp(
          theme: AppTheme.light,
          home: child,
        ),
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(900, 1400);
  addTearDown(tester.view.reset);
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

  test('生词学习新增文案都提供 zh / en / ms 三语，且不使用占位空串', () {
    expect(kVocabStudyStrings, isNotEmpty);
    for (final MapEntry<String, List<String>> e in kVocabStudyStrings.entries) {
      expect(e.value.length, 3, reason: '${e.key} 需要三语');
      for (final String text in e.value) {
        expect(text.trim(), isNotEmpty, reason: '${e.key} 文案不能为空');
      }
    }
    for (final List<String> row in kVocabStudyStrings.values) {
      expect(row[1], isNot(row[0]), reason: '英文应与中文不同');
      expect(row[2], isNot(row[0]), reason: '马来文应与中文不同');
    }
  });

  testWidgets('词库浏览：未收藏词点「认识了」只翻下一张，不自动加入生词本', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const VocabPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('壁画'), findsWidgets);
    expect(find.textContaining('不会自动加入生词本'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('vocab.library.known')));
    await tester.pumpAndSettle();

    expect(learning.savedVocabIds, isEmpty);
    expect(learning.vocabStatus('vocab.bihua'), VocabStatus.uncollected);
    expect(learning.dueVocabIds, isEmpty);
    expect(learning.learningVocabIds, isEmpty);
    expect(learning.todayActions, 0);
    expect(find.text('停留'), findsWidgets);
  });

  testWidgets('词库浏览：可用「收藏 / 移出生词本」显式收藏，移出会清空进度', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const VocabPage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('vocab.saveWord')));
    await tester.pumpAndSettle();
    expect(learning.isSaved('vocab.bihua'), isTrue);
    expect(learning.vocabStatus('vocab.bihua'), VocabStatus.learning);
    expect(learning.boxFor('vocab.bihua'), 0);
    expect(learning.isDue('vocab.bihua'), isTrue);
    expect(find.byKey(const ValueKey<String>('vocab.removeSaved')),
        findsOneWidget);

    learning.reviewVocab('vocab.bihua', known: true);
    await tester.pumpAndSettle();
    expect(learning.boxFor('vocab.bihua'), 1);
    await tester.tap(find.byKey(const ValueKey<String>('vocab.removeSaved')));
    await tester.pumpAndSettle();
    expect(learning.isSaved('vocab.bihua'), isFalse);
    expect(learning.boxFor('vocab.bihua'), 0);
    expect(learning.dueFor('vocab.bihua'), isNull);
    expect(
        find.byKey(const ValueKey<String>('vocab.saveWord')), findsOneWidget);
  });

  testWidgets('词库浏览：未收藏点「还不熟，加入生词本」才主动收录并进入待学', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const VocabPage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('vocab.library.again')));
    await tester.pumpAndSettle();
    expect(learning.savedVocabIds, <String>{'vocab.bihua'});
    expect(learning.vocabStatus('vocab.bihua'), VocabStatus.learning);
    expect(learning.isDue('vocab.bihua'), isTrue);
    expect(learning.dueVocabIds, <String>['vocab.bihua']);
    expect(learning.learningVocabIds, <String>['vocab.bihua']);
    expect(find.text('停留'), findsWidgets);
  });

  testWidgets('生词页主按钮「开始学词」进入专门一轮：翻面看释义例句，自评推进并完成', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    learning.saveVocab('vocab.bihua');
    learning.saveVocab('vocab.tingliu');
    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const VocabPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey<String>('vocab.studyStart')), findsOneWidget);
    expect(find.text('2 个待学 · 2 个今天到期'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey<String>('vocab.studyStart')));
    await tester.pumpAndSettle();
    expect(find.byType(VocabPage), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('vocab.session.known')),
        findsOneWidget);
    expect(find.text('壁画'), findsWidgets);

    // 翻面展示释义与例句。
    await tester.tap(find.byKey(const ValueKey<String>('vocab.flipCard')));
    await tester.pumpAndSettle();
    expect(find.text('mural'), findsOneWidget);
    expect(find.text('这条街的壁画很有名。'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('vocab.session.known')));
    await tester.pumpAndSettle();
    expect(learning.boxFor('vocab.bihua'), 1);
    // 一轮进行中的队列是快照：第一个词升到 1 级、不再今天到期，但不会跳卡。
    expect(find.text('停留'), findsWidgets);
    expect(find.text('2 / 2'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('vocab.session.known')));
    await tester.pumpAndSettle();
    expect(learning.boxFor('vocab.tingliu'), 1);
    expect(find.text('这一轮学完了'), findsOneWidget);
    expect(find.textContaining('本轮 2 个词：认识 2 个'), findsOneWidget);
    expect(learning.dueVocabIds, isEmpty);
    expect(learning.learningVocabIds.length, 2);
    expect(learning.studyVocabIds.length, 2);
  });

  testWidgets('学词自评：待学词到 4 级即掌握退出待学/到期队列；再点「还不熟」才退回', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    learning.saveVocab('vocab.bihua');
    for (int i = 0; i < 3; i++) {
      learning.reviewVocab('vocab.bihua', known: true);
    }
    expect(learning.boxFor('vocab.bihua'), 3);
    expect(learning.vocabStatus('vocab.bihua'), VocabStatus.learning);
    // 暂停在 3 级：今天不到期，但仍在待学队列里，可被「开始学词」抽到。
    expect(learning.dueVocabIds, isEmpty);
    expect(learning.learningVocabIds, <String>['vocab.bihua']);

    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const VocabPage(study: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('壁画'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey<String>('vocab.session.known')));
    await tester.pumpAndSettle();

    expect(learning.boxFor('vocab.bihua'), 4);
    expect(learning.vocabStatus('vocab.bihua'), VocabStatus.mastered);
    expect(learning.masteredVocabCount, 1);
    expect(learning.learningVocabIds, isEmpty);
    expect(learning.dueVocabIds, isEmpty);
    expect(learning.dueFor('vocab.bihua'), isNull);
    expect(learning.isSaved('vocab.bihua'), isTrue);
    expect(learning.studyVocabIds, <String>['vocab.bihua']);

    // 从头再学一轮时只回看已掌握词；再点「还不熟」才退回 0 级重新排期。
    await tester
        .tap(find.byKey(const ValueKey<String>('vocab.finishedRestart')));
    await tester.pumpAndSettle();
    expect(find.text('壁画'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey<String>('vocab.session.known')));
    await tester.pumpAndSettle();
    expect(learning.vocabStatus('vocab.bihua'), VocabStatus.mastered);
    expect(learning.dueFor('vocab.bihua'), isNull);

    await tester
        .tap(find.byKey(const ValueKey<String>('vocab.finishedRestart')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('vocab.session.again')));
    await tester.pumpAndSettle();
    expect(learning.boxFor('vocab.bihua'), 0);
    expect(learning.vocabStatus('vocab.bihua'), VocabStatus.learning);
    expect(learning.isDue('vocab.bihua'), isTrue);
  });

  testWidgets('空词库进入学词：不空跑，先引导收词，收完立刻可学', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const VocabPage(study: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('还没有可学的生词'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('vocab.emptyCollect')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('vocab.session.known')),
        findsNothing);
    expect(find.byKey(const ValueKey<String>('vocab.flipCard')), findsNothing);
    expect(learning.studyVocabIds, isEmpty);

    await tester.tap(find.byKey(const ValueKey<String>('vocab.emptyCollect')));
    await tester.pumpAndSettle();
    expect(find.text('收录词语'), findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey<String>('vocab.pick.vocab.bihua')));
    await tester.pump();
    expect(learning.isSaved('vocab.bihua'), isTrue);
    await tester.tap(find.byKey(const ValueKey<String>('vocab.pickerDone')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('vocab.session.known')),
        findsOneWidget);
    expect(find.text('壁画'), findsWidgets);
    expect(learning.studyVocabIds, <String>['vocab.bihua']);
  });

  testWidgets('复习队列为空且词未到期：不拿全量词库凑数，提示并可切到从头学词', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    learning.saveVocab('vocab.bihua');
    learning.reviewVocab('vocab.bihua', known: true);
    expect(learning.dueVocabIds, isEmpty);
    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const VocabPage(review: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('今天没有到期的生词'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('vocab.flipCard')), findsNothing);
    expect(find.text('壁画'), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey<String>('vocab.noDue.startStudy')),
    );
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey<String>('vocab.flipCard')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('vocab.session.known')),
        findsOneWidget);
    expect(find.text('壁画'), findsWidgets);
    expect(learning.boxFor('vocab.bihua'), 1);
  });

  testWidgets('空词库进入复习：同样先引导收词，不进入空复习', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const VocabPage(review: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('还没有可学的生词'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('vocab.emptyCollect')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('vocab.flipCard')), findsNothing);
    expect(
        find.byKey(const ValueKey<String>('vocab.reviewButton')), findsNothing);
  });

  testWidgets('专用入口卡显示待学摘要，空词库时引导先收词，点击打开学词页', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 420,
              child: VocabStudyEntryCard(
                key: ValueKey<String>('home.vocabStudy'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('开始学词'), findsOneWidget);
    expect(find.text('还没有生词，先收录想学的词'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('home.vocabStudy')));
    await tester.pumpAndSettle();
    expect(find.byType(VocabPage), findsOneWidget);
    expect(find.text('还没有可学的生词'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('vocab.emptyCollect')),
        findsOneWidget);
  });

  testWidgets('专用入口卡在有待学词时显示数量，英文界面使用英文文案', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    settings.setLanguage(AppLanguage.en);
    learning.saveVocab('vocab.bihua');
    learning.saveVocab('vocab.tingliu');
    await tester.pumpWidget(
      _wrap(
        settings: settings,
        learning: learning,
        child: const Scaffold(
          body: Center(
            child: SizedBox(
              width: 420,
              child: VocabStudyEntryCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Word study'), findsOneWidget);
    expect(find.text('Start learning words'), findsOneWidget);
    expect(find.text('2 to learn · 2 due today'), findsOneWidget);
    await tester.tap(find.text('Start learning words'));
    await tester.pumpAndSettle();
    expect(find.byType(VocabPage), findsOneWidget);
    expect(find.text('Not yet — practise again'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);
  });
}
