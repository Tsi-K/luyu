import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/audio_fake.dart';
import 'package:luyu/audio/audio_scope.dart';
import 'package:luyu/content/content_models.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/content/content_scope.dart';
import 'package:luyu/content/content_validator.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/features/practice/guide_practice_page.dart';
import 'package:luyu/features/practice/itinerary_page.dart';
import 'package:luyu/features/practice/random_qa_page.dart';
import 'package:luyu/design/widgets/timer_ring.dart';

import '../../support/harness.dart';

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

  Widget page(Widget child, {required ContentBundle bundle}) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
        recognizer: FakeRecognizer(supported: false),
        recorder: FakeRecorder(),
        player: FakeSpeechPlayer(),
        child: ContentScope(
          result: ContentLoadResult(
            bundle: bundle,
            issues: const <ContentIssue>[],
          ),
          child: MaterialApp(home: child),
        ),
      ),
    );
  }

  testWidgets('随机问答：计时、结束、标记已练', (WidgetTester tester) async {
    final ContentBundle bundle = buildBundle(
      tasks: <OralTask>[oralTask('qa.001')],
    );

    await tester.pumpWidget(page(const RandomQaPage(), bundle: bundle));
    await tester.pump();

    expect(find.text('请问您几位？'), findsOneWidget);
    expect(find.text('第 1 题 / 共 1 题'), findsOneWidget);

    await tester.tap(find.text('开始说'));
    await tester.pump();
    expect(find.byType(TimerRing), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('说完了'));
    await tester.pump();

    expect(find.text('用时 2 秒'), findsOneWidget);
    expect(learning.recordedSeconds, 2);

    await tester.scrollUntilVisible(find.text('下一题'), 400);
    await tester.tap(find.text('下一题'));
    await tester.pump();

    expect(learning.isPractised('qa.001'), isTrue);
  });

  testWidgets('讲解练习：讲解稿按句展开', (WidgetTester tester) async {
    final ContentBundle bundle = buildBundle(
      tasks: <OralTask>[
        oralTask(
          'gp.klcc',
          type: 'guidePractice',
          promptZh: '景点讲解：双峰塔',
        ),
      ],
    );

    await tester.pumpWidget(page(const GuidePracticePage(), bundle: bundle));
    await tester.pump();

    expect(find.text('景点讲解：双峰塔'), findsOneWidget);
    expect(find.textContaining('参考约'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('双峰塔高四百五十二米。'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('双峰塔高四百五十二米。'), findsOneWidget);
  });

  testWidgets('行程规划：从画像拼出行程骨架', (WidgetTester tester) async {
    final ContentBundle bundle = buildBundle(
      tasks: <OralTask>[
        oralTask(
          'itin.a',
          type: 'itinerary',
          promptZh: '两位客人，吉隆坡出发玩三天。',
          constr: const ProfileConstraints(
            days: 3,
            pax: 2,
            startCity: '吉隆坡',
            interests: <String>['美食'],
            budget: '中等',
          ),
        ),
      ],
    );

    await tester.pumpWidget(page(const ItineraryPage(), bundle: bundle));
    await tester.pump();

    expect(find.text('第 1 天 · 吉隆坡 接机，美食'), findsOneWidget);
    expect(find.text('第 3 天 · 自由活动，送机'), findsOneWidget);
    expect(find.textContaining('预算 · 中等'), findsOneWidget);
  });

  test('练习统计：已练 / 自评 / 录音秒数可累积、可清空', () {
    learning.markPractised('qa.001', selfScore: 5);
    learning.addRecordedSeconds(12);
    learning.addRecordedSeconds(0);

    expect(learning.practisedCount, 1);
    expect(learning.isPractised('qa.001'), isTrue);
    expect(learning.selfScoreFor('qa.001'), 5);
    expect(learning.recordedSeconds, 12);

    learning.resetAll();
    expect(learning.practisedCount, 0);
    expect(learning.recordedSeconds, 0);
    expect(learning.selfScoreFor('qa.001'), isNull);
  });
}
