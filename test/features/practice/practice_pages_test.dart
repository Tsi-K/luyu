import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_port.dart';
import 'package:lvyu/audio/audio_scope.dart';
import 'package:lvyu/audio/scoring/oral_scorer.dart';
import 'package:lvyu/audio/scoring/score_status.dart';
import 'package:lvyu/audio/scoring/speech_energy.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_scope.dart';
import 'package:lvyu/content/content_validator.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/features/practice/guide_practice_page.dart';
import 'package:lvyu/features/practice/itinerary_page.dart';
import 'package:lvyu/features/practice/random_qa_page.dart';
import 'package:lvyu/design/widgets/timer_ring.dart';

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

  Widget page(
    Widget child, {
    required ContentBundle bundle,
    FakeRecorder? recorder,
    FakeClipRecognizer? recognizer,
    FakeSpeechPlayer? player,
  }) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
        recognizer: recognizer ?? FakeRecognizer(supported: false),
        recorder: recorder ?? FakeRecorder(),
        player: player ?? FakeSpeechPlayer(),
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

  testWidgets('随机问答示范音可暂停继续，开始说时自动停掉示范音', (
    WidgetTester tester,
  ) async {
    final ContentBundle bundle = buildBundle(
      tasks: <OralTask>[oralTask('qa.001')],
    );
    final FakeRecorder recorder = FakeRecorder();
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 2));
    await tester.pumpWidget(page(
      const RandomQaPage(),
      bundle: bundle,
      recorder: recorder,
      player: player,
    ));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey<String>('randomQa.listen')));
    await tester.pump();
    expect(player.playing.value, isTrue);
    expect(find.byTooltip('暂停'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('randomQa.listen')));
    await tester.pump();
    expect(player.paused.value, isTrue);
    expect(find.byTooltip('继续播放'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('randomQa.listen')));
    await tester.pump();
    expect(player.resumeCalls, 1);
    expect(player.playing.value, isTrue);

    await tester.tap(find.text('开始说'));
    await tester.pump();
    await tester.pump();
    expect(recorder.current, RecorderState.recording);
    expect(player.playing.value, isFalse);
    expect(player.paused.value, isFalse);
    expect(player.stopCalls, greaterThanOrEqualTo(1));

    await tester.tap(find.text('说完了'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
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

  testWidgets('讲解练习逐句示范音可暂停与继续，不重新开始另一段', (
    WidgetTester tester,
  ) async {
    final ContentBundle bundle = buildBundle(
      tasks: <OralTask>[
        oralTask(
          'gp.klcc',
          type: 'guidePractice',
          promptZh: '景点讲解：双峰塔',
        ),
      ],
    );
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 2));
    await tester.pumpWidget(page(
      const GuidePracticePage(),
      bundle: bundle,
      player: player,
    ));
    await tester.pump();

    final Finder sentence = find.text('双峰塔高四百五十二米。');
    await tester.scrollUntilVisible(
      sentence,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(sentence);
    await tester.pump();
    expect(player.playing.value, isTrue);
    expect(player.spoken, <String>['双峰塔高四百五十二米。']);
    expect(find.byTooltip('暂停'), findsOneWidget);

    await tester.tap(sentence);
    await tester.pump();
    expect(player.paused.value, isTrue);
    expect(find.byTooltip('继续播放'), findsOneWidget);
    await tester.tap(sentence);
    await tester.pump();
    expect(player.resumeCalls, 1);
    expect(player.spoken, hasLength(1),
        reason: '继续示范音不能重新调用语音合成');

    await player.stop();
    await tester.pump();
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

  testWidgets('讲解练习：录音后接入同类评分并保存，可解释维度可见',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const String sample = '国油双峰塔是吉隆坡的标志，高度452米，是世界最高的双塔楼。';
    final OralTask task = oralTask(
      'gp.klcc',
      type: 'guidePractice',
      promptZh: '景点讲解：双峰塔',
      sampleAnswer: sample,
      mustInclude: const <String>['标志', '452米', '世界最高双塔楼'],
    );
    final ContentBundle bundle = buildBundle(tasks: <OralTask>[task]);
    final Uint8List wavBytes = _toneWav(2.0);
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: wavBytes,
      clipDuration: const Duration(seconds: 2),
    );
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      reply: '国油双峰塔是吉隆坡的标志高度四百五十二米是世界最高的双塔楼',
    );
    await tester.pumpWidget(page(
      const GuidePracticePage(),
      bundle: bundle,
      recorder: recorder,
      recognizer: recognizer,
    ));
    await tester.pump();

    final Finder start = find.text('开始说');
    await tester.scrollUntilVisible(start, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(start);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('说完了'));
    await tester.pumpAndSettle();

    final OralScore expected = OralScorer.score(
      wavBytes: wavBytes,
      task: task,
      transcript: '国油双峰塔是吉隆坡的标志高度四百五十二米是世界最高的双塔楼',
    )!;
    expect(expected.status, ScoreStatus.scored);
    expect(expected.isScored, isTrue);
    expect(expected.content, greaterThanOrEqualTo(95));
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsOneWidget);
    expect(find.textContaining('讲解练习 · 本机参考分'), findsOneWidget);
    expect(find.textContaining('内容对齐'), findsWidgets);
    expect(find.textContaining('要点覆盖'), findsWidgets);
    expect(find.textContaining('流利节奏'), findsWidgets);
    expect(find.textContaining('声学表现'), findsNothing);
    expect(find.textContaining('DTW'), findsNothing);
    expect(learning.bestScoreFor('gp.klcc'), expected.overall);
    expect(find.text('听我的'), findsOneWidget);

    final Finder save = find.text('标记为已练');
    await tester.scrollUntilVisible(save, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(save);
    await tester.pump();
    expect(learning.isPractised('gp.klcc'), isTrue);
    expect(learning.selfScoreFor('gp.klcc'), expected.outOf(task.rubric.maxScore));
  });

  testWidgets('讲解练习：模型未下载时仍可录音回放，本次不出分且不保存伪低分',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final OralTask task = oralTask(
      'gp.klcc',
      type: 'guidePractice',
      promptZh: '景点讲解：双峰塔',
    );
    final ContentBundle bundle = buildBundle(tasks: <OralTask>[task]);
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: _toneWav(2.0),
      clipDuration: const Duration(seconds: 2),
    );
    final FakeClipRecognizer recognizer =
        FakeClipRecognizer(installed: const <String>[]);
    await tester.pumpWidget(page(
      const GuidePracticePage(),
      bundle: bundle,
      recorder: recorder,
      recognizer: recognizer,
    ));
    await tester.pump();

    final Finder start = find.text('开始说');
    await tester.scrollUntilVisible(start, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(start);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('说完了'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('score.unscoredCard')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('讲解练习 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('没有可用的识别文字，无法核对内容与要点'), findsOneWidget);
    expect(find.text('开启识别或下载离线模型后再测'), findsOneWidget);
    expect(find.textContaining('仅声音估算'), findsNothing);
    expect(find.textContaining('声学表现'), findsNothing);
    expect(find.textContaining('可信度'), findsNothing);
    expect(find.textContaining('还没有下载识别模型'), findsOneWidget);
    expect(find.text('听我的'), findsOneWidget);
    expect(learning.bestScoreFor('gp.klcc'), isNull);
    expect(learning.isPractised('gp.klcc'), isFalse);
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

Uint8List _toneWav(double seconds) {
  final int n = (seconds * SpeechEnergy.sampleRate).round();
  final ByteData data = ByteData(44 + n * 2);
  void str(int o, String s) {
    for (int i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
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
    final double v =
        0.2 * math.sin(2 * math.pi * 220 * i / SpeechEnergy.sampleRate);
    data.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
