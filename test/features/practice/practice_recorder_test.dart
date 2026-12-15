import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/audio_fake.dart';
import 'package:luyu/audio/audio_port.dart';
import 'package:luyu/audio/audio_route_observer.dart';
import 'package:luyu/audio/audio_scope.dart';
import 'package:luyu/audio/scoring/oral_scorer.dart';
import 'package:luyu/content/content_models.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/features/practice/widgets/practice_recorder.dart';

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

  Widget wrap({
    required FakeRecorder recorder,
    required FakeRecognizer recognizer,
    required Widget child,
  }) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
        recorder: recorder,
        player: FakeSpeechPlayer(),
        recognizer: recognizer,
        child: MaterialApp(home: Scaffold(body: child)),
      ),
    );
  }

  test('参考时长按示例答案字数估算，没有答案时退回目标秒数', () {
    final OralTask withAnswer = oralTask(
      'qa.001',
      sampleAnswer: '十四个字左右的示例答案文本',
      draft: false,
    );
    final OralTask noAnswer = oralTask(
      'qa.002',
      sampleAnswer: '',
    );

    expect(OralScorer.expectedSeconds(withAnswer), 10);
    expect(OralScorer.expectedSeconds(noAnswer), 60);

    final OralTask guideTask = oralTask(
      'gp.test',
      type: 'guidePractice',
      sampleAnswer: '双峰塔高四百五十二米，是吉隆坡最有名的地标。',
      draft: false,
    );
    expect(OralScorer.expectedSeconds(guideTask), 45);

    final OralTask itineraryTask = oralTask(
      'itin.test',
      type: 'itinerary',
      sampleAnswer: '第一天上午去双峰塔，下午逛独立广场，晚上吃肉骨茶。',
      draft: false,
    );
    expect(OralScorer.expectedSeconds(itineraryTask), 90);

    final OralTask slowLong = oralTask(
      'qa.long',
      sampleAnswer: '请问去独立广场怎么走？我们想走路过去，大概要多久？您能在地图上指给我们看吗？',
      draft: false,
    );
    expect(OralScorer.expectedSeconds(slowLong), greaterThanOrEqualTo(10));
  });

  testWidgets('练习录音条：录音→识别文字→回放→再录一次', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: const <int>[1, 2, 3],
      clipDuration: const Duration(seconds: 2),
    );
    final FakeRecognizer recognizer = FakeRecognizer(
      transcripts: const <String>['欢迎来到吉隆坡'],
    );
    await tester.pumpWidget(
      wrap(
        recorder: recorder,
        recognizer: recognizer,
        child: const SingleChildScrollView(
          child: PracticeRecorder(targetSeconds: 10),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('开始说'));
    await tester.pump();
    await tester.pump();
    expect(recorder.current, RecorderState.recording);
    expect(find.text('欢迎来到吉隆坡'), findsOneWidget);
    expect(find.text('说完了'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('说完了'));
    await tester.pump();
    await tester.pump();

    expect(learning.recordedSeconds, 2);
    expect(find.text('听我的'), findsOneWidget);
    expect(find.text('用时 2 秒'), findsOneWidget);
    expect(find.text('欢迎来到吉隆坡'), findsOneWidget);

    await tester.tap(find.text('听我的'));
    await tester.pump();
    expect(recorder.current, RecorderState.playing);
    expect(find.text('停止播放'), findsOneWidget);

    await tester.tap(find.text('停止播放'));
    await tester.pump();
    expect(recorder.current, RecorderState.recorded);

    await tester.tap(find.text('再录一次'));
    await tester.pump();
    await tester.pump();
    expect(recorder.current, RecorderState.recording);
    expect(find.text('说完了'), findsOneWidget);
    await tester.tap(find.text('说完了'));
    await tester.pump();
    await tester.pump();
  });

  testWidgets('没有识别能力时仍可录音回放并提示不可用', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeRecognizer recognizer = FakeRecognizer(supported: false);
    await tester.pumpWidget(
      wrap(
        recorder: recorder,
        recognizer: recognizer,
        child: const SingleChildScrollView(
          child: PracticeRecorder(targetSeconds: 10),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('开始说'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('本机语音识别不可用'), findsOneWidget);

    await tester.tap(find.text('说完了'));
    await tester.pump();
    await tester.pump();
    expect(find.text('听我的'), findsOneWidget);
  });

  test('路由切换时停掉正在播放的声音与录音回放', () async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeSpeechPlayer player = FakeSpeechPlayer(delay: const Duration(seconds: 1));
    final AudioRouteObserver observer = AudioRouteObserver(player, recorder);

    unawaited(player.speak('测试'));
    await Future<void>.delayed(Duration.zero);
    expect(player.playing.value, isTrue);
    observer.didPush(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const SizedBox.shrink(),
      ),
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const SizedBox.shrink(),
      ),
    );
    expect(player.wasStopped, isTrue);
    expect(player.playing.value, isFalse);
  });
}
