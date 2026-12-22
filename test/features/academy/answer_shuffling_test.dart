import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/answer_shuffle.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/router.dart';
import 'package:lvyu/features/academy/academy_catalog.dart';
import 'package:lvyu/features/academy/academy_controller.dart';
import 'package:lvyu/features/academy/academy_models.dart';
import 'package:lvyu/features/academy/academy_review.dart';
import 'package:lvyu/features/academy/academy_widgets.dart';
import 'package:lvyu/features/academy/culture_bridge_page.dart';
import 'package:lvyu/features/academy/culture_catalog.dart';
import 'package:lvyu/features/academy/foundation_catalog.dart';
import 'package:lvyu/features/academy/foundation_pages.dart';
import 'package:lvyu/features/academy/review_page.dart';
import 'package:lvyu/features/academy/roleplay_catalog.dart';
import 'package:lvyu/features/academy/roleplay_pages.dart';
import 'package:lvyu/features/academy/stage_player_page.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"槟城","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Widget _app(AnswerShuffler shuffler) => LvyuApp(
      askProfile: false,
      answerShuffler: shuffler,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    );

Future<void> _pumpApp(WidgetTester tester, AnswerShuffler shuffler) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(430, 1600);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(shuffler));
  await tester.pumpAndSettle();
}

BuildContext _homeContext(WidgetTester tester) =>
    tester.element(find.byType(HomePage, skipOffstage: false));

AcademyController _academy(WidgetTester tester) => _homeContext(tester).academy;

Finder _scrollOf(Type page) => find
    .descendant(of: find.byType(page), matching: find.byType(Scrollable))
    .first;

Future<void> _reveal(WidgetTester tester, Finder target, Type page) async {
  await tester.scrollUntilVisible(
    target,
    240,
    scrollable: _scrollOf(page),
    maxScrolls: 80,
  );
  await tester.pumpAndSettle();
}

Future<void> _tapRevealed(
  WidgetTester tester,
  Finder target,
  Type page,
) async {
  await _reveal(tester, target, page);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

List<String> _optionLabels(WidgetTester tester, Finder parent) {
  return tester
      .widgetList<AcademyOptionCard>(
        find.descendant(of: parent, matching: find.byType(AcademyOptionCard)),
      )
      .map((AcademyOptionCard card) => card.label)
      .toList();
}

List<int> _verticalOrder(WidgetTester tester, String prefix, int count) {
  final List<MapEntry<int, double>> items = <MapEntry<int, double>>[
    for (int i = 0; i < count; i++)
      MapEntry<int, double>(
        i,
        tester.getTopLeft(find.byKey(ValueKey<String>('$prefix$i'))).dy,
      ),
  ]..sort((MapEntry<int, double> a, MapEntry<int, double> b) =>
      a.value.compareTo(b.value));
  return items.map((MapEntry<int, double> entry) => entry.key).toList();
}

List<int> _wrappedOrder(WidgetTester tester, String prefix, int count) {
  final List<MapEntry<int, Offset>> items = <MapEntry<int, Offset>>[
    for (int i = 0; i < count; i++)
      MapEntry<int, Offset>(
        i,
        tester.getTopLeft(find.byKey(ValueKey<String>('$prefix$i'))),
      ),
  ]..sort((MapEntry<int, Offset> a, MapEntry<int, Offset> b) {
      final int byRow = a.value.dy.compareTo(b.value.dy);
      return byRow != 0 ? byRow : a.value.dx.compareTo(b.value.dx);
    });
  return items.map((MapEntry<int, Offset> entry) => entry.key).toList();
}

void main() {
  testWidgets('听辨门：进入、再练、再进入均换位，错对反馈仍映射原选项', (
    WidgetTester tester,
  ) async {
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages.firstWhere(
      (JourneyStage s) => s.id == 'job.pickup.listening',
    );
    const List<int> firstOrder = <int>[1, 2, 0];
    const List<int> retryOrder = <int>[2, 0, 1];
    const List<int> reentryOrder = <int>[0, 2, 1];
    await _pumpApp(
      tester,
      AnswerShuffler.sequence(<List<int>>[
        firstOrder,
        retryOrder,
        reentryOrder,
      ]),
    );
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();

    List<String> expected(List<int> order) =>
        <String>[for (final int i in order) stage.options[i].text];
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(firstOrder));

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('stage.option.1')),
      StagePlayerPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.wrong')), findsOneWidget);
    expect(find.text(stage.options[1].feedback), findsOneWidget);
    final ReviewItem seeded = c.allReviewItems.single;
    expect(
        seeded.options, stage.options.map((StageOption o) => o.text).toList());
    expect(seeded.correctIndex, 0);

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('stage.option.0')),
      StagePlayerPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(find.text(stage.options[0].feedback), findsOneWidget);
    expect(c.starsFor(stage.id), 2);

    await tester.tap(find.text('再练'));
    await tester.pumpAndSettle();
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(retryOrder));
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('stage.option.0')),
      StagePlayerPage,
    );
    expect(c.starsFor(stage.id), 3);

    Navigator.of(tester.element(find.byType(StagePlayerPage))).pop();
    await tester.pumpAndSettle();
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(reentryOrder));
  });

  testWidgets('词汇桥：右列进入/再练均换位，错误提示与成功配对仍按原词义', (
    WidgetTester tester,
  ) async {
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages.firstWhere(
      (JourneyStage s) => s.id == 'job.pickup.vocab',
    );
    await _pumpApp(
      tester,
      AnswerShuffler.sequence(<List<int>>[
        <int>[2, 0, 3, 1],
        <int>[3, 1, 0, 2],
      ]),
    );
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();

    expect(_verticalOrder(tester, 'vocab.right.', 4), <int>[2, 0, 3, 1]);
    expect(_verticalOrder(tester, 'vocab.left.', 4), <int>[0, 1, 2, 3]);

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('vocab.left.0')),
      StagePlayerPage,
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('vocab.right.1')),
      StagePlayerPage,
    );
    expect(
      find.text('「接机牌」和「${stage.pairs[1].en}」不是一对，再想想。'),
      findsOneWidget,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.wrong')), findsOneWidget);
    expect(c.allReviewItems.single.id, '${stage.id}:vocab:接机牌');
    expect(c.allReviewItems.single.correctIndex, 0);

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
    expect(c.starsFor(stage.id), 2);
    expect(find.textContaining('全部配对成功'), findsOneWidget);

    await tester.tap(find.text('再练'));
    await tester.pumpAndSettle();
    expect(_verticalOrder(tester, 'vocab.right.', 4), <int>[3, 1, 0, 2]);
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
  });

  testWidgets('角色对话：回应进入/再练/再进入均换位，反馈不串位', (
    WidgetTester tester,
  ) async {
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages.firstWhere(
      (JourneyStage s) => s.id == 'job.pickup.dialogue',
    );
    const List<List<int>> orders = <List<int>>[
      <int>[1, 2, 0],
      <int>[2, 0, 1],
      <int>[0, 2, 1],
    ];
    await _pumpApp(tester, AnswerShuffler.sequence(orders));
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    final DialogueBeat beat = stage.beats.first;
    List<String> expected(List<int> order) =>
        <String>[for (final int i in order) beat.replies[i].text];

    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(orders[0]));

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.0.reply.1')),
      StagePlayerPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.wrong')), findsOneWidget);
    expect(find.text(beat.replies[1].feedback), findsOneWidget);
    expect(c.allReviewItems.single.correctIndex, 0);

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.0.reply.0')),
      StagePlayerPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(find.text(beat.replies[0].feedback), findsOneWidget);
    expect(c.starsFor(stage.id), 2);

    await tester.tap(find.text('再练'));
    await tester.pumpAndSettle();
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(orders[1]));
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.0.reply.0')),
      StagePlayerPage,
    );
    expect(c.starsFor(stage.id), 3);

    Navigator.of(tester.element(find.byType(StagePlayerPage))).pop();
    await tester.pumpAndSettle();
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(orders[2]));
  });

  testWidgets('Boss 关：两轮回应分别换位，再练重新洗牌且反馈跟随原回应', (
    WidgetTester tester,
  ) async {
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages.firstWhere(
      (JourneyStage s) => s.id == 'job.pickup.boss',
    );
    const List<List<int>> orders = <List<int>>[
      <int>[1, 2, 0],
      <int>[2, 1, 0],
      <int>[2, 0, 1],
      <int>[0, 2, 1],
    ];
    await _pumpApp(tester, AnswerShuffler.sequence(orders));
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    List<String> expected(int beat, List<int> order) => <String>[
          for (final int i in order) stage.beats[beat].replies[i].text,
        ];

    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(0, orders[0]));

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.0.reply.2')),
      StagePlayerPage,
    );
    expect(find.text(stage.beats[0].replies[2].feedback), findsOneWidget);
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.0.reply.0')),
      StagePlayerPage,
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.next')),
      StagePlayerPage,
    );
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(1, orders[1]));

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.1.reply.2')),
      StagePlayerPage,
    );
    expect(find.text(stage.beats[1].replies[2].feedback), findsOneWidget);
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.1.reply.0')),
      StagePlayerPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(find.text(stage.beats[1].replies[0].feedback), findsOneWidget);
    expect(c.starsFor(stage.id), 1);

    await tester.tap(find.text('再练'));
    await tester.pumpAndSettle();
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(0, orders[2]));
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.0.reply.0')),
      StagePlayerPage,
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('beat.next')),
      StagePlayerPage,
    );
    expect(_optionLabels(tester, find.byType(StagePlayerPage)),
        expected(1, orders[3]));
  });

  testWidgets('文化桥：固定注入顺序下选项换位，错/对反馈仍取原选项', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, AnswerShuffler.fixed(<int>[1, 2, 0]));
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    final CultureCase item = kCultureCases.first;
    Routes.openCultureBridge(home);
    await tester.pumpAndSettle();
    final Finder card = find.byKey(ValueKey<String>('culture.case.${item.id}'));
    expect(
      _optionLabels(tester, card),
      <String>[
        item.options[1].text,
        item.options[2].text,
        item.options[0].text
      ],
    );

    await _tapRevealed(
      tester,
      find.byKey(ValueKey<String>('culture.option.${item.id}.1')),
      CultureBridgePage,
    );
    expect(find.text(item.options[1].feedback), findsOneWidget);
    final ReviewItem seeded = c.allReviewItems.single;
    expect(
        seeded.options, item.options.map((StageOption o) => o.text).toList());
    expect(seeded.correctIndex, 0);
    expect(c.cultureSolved(item.id), isFalse);

    await _tapRevealed(
      tester,
      find.byKey(ValueKey<String>('culture.option.${item.id}.0')),
      CultureBridgePage,
    );
    expect(find.text(item.options[0].feedback), findsOneWidget);
    expect(find.textContaining('记住：'), findsOneWidget);
    expect(c.cultureSolved(item.id), isTrue);
  });

  testWidgets('文化桥：重新进入后同一题卡使用新的选项位置', (
    WidgetTester tester,
  ) async {
    final CultureCase item = kCultureCases.first;
    final List<String> original =
        item.options.map((StageOption o) => o.text).toList();
    await _pumpApp(tester, AnswerShuffler.seeded(53));
    final BuildContext home = _homeContext(tester);
    final Finder card = find.byKey(ValueKey<String>('culture.case.${item.id}'));

    Routes.openCultureBridge(home);
    await tester.pumpAndSettle();
    final List<String> first = _optionLabels(tester, card);
    expect(first, isNot(original), reason: '固定种子也应实际打乱');

    Navigator.of(tester.element(find.byType(CultureBridgePage))).pop();
    await tester.pumpAndSettle();
    Routes.openCultureBridge(home);
    await tester.pumpAndSettle();
    final List<String> second = _optionLabels(tester, card);
    expect(second, isNot(first));
    expect(second.toSet(), original.toSet());
  });

  testWidgets('游客角色扮演：每轮回应换位，答错反馈与再演换位都按原回应映射', (
    WidgetTester tester,
  ) async {
    final RolePlayMission mission = kRolePlayMissions.first;
    const List<List<int>> first = <List<int>>[
      <int>[1, 2, 0],
      <int>[2, 0, 1],
      <int>[0, 2, 1],
    ];
    const List<List<int>> retry = <List<int>>[
      <int>[2, 0, 1],
      <int>[0, 2, 1],
      <int>[1, 0, 2],
    ];
    await _pumpApp(
      tester,
      AnswerShuffler.sequence(<List<int>>[...first, ...retry]),
    );
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    List<String> expected(int round, List<int> order) => <String>[
          for (final int i in order) mission.rounds[round].replies[i].text,
        ];

    Routes.openRolePlay(home);
    await tester.pumpAndSettle();
    await _tapRevealed(
      tester,
      find.byKey(ValueKey<String>('roleplay.mission.${mission.id}')),
      RolePlayPage,
    );
    expect(_optionLabels(tester, find.byType(RolePlayMissionPage)),
        expected(0, first[0]));

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('roleplay.reply.0.1')),
      RolePlayMissionPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.wrong')), findsOneWidget);
    expect(find.text(mission.rounds[0].replies[1].feedback), findsOneWidget);
    expect(
      find.text('本轮反馈 · ${mission.rounds[0].replies[1].total}/10'),
      findsOneWidget,
    );
    expect(c.allReviewItems.single.correctIndex, 0);

    for (int round = 0; round < mission.rounds.length; round++) {
      if (round > 0) {
        expect(_optionLabels(tester, find.byType(RolePlayMissionPage)),
            expected(round, first[round]));
        await _tapRevealed(
          tester,
          find.byKey(ValueKey<String>('roleplay.reply.$round.0')),
          RolePlayMissionPage,
        );
        expect(find.text(mission.rounds[round].replies[0].feedback),
            findsOneWidget);
      }
      await _tapRevealed(
        tester,
        find.byKey(const ValueKey<String>('roleplay.next')),
        RolePlayMissionPage,
      );
    }
    expect(
        find.byKey(const ValueKey<String>('roleplay.result')), findsOneWidget);

    await _tapRevealed(tester, find.text('再演一次'), RolePlayMissionPage);
    expect(_optionLabels(tester, find.byType(RolePlayMissionPage)),
        expected(0, retry[0]));
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('roleplay.reply.0.0')),
      RolePlayMissionPage,
    );
    expect(find.text(mission.rounds[0].replies[0].feedback), findsOneWidget);
  });

  testWidgets('启蒙营：选择题进入/再进入换位，答错和答对解释仍取原选项', (
    WidgetTester tester,
  ) async {
    final FoundationLesson lesson = kFoundationLessons.first;
    final FoundationStep choiceStep = lesson.steps[1];
    expect(choiceStep.kind, FoundationStepKind.choice);
    await _pumpApp(
      tester,
      AnswerShuffler.sequence(<List<int>>[
        <int>[1, 2, 0],
        <int>[2, 0, 1],
      ]),
    );
    final BuildContext home = _homeContext(tester);

    Future<List<String>> openAndAdvance() async {
      Routes.openFoundation(home, lesson: lesson);
      await tester.pumpAndSettle();
      await _tapRevealed(
        tester,
        find.byKey(const ValueKey<String>('foundation.next')),
        FoundationLessonPage,
      );
      return _optionLabels(tester, find.byType(FoundationLessonPage));
    }

    expect(
      await openAndAdvance(),
      <String>[
        choiceStep.options[1].text,
        choiceStep.options[2].text,
        choiceStep.options[0].text,
      ],
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('foundation.option.1')),
      FoundationLessonPage,
    );
    expect(find.text(choiceStep.options[1].feedback), findsOneWidget);
    expect(find.text('再听一听、想一想'), findsOneWidget);
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('foundation.option.0')),
      FoundationLessonPage,
    );
    expect(find.text(choiceStep.options[0].feedback), findsOneWidget);
    expect(find.text('答对了！'), findsOneWidget);

    Navigator.of(tester.element(find.byType(FoundationLessonPage))).pop();
    await tester.pumpAndSettle();
    expect(
      await openAndAdvance(),
      <String>[
        choiceStep.options[2].text,
        choiceStep.options[0].text,
        choiceStep.options[1].text,
      ],
    );
  });

  testWidgets('错题回炉：情景选择题再回炉一轮换位，正确/错误反馈仍按原索引', (
    WidgetTester tester,
  ) async {
    final CultureCase culture = kCultureCases.first;
    await _pumpApp(
      tester,
      AnswerShuffler.sequence(<List<int>>[
        <int>[1, 2, 0],
        <int>[2, 0, 1],
      ]),
    );
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    final ReviewItem item = c.recordMistake(
      seedFromCulture(c: culture, now: c.now),
      at: c.now,
    );
    Routes.openReview(home);
    await tester.pumpAndSettle();
    await _tapRevealed(tester, find.text('提前回炉全部错题'), ReviewPage);
    final Finder card = find.byKey(ValueKey<String>('review.card.${item.id}'));
    expect(
      _optionLabels(tester, card),
      <String>[
        item.options[1],
        item.options[2],
        item.options[0],
      ],
    );

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('review.option.1')),
      ReviewPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.wrong')), findsOneWidget);
    expect(find.text(item.explanation), findsOneWidget);
    expect(c.reviewById(item.id)!.lapses, 2);
    expect(c.reviewById(item.id)!.step, 0);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('review.option.0')),
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('review.option.1')),
        matching: find.byIcon(Icons.cancel_rounded),
      ),
      findsOneWidget,
    );

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('review.next')),
      ReviewPage,
    );
    await _tapRevealed(tester, find.text('再回炉一轮'), ReviewPage);
    expect(
      _optionLabels(tester, card),
      <String>[
        item.options[2],
        item.options[0],
        item.options[1],
      ],
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('review.option.0')),
      ReviewPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(c.reviewById(item.id)!.step, 1);
    expect(find.textContaining('下次复习在'), findsOneWidget);
    expect(find.text(item.explanation), findsOneWidget);
  });

  testWidgets('错题回炉：听音选句进入/再回炉均换位，目标句与解析不被位置影响', (
    WidgetTester tester,
  ) async {
    final JourneyNode node = kJobNodes[2];
    final JourneyStage speakingStage = node.stages.firstWhere(
      (JourneyStage s) => s.kind == JourneyStageKind.speaking,
    );
    await _pumpApp(
      tester,
      AnswerShuffler.sequence(<List<int>>[
        <int>[1, 0, 2],
        <int>[2, 1, 0],
      ]),
    );
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    final ReviewItem item = c.recordMistake(
      seedFromSpeaking(node: node, stage: speakingStage, now: c.now),
      at: c.now,
    );
    expect(item.format, ReviewFormat.listeningMeaning);
    expect(item.options[item.correctIndex], item.answer);
    final int wrongOriginal = item.correctIndex == 1 ? 0 : 1;
    Routes.openReview(home);
    await tester.pumpAndSettle();
    await _tapRevealed(tester, find.text('提前回炉全部错题'), ReviewPage);
    final Finder card = find.byKey(ValueKey<String>('review.card.${item.id}'));
    expect(
      _optionLabels(tester, card),
      <String>[item.options[1], item.options[0], item.options[2]],
    );

    await _tapRevealed(
      tester,
      find.byKey(ValueKey<String>('review.option.$wrongOriginal')),
      ReviewPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.wrong')), findsOneWidget);
    expect(find.text('正确答案：${item.answer}'), findsOneWidget);
    expect(c.reviewById(item.id)!.step, 0);

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('review.next')),
      ReviewPage,
    );
    await _tapRevealed(tester, find.text('再回炉一轮'), ReviewPage);
    expect(
      _optionLabels(tester, card),
      <String>[item.options[2], item.options[1], item.options[0]],
    );
    await _tapRevealed(
      tester,
      find.byKey(ValueKey<String>('review.option.${item.correctIndex}')),
      ReviewPage,
    );
    expect(
        find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(c.reviewById(item.id)!.step, 1);
    expect(find.text(item.explanation), findsOneWidget);
  });

  testWidgets('句型拼图：词块进入/再练换位，按原索引提交仍判定正确', (
    WidgetTester tester,
  ) async {
    final JourneyNode node = nodeById('job.pickup')!;
    final JourneyStage stage = node.stages.firstWhere(
      (JourneyStage s) => s.kind == JourneyStageKind.sentence,
    );
    const List<int> firstOrder = <int>[4, 0, 2, 3, 1];
    const List<int> retryOrder = <int>[0, 3, 4, 1, 2];
    await _pumpApp(
      tester,
      AnswerShuffler.sequence(<List<int>>[firstOrder, retryOrder]),
    );
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    Routes.openStage(home, node, stage);
    await tester.pumpAndSettle();
    expect(
      _wrappedOrder(tester, 'sentence.token.', stage.chunks.length),
      firstOrder,
    );

    for (int i = 0; i < stage.chunks.length; i++) {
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
    expect(find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(c.starsFor(stage.id), 3);

    await tester.tap(find.text('再练'));
    await tester.pumpAndSettle();
    expect(
      _wrappedOrder(tester, 'sentence.token.', stage.chunks.length),
      retryOrder,
    );
    for (int i = 0; i < stage.chunks.length; i++) {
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
    expect(find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(find.text(stage.answer), findsOneWidget);
  });

  testWidgets('错题回炉：句子重排再回炉换位，词块顺序仍按原索引核对', (
    WidgetTester tester,
  ) async {
    final JourneyNode node = kJobNodes.first;
    final JourneyStage stage = node.stages.firstWhere(
      (JourneyStage s) => s.kind == JourneyStageKind.sentence,
    );
    const List<int> firstOrder = <int>[4, 0, 2, 3, 1];
    const List<int> retryOrder = <int>[0, 3, 4, 1, 2];
    await _pumpApp(
      tester,
      AnswerShuffler.sequence(<List<int>>[firstOrder, retryOrder]),
    );
    final BuildContext home = _homeContext(tester);
    final AcademyController c = _academy(tester);
    final ReviewItem item = c.recordMistake(
      seedFromSentence(node: node, stage: stage, now: c.now),
      at: c.now,
    );
    Routes.openReview(home);
    await tester.pumpAndSettle();
    await _tapRevealed(tester, find.text('提前回炉全部错题'), ReviewPage);
    expect(
      _wrappedOrder(tester, 'review.token.', item.chunks.length),
      firstOrder,
    );

    // 按打乱后的展示顺序提交，仍应判错并计入一次遗忘。
    for (final int originalIndex in firstOrder) {
      await _tapRevealed(
        tester,
        find.byKey(ValueKey<String>('review.token.$originalIndex')),
        ReviewPage,
      );
    }
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('review.submitOrder')),
      ReviewPage,
    );
    expect(find.byKey(const ValueKey<String>('feedback.wrong')), findsOneWidget);
    expect(c.reviewById(item.id)!.lapses, 2);
    expect(c.reviewById(item.id)!.step, 0);

    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('review.next')),
      ReviewPage,
    );
    await _tapRevealed(tester, find.text('再回炉一轮'), ReviewPage);
    expect(
      _wrappedOrder(tester, 'review.token.', item.chunks.length),
      retryOrder,
    );
    for (int i = 0; i < item.chunks.length; i++) {
      await _tapRevealed(
        tester,
        find.byKey(ValueKey<String>('review.token.$i')),
        ReviewPage,
      );
    }
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('review.submitOrder')),
      ReviewPage,
    );
    expect(find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(find.text(item.answer), findsOneWidget);
    expect(c.reviewById(item.id)!.step, 1);
  });

  testWidgets('启蒙营：数字课的拼句词块进入时乱序，按原索引仍可拼对', (
    WidgetTester tester,
  ) async {
    final FoundationLesson lesson = kFoundationLessons.firstWhere(
      (FoundationLesson l) => l.id == 'foundation.numbers',
    );
    final FoundationStep choiceStep = lesson.steps[1];
    final FoundationStep orderStep = lesson.steps[2];
    expect(choiceStep.kind, FoundationStepKind.choice);
    expect(orderStep.kind, FoundationStepKind.order);
    const List<int> choiceOrder = <int>[1, 2, 0];
    const List<int> bankOrder = <int>[2, 3, 0, 1];
    await _pumpApp(
      tester,
      AnswerShuffler.sequence(<List<int>>[choiceOrder, bankOrder]),
    );
    final BuildContext home = _homeContext(tester);
    Routes.openFoundation(home, lesson: lesson);
    await tester.pumpAndSettle();
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('foundation.next')),
      FoundationLessonPage,
    );
    expect(
      _optionLabels(tester, find.byType(FoundationLessonPage)),
      <String>[
        for (final int i in choiceOrder) choiceStep.options[i].text,
      ],
    );
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('foundation.option.0')),
      FoundationLessonPage,
    );
    expect(find.text(choiceStep.options[0].feedback), findsOneWidget);
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('foundation.next')),
      FoundationLessonPage,
    );
    expect(
      _wrappedOrder(tester, 'foundation.token.', orderStep.chunks.length),
      bankOrder,
    );
    for (int i = 0; i < orderStep.chunks.length; i++) {
      await _tapRevealed(
        tester,
        find.byKey(ValueKey<String>('foundation.token.$i')),
        FoundationLessonPage,
      );
    }
    await _tapRevealed(
      tester,
      find.byKey(const ValueKey<String>('foundation.submitOrder')),
      FoundationLessonPage,
    );
    expect(find.byKey(const ValueKey<String>('feedback.correct')), findsOneWidget);
    expect(find.text(orderStep.answer), findsOneWidget);
  });
}
