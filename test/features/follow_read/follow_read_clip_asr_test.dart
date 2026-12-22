import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_port.dart';
import 'package:lvyu/audio/audio_scope.dart';
import 'package:lvyu/audio/scoring/speech_energy.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/features/follow_read/follow_read_bar.dart';

void main() {
  late SettingsController settings;
  late LearningController learning;

  Widget wrap(Widget child,
      {required FakeRecorder recorder,
      required FakeClipRecognizer recognizer}) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
        recognizer: recognizer,
        recorder: recorder,
        player: FakeSpeechPlayer(),
        child: MaterialApp(
            home: Scaffold(body: SingleChildScrollView(child: child))),
      ),
    );
  }

  setUp(() async {
    settings = SettingsController(language: AppLanguage.zh);
    learning = LearningController();
  });

  tearDown(() {
    settings.dispose();
    learning.dispose();
  });

  testWidgets('端侧跟读：录音时显示听写，停止后回填离线识别文字并注明模型来源', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      reply: '欢迎光临吉隆坡',
      partialReplies: const <String>['欢迎光临'],
    );
    await tester.pumpWidget(wrap(
      const FollowReadBar(target: '欢迎来到吉隆坡'),
      recorder: recorder,
      recognizer: recognizer,
    ));

    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('停止'), findsOneWidget);
    expect(find.text('你说的话（识别结果）'), findsOneWidget);
    expect(find.text('正在听写…'), findsOneWidget);

    await tester.tap(find.text('停止'));
    await tester.pumpAndSettle();

    expect(find.text('欢迎光临吉隆坡'), findsOneWidget);
    expect(find.text('文字由本机离线模型识别，仅供参考，可能有误'), findsOneWidget);
    expect(find.text('再读一遍'), findsOneWidget);
    expect(find.text('停止'), findsNothing);
  });

  testWidgets('端侧跟读：模型未下载时说明原因，录音回放与评分入口保留', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeClipRecognizer recognizer =
        FakeClipRecognizer(installed: const <String>[]);
    await tester.pumpWidget(wrap(
      const FollowReadBar(target: '欢迎来到吉隆坡'),
      recorder: recorder,
      recognizer: recognizer,
    ));

    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('还没有下载识别模型'), findsOneWidget);

    await tester.tap(find.text('停止'));
    await tester.pumpAndSettle();

    expect(find.textContaining('还没有下载识别模型'), findsOneWidget);
    expect(find.text('听我的'), findsOneWidget);
    expect(find.text('再读一遍'), findsOneWidget);
    expect(find.text('文字由本机离线模型识别，仅供参考，可能有误'), findsNothing);
  });

  testWidgets('录完点示范音：自己的识别文字与回放入口保留，仍可回放自己的录音',
      (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      reply: '欢迎光临吉隆坡',
      partialReplies: const <String>['欢迎光临'],
    );
    await tester.pumpWidget(AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
        recognizer: recognizer,
        recorder: recorder,
        player: player,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: FollowReadBar(target: '欢迎来到吉隆坡'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('停止'));
    await tester.pumpAndSettle();
    expect(find.text('欢迎光临吉隆坡'), findsOneWidget);
    expect(find.text('听我的'), findsOneWidget);

    await tester.tap(find.text('示范音'));
    await tester.pumpAndSettle();
    expect(player.spoken, <String>['欢迎来到吉隆坡']);
    // 播完示范后自己的识别结果与回放入口不能被清空。
    expect(find.text('欢迎光临吉隆坡'), findsOneWidget);
    expect(find.text('听我的'), findsOneWidget);
    expect(find.text('文字由本机离线模型识别，仅供参考，可能有误'), findsOneWidget);

    await tester.tap(find.text('听我的'));
    await tester.pump();
    expect(recorder.current, RecorderState.playing);
    expect(find.text('停止播放'), findsOneWidget);
  });

  testWidgets('端侧 ASR 命中目标句：等终稿后只按读音对齐 + 流利节奏给两维参考分',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const String target = '我们现在来到的是石油双塔';
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: _toneWav(1.2, 900),
      clipDuration: const Duration(milliseconds: 1200),
    );
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      reply: target,
      partialReplies: const <String>['我们现在来到的'],
      transcribeDelay: const Duration(milliseconds: 20),
    );
    await tester.pumpWidget(wrap(
      const FollowReadBar(target: target),
      recorder: recorder,
      recognizer: recognizer,
    ));
    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('停止'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsOneWidget);
    expect(find.textContaining('跟读 · 本机参考分'), findsOneWidget);
    expect(find.textContaining('本机参考分'), findsOneWidget);
    expect(find.textContaining('读音对齐'), findsWidgets);
    expect(find.textContaining('流利节奏'), findsWidgets);
    expect(find.text('声学相似'), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.dim.acoustic')), findsNothing);
    expect(find.textContaining('完全命中 12/12 个音节 · 近音 0 · 漏 0 · 错 0 · 多 0'),
        findsOneWidget);
    expect(find.textContaining('70%'), findsWidgets);
    expect(find.textContaining('30%'), findsWidgets);
    final int overall = int.parse(
      tester.widget<Text>(find.byKey(const ValueKey<String>('score.mainValue'))).data!,
    );
    expect(overall, greaterThanOrEqualTo(80));
    expect(find.text(target), findsWidgets);
    expect(find.text('听我的'), findsOneWidget);
  });

  testWidgets('ASR 未出终稿前先显示正在评分，不拿半截文字或低分抢先定分',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const String target = '我们现在来到的是石油双塔';
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: _toneWav(1.2, 220),
      clipDuration: const Duration(milliseconds: 1200),
    );
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      reply: target,
      transcribeDelay: const Duration(milliseconds: 200),
    );
    await tester.pumpWidget(wrap(
      const FollowReadBar(target: target),
      recorder: recorder,
      recognizer: recognizer,
    ));
    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('停止'));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('正在评分…'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.text('听我的'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsOneWidget);
    expect(find.textContaining('跟读 · 本机参考分'), findsOneWidget);
  });

  testWidgets('端侧模型未下载：本次不出分，只展示事实与下载指引，保留回放与失败说明',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const String target = '我们现在来到的是石油双塔';
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: _toneWav(1.2, 220),
      clipDuration: const Duration(milliseconds: 1200),
    );
    final FakeClipRecognizer recognizer =
        FakeClipRecognizer(installed: const <String>[]);
    await tester.pumpWidget(wrap(
      const FollowReadBar(target: target),
      recorder: recorder,
      recognizer: recognizer,
    ));
    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('停止'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('score.unscoredCard')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('跟读 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('没有可用的识别文字，无法核对读音内容'), findsOneWidget);
    expect(find.text('开启识别或下载离线模型后再测'), findsOneWidget);
    expect(find.textContaining('仅声学估算'), findsNothing);
    expect(find.textContaining('可信度'), findsNothing);
    expect(find.textContaining('还没有下载识别模型'), findsOneWidget);
    expect(find.text('听我的'), findsOneWidget);
    final Text facts =
        tester.widget<Text>(find.byKey(const ValueKey<String>('score.facts')));
    expect(facts.data, contains('录音 1.2 秒'));
    expect(facts.data, contains('检测到发声'));
  });

  testWidgets('识别开关关闭：本次不出分、不显示伪造识别文字，保留回放',
      (WidgetTester tester) async {
    settings.setRecognitionEnabled(false);
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const String target = '我们现在来到的是石油双塔';
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: _toneWav(1.2, 220),
      clipDuration: const Duration(milliseconds: 1200),
    );
    final FakeClipRecognizer recognizer =
        FakeClipRecognizer(reply: '不应出现的识别文字');
    await tester.pumpWidget(wrap(
      const FollowReadBar(target: target),
      recorder: recorder,
      recognizer: recognizer,
    ));
    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('停止'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('score.unscoredCard')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.resultCard')), findsNothing);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsNothing);
    expect(find.textContaining('跟读 · 本次未出分'), findsOneWidget);
    expect(find.textContaining('没有可用的识别文字，无法核对读音内容'), findsOneWidget);
    expect(find.text('开启识别或下载离线模型后再测'), findsOneWidget);
    expect(find.textContaining('仅声学估算'), findsNothing);
    expect(find.text('不应出现的识别文字'), findsNothing);
    expect(find.text('听我的'), findsOneWidget);
  });
}

Uint8List _toneWav(double seconds, double hz) {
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
    final double v = 0.2 * math.sin(2 * math.pi * hz * i / SpeechEnergy.sampleRate);
    data.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
