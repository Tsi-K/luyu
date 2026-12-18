import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/audio_fake.dart';
import 'package:luyu/audio/audio_scope.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/features/follow_read/follow_read_bar.dart';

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

  setUp(() {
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
}
