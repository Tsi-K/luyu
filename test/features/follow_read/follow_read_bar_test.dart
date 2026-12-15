import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/audio_fake.dart';
import 'package:luyu/audio/audio_port.dart';
import 'package:luyu/audio/audio_scope.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/features/follow_read/follow_read_bar.dart';

void main() {
  late SettingsController settings;
  late LearningController learning;

  Widget wrap(Widget child, {required FakeRecorder recorder}) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
          recognizer: FakeRecognizer(supported: false),
          recorder: recorder,
          player: FakeSpeechPlayer(),
          child: MaterialApp(home: Scaffold(body: child))),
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

  testWidgets('录音 → 停止 → 出片段 → 自评回填', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();
    int? graded;

    await tester.pumpWidget(wrap(
      FollowReadBar(
        target: '欢迎来到吉隆坡',
        onRated: (int grade) => graded = grade,
      ),
      recorder: recorder,
    ));
    expect(find.text('跟读'), findsOneWidget);

    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('停止'), findsOneWidget);

    await tester.tap(find.text('停止'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('很流利'), findsOneWidget);
    expect(find.text('一般'), findsOneWidget);
    expect(find.text('再来一次'), findsOneWidget);

    await tester.tap(find.text('很流利'));
    await tester.pump();

    expect(graded, 2);
    expect(find.textContaining('已记录自评'), findsOneWidget);
  });

  testWidgets('没有麦克风时说明原因并禁用录音', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder(grantPermission: false);

    await tester.pumpWidget(wrap(
      const FollowReadBar(target: '这边请'),
      recorder: recorder,
    ));

    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('没有麦克风'), findsOneWidget);
    // 权限被拒后按钮保持禁用语义：再点也不会进入录音态。
    expect(find.text('停止'), findsNothing);
    expect(recorder.current.name, 'denied');
  });

  testWidgets('示范音调用语音合成', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeSpeechPlayer player = FakeSpeechPlayer();

    await tester.pumpWidget(AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
        recognizer: FakeRecognizer(supported: false),
        recorder: recorder,
        player: player,
        child: const MaterialApp(
          home: Scaffold(body: FollowReadBar(target: '慢慢走')),
        ),
      ),
    ));

    await tester.tap(find.text('示范音'));
    await tester.pump();

    expect(player.spoken, <String>['慢慢走']);
  });
  testWidgets('离开页面时停止正在进行的录音', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();

    await tester.pumpWidget(wrap(
      const FollowReadBar(target: '欢迎来到吉隆坡'),
      recorder: recorder,
    ));
    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(recorder.current, RecorderState.recording);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(recorder.current, isNot(RecorderState.recording));
  });
}
