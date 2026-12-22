import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_port.dart';
import 'package:lvyu/audio/audio_scope.dart';
import 'package:lvyu/audio/recognizer_port.dart';
import 'package:lvyu/audio/scoring/oral_scorer.dart';
import 'package:lvyu/audio/scoring/score_status.dart';
import 'package:lvyu/audio/scoring/speech_energy.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_scope.dart';
import 'package:lvyu/content/content_validator.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/features/oral/oral_task_page.dart';

import '../../support/harness.dart';

Float32List _tone(double seconds, double hz, {double amp = 0.2}) {
  final int n = (seconds * SpeechEnergy.sampleRate).round();
  final Float32List out = Float32List(n);
  for (int i = 0; i < n; i++) {
    out[i] = amp * math.sin(2 * math.pi * hz * i / SpeechEnergy.sampleRate);
  }
  return out;
}

Uint8List _wav(Float32List samples) {
  final ByteData data = ByteData(44 + samples.length * 2);
  void str(int o, String s) {
    for (int i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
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
  data.setUint32(40, samples.length * 2, Endian.little);
  for (int i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, (samples[i] * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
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

  Widget page({
    required OralTask task,
    required ContentBundle bundle,
    required FakeRecorder recorder,
    RecognizerPort? recognizer,
  }) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
        recognizer: recognizer ?? FakeRecognizer(supported: false),
        recorder: recorder,
        player: FakeSpeechPlayer(),
        child: ContentScope(
          result: ContentLoadResult(
            bundle: bundle,
            issues: const <ContentIssue>[],
          ),
          child: MaterialApp(home: OralTaskPage(task: task)),
        ),
      ),
    );
  }

  testWidgets('口语练习无 ASR：不出分、不保存伪低分、不标记已练，录音回放仍可用',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final OralTask task = oralTask('qa.001');
    final ContentBundle bundle = buildBundle(tasks: <OralTask>[task]);
    final Uint8List wavBytes = _wav(_tone(2.0, 220));
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: wavBytes,
      clipDuration: const Duration(seconds: 2),
    );
    await tester
        .pumpWidget(page(task: task, bundle: bundle, recorder: recorder));
    await tester.pump();

    final Finder start = find.text('开始练习');
    await tester.ensureVisible(start);
    await tester.pump();
    await tester.tap(start);
    await tester.pump();
    expect(find.text('录音中…'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('结束练习'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));

    expect(find.byKey(const ValueKey<String>('score.unscoredCard')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('口语闯关 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('没有可用的识别文字，无法核对内容与要点'), findsOneWidget);
    expect(find.text('开启识别或下载离线模型后再测'), findsOneWidget);
    expect(find.textContaining('仅声音估算'), findsNothing);
    expect(find.textContaining('声学表现'), findsNothing);
    expect(find.textContaining('可信度'), findsNothing);
    final OralScore expected = OralScorer.score(
      wavBytes: wavBytes,
      task: task,
      transcript: null,
    )!;
    expect(expected.status, ScoreStatus.noTranscript);
    expect(expected.isScored, isFalse);
    expect(learning.isPractised('qa.001'), isFalse);
    expect(learning.selfScoreFor('qa.001'), isNull);
    expect(learning.bestScoreFor('qa.001'), isNull);
    expect(learning.recordedSeconds, 2);
    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    expect(facts.data, contains('说了 2 秒'));
    expect(facts.data, contains('参考示例约 60 秒（不计分）'));

    final Finder play = find.text('回放我的录音');
    await tester.ensureVisible(play);
    await tester.pump();
    await tester.tap(play);
    await tester.pump();
    expect(recorder.current, RecorderState.playing);
    expect(find.text('停止播放'), findsOneWidget);

    await tester.tap(find.text('停止播放'));
    await tester.pump();
    expect(recorder.current, RecorderState.recorded);

    final Finder finish = find.text('完成，查看示范');
    await tester.ensureVisible(finish);
    await tester.pump();
    await tester.tap(finish);
    await tester.pump();
    expect(find.text('示例答案'), findsOneWidget);
    // 查看示范后的总结页同样不出现 0 分 / 及格判定或“已保存分数”。
    expect(find.byKey(const ValueKey<String>('oral.unscoredSummary')), findsOneWidget);
    expect(find.textContaining('本次未出分，也不计入成绩'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('已保存'), findsNothing);
  });

  testWidgets('端侧 ASR 有终稿：按内容对齐/要点/节奏出分并保存，完成查看示范后全部保留',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final OralTask task = oralTask('qa.001');
    final ContentBundle bundle = buildBundle(tasks: <OralTask>[task]);
    final Uint8List wavBytes = _wav(_tone(2.0, 220));
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: wavBytes,
      clipDuration: const Duration(seconds: 2),
    );
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      reply: '我们一共三个人两位大人一位小朋友',
      transcribeDelay: const Duration(milliseconds: 20),
    );
    await tester.pumpWidget(page(
      task: task,
      bundle: bundle,
      recorder: recorder,
      recognizer: recognizer,
    ));
    await tester.pump();

    final Finder start = find.text('开始练习');
    await tester.ensureVisible(start);
    await tester.pump();
    await tester.tap(start);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('结束练习'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.unscoredCard')), findsNothing);
    expect(find.textContaining('本机参考分'), findsOneWidget);
    expect(find.textContaining('内容对齐'), findsWidgets);
    expect(find.textContaining('要点覆盖'), findsWidgets);
    expect(find.textContaining('流利节奏'), findsWidgets);
    expect(find.text('声学表现'), findsNothing);
    expect(find.text('我们一共三个人两位大人一位小朋友'), findsOneWidget);
    final OralScore expected = OralScorer.score(
      wavBytes: wavBytes,
      task: task,
      transcript: '我们一共三个人两位大人一位小朋友',
    )!;
    expect(expected.status, ScoreStatus.scored);
    expect(expected.isScored, isTrue);
    expect(expected.overall, isNotNull);
    expect(learning.isPractised('qa.001'), isTrue);
    expect(learning.bestScoreFor('qa.001'), expected.overall);
    expect(
      learning.selfScoreFor('qa.001'),
      expected.outOf(task.rubric.maxScore),
    );

    final Finder finish = find.text('完成，查看示范');
    await tester.ensureVisible(finish);
    await tester.pump();
    await tester.tap(finish);
    await tester.pumpAndSettle();

    // 查看示范后：示例答案出现，但自己的识别文字、回放按钮、评分卡都还在。
    expect(find.text('示例答案'), findsOneWidget);
    expect(find.text('我们一共三个人两位大人一位小朋友'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsOneWidget);
    final Finder play = find.text('回放我的录音');
    expect(play, findsOneWidget);
    await tester.ensureVisible(play);
    await tester.pump();
    await tester.tap(play);
    await tester.pump();
    expect(recorder.current, RecorderState.playing);
    expect(find.text('停止播放'), findsOneWidget);
  });

  testWidgets('录音无法解析：提示重来，不标记练习也不出现完成按钮', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final OralTask task = oralTask('qa.001');
    final ContentBundle bundle = buildBundle(tasks: <OralTask>[task]);
    final FakeRecorder recorder = FakeRecorder();
    await tester
        .pumpWidget(page(task: task, bundle: bundle, recorder: recorder));
    await tester.pump();

    final Finder start = find.text('开始练习');
    await tester.ensureVisible(start);
    await tester.pump();
    await tester.tap(start);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('结束练习'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));

    expect(find.textContaining('录音太短或无法解析'), findsOneWidget);
    expect(find.text('完成，查看示范'), findsNothing);
    expect(find.textContaining('本机参考分'), findsNothing);
    expect(find.text('回放我的录音'), findsNothing);
    expect(learning.isPractised('qa.001'), isFalse);
  });

  testWidgets('端侧识别失败但已回填部分文字：不拿半截文字评分，不出分',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final OralTask task = oralTask('qa.001');
    final ContentBundle bundle = buildBundle(tasks: <OralTask>[task]);
    final Uint8List wavBytes = _wav(_tone(2.0, 220));
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: wavBytes,
      clipDuration: const Duration(seconds: 2),
    );
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      reply: '',
      partialReplies: const <String>['我们一共三个人'],
    );
    await tester.pumpWidget(page(
      task: task,
      bundle: bundle,
      recorder: recorder,
      recognizer: recognizer,
    ));
    await tester.pump();

    await tester.tap(find.text('开始练习'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('结束练习'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('score.unscoredCard')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('口语闯关 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('没有可用的识别文字，无法核对内容与要点'), findsOneWidget);
    expect(find.textContaining('仅声音估算'), findsNothing);
    expect(find.textContaining('可信度'), findsNothing);
    // 部分结果仍作为「识别到的文字」展示，但不参与内容评分。
    expect(find.text('我们一共三个人'), findsOneWidget);
    final OralScore expected = OralScorer.score(
      wavBytes: wavBytes,
      task: task,
      transcript: null,
    )!;
    expect(expected.status, ScoreStatus.noTranscript);
    expect(expected.isScored, isFalse);
    expect(expected.overall, isNull);
    expect(learning.bestScoreFor('qa.001'), isNull);
    expect(learning.isPractised('qa.001'), isFalse);
    expect(learning.recordedSeconds, 2);
  });
}
