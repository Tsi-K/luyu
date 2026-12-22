import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_port.dart';
import 'package:lvyu/audio/audio_route_observer.dart';
import 'package:lvyu/audio/audio_scope.dart';
import 'package:lvyu/audio/recognizer_port.dart';
import 'package:lvyu/audio/scoring/oral_scorer.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/features/practice/widgets/practice_recorder.dart';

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
    required RecognizerPort recognizer,
    required Widget child,
    FakeSpeechPlayer? player,
  }) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
        recorder: recorder,
        player: player ?? FakeSpeechPlayer(),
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
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 1));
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

  testWidgets('离开页面时兜底停止正在录制的练习录音', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeRecognizer recognizer = FakeRecognizer();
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
    expect(recognizer.listening, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(recorder.current, isNot(RecorderState.recording));
    expect(recognizer.listening, isFalse);
  });

  testWidgets('说完了时若识别仍在启动，启动结果会被取消', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: const <int>[1, 2, 3],
      clipDuration: const Duration(seconds: 2),
    );
    final _DelayedRecognizer recognizer = _DelayedRecognizer();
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
    expect(recognizer.starting, isTrue);

    await tester.tap(find.text('说完了'));
    await tester.pump();
    await tester.pump();
    expect(find.text('听我的'), findsOneWidget);

    recognizer.finishStart();
    await tester.pump();
    await tester.pump();
    expect(recognizer.cancelled, isTrue);
    expect(recognizer.listening, isFalse);
  });

  test('路由切换时停止录音并取消语音识别', () async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeRecognizer recognizer = FakeRecognizer();
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    final AudioRouteObserver observer = AudioRouteObserver(
      player,
      recognizer: recognizer,
      recorder,
    );
    await recorder.start();
    await recognizer.start(onText: (String text, bool isFinal) {});
    expect(recorder.current, RecorderState.recording);
    expect(recognizer.listening, isTrue);

    observer.didPush(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const SizedBox.shrink(),
      ),
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const SizedBox.shrink(),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(recorder.current, isNot(RecorderState.recording));
    expect(recognizer.listening, isFalse);
  });

  testWidgets('练习录音时滚到长列表底部不会停麦克风，滚回后仍能结束并看到文字', (
    WidgetTester tester,
  ) async {
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: const <int>[1, 2, 3],
      clipDuration: const Duration(seconds: 2),
    );
    final FakeRecognizer recognizer = FakeRecognizer(
      transcripts: const <String>['欢迎来到吉隆坡'],
    );
    final ScrollController scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      wrap(
        recorder: recorder,
        recognizer: recognizer,
        child: ListView(
          controller: scroll,
          children: <Widget>[
            const PracticeRecorder(targetSeconds: 10),
            for (int i = 0; i < 40; i++)
              SizedBox(height: 120, child: Center(child: Text('占位 $i'))),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('开始说'));
    await tester.pump();
    await tester.pump();
    expect(recorder.current, RecorderState.recording);

    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    // 录音态的卡片高度与开始前不同：让弹性滚动在高度变化后回弹到新的底部。
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('占位 39'), findsOneWidget);
    expect(recorder.current, RecorderState.recording,
        reason: '滚到底部看文字时不能自动停止录音');

    scroll.jumpTo(0);
    await tester.pump();
    expect(find.text('说完了'), findsOneWidget);
    await tester.tap(find.text('说完了'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(recorder.current, isNot(RecorderState.recording));
    expect(find.text('欢迎来到吉隆坡'), findsOneWidget);
  });

  testWidgets('开始录音会自动停止正在播放或已暂停的示范音', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 2));
    final Future<void> demo = player.speak('示范句');
    await tester.pumpWidget(
      wrap(
        recorder: recorder,
        recognizer: FakeRecognizer(supported: false),
        player: player,
        child: const SingleChildScrollView(
          child: PracticeRecorder(targetSeconds: 10),
        ),
      ),
    );
    await tester.pump();
    expect(player.playing.value, isTrue);
    await player.pause();
    expect(player.paused.value, isTrue);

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
    await demo;
  });
}

/// 启动 Future 一直挂起、由测试手动放行的识别器：模拟“说完了”点得比
/// 识别服务初始化还快的情况。
class _DelayedRecognizer implements RecognizerPort {
  final Completer<bool> _pending = Completer<bool>();
  bool starting = false;
  bool cancelled = false;
  bool _listening = false;

  @override
  bool get supported => true;

  @override
  bool get listening => _listening;

  @override
  Future<bool> probe() async => true;

  @override
  Future<bool> start({
    required void Function(String text, bool isFinal) onText,
  }) async {
    starting = true;
    final bool ok = await _pending.future;
    if (ok) {
      _listening = true;
    }
    return ok;
  }

  void finishStart() => _pending.complete(true);

  @override
  Future<String?> stop() async {
    _listening = false;
    return null;
  }

  @override
  Future<void> cancel() async {
    cancelled = true;
    _listening = false;
  }

  @override
  Future<void> dispose() async {}
}
