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

  Widget wrap(
    Widget child, {
    required FakeRecorder recorder,
    FakeRecognizer? recognizer,
    FakeSpeechPlayer? player,
  }) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
          recognizer: recognizer ?? FakeRecognizer(supported: false),
          recorder: recorder,
          player: player ?? FakeSpeechPlayer(),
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

  testWidgets('跟读示范音可暂停继续；开始录音时自动停止暂停中的示范音', (
    WidgetTester tester,
  ) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 2));
    await tester.pumpWidget(wrap(
      const FollowReadBar(target: '欢迎光临'),
      recorder: recorder,
      player: player,
    ));

    await tester.tap(find.text('示范音'));
    await tester.pump();
    expect(player.playing.value, isTrue);
    expect(find.text('暂停'), findsOneWidget);
    final Finder demoButton =
        find.byKey(const ValueKey<String>('follow.demoButton'));
    final double demoWidth = tester.getSize(demoButton).width;

    await tester.tap(find.text('暂停'));
    await tester.pump();
    expect(player.paused.value, isTrue);
    expect(find.text('继续播放'), findsOneWidget);
    expect(tester.getSize(demoButton).width, closeTo(demoWidth, 0.01),
        reason: '暂停 / 继续文案切换时按钮宽度应保持稳定');

    await tester.tap(find.text('继续播放'));
    await tester.pump();
    expect(player.resumeCalls, 1);
    expect(player.playing.value, isTrue);

    await tester.tap(find.text('暂停'));
    await tester.pump();
    expect(player.paused.value, isTrue);

    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(recorder.current, RecorderState.recording);
    expect(player.playing.value, isFalse);
    expect(player.paused.value, isFalse);
    expect(player.stopCalls, greaterThanOrEqualTo(1));
    expect(find.text('示范音'), findsOneWidget, reason: '开始录音后示范音按钮回到空闲态');

    await tester.tap(find.text('停止'));
    await tester.pump();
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

  testWidgets('系统识别结果会显示在跟读面板里', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeRecognizer recognizer = FakeRecognizer(
      transcripts: const <String>['欢迎光临吉隆坡'],
    );

    await tester.pumpWidget(wrap(
      const FollowReadBar(target: '欢迎光临'),
      recorder: recorder,
      recognizer: recognizer,
    ));

    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('停止'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('你说的话（识别结果）'), findsOneWidget);
    expect(find.text('欢迎光临吉隆坡'), findsOneWidget);
    expect(find.text('文字由本机离线模型识别，仅供参考，可能有误'), findsOneWidget);
  });

  testWidgets('关闭语音识别后仍可录音，并说明去哪里开启', (WidgetTester tester) async {
    settings.setRecognitionEnabled(false);
    final FakeRecorder recorder = FakeRecorder();

    await tester.pumpWidget(wrap(
      const FollowReadBar(target: '这边请'),
      recorder: recorder,
      recognizer: FakeRecognizer(),
    ));

    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('停止'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('语音识别已关闭'), findsOneWidget);
    expect(find.text('很流利'), findsOneWidget);
  });

  testWidgets('录音时滚到长列表底部不会停掉麦克风；滚回后仍能停止并显示识别文字', (
    WidgetTester tester,
  ) async {
    final FakeRecorder recorder = FakeRecorder();
    final FakeRecognizer recognizer = FakeRecognizer(
      transcripts: const <String>['欢迎光临吉隆坡'],
    );
    final ScrollController scroll = ScrollController();
    addTearDown(scroll.dispose);

    await tester.pumpWidget(wrap(
      ListView(
        controller: scroll,
        children: <Widget>[
          const FollowReadBar(target: '欢迎光临'),
          for (int i = 0; i < 40; i++)
            SizedBox(height: 120, child: Center(child: Text('占位 $i'))),
        ],
      ),
      recorder: recorder,
      recognizer: recognizer,
    ));

    await tester.tap(find.text('跟读'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(recorder.current, RecorderState.recording);

    // 滚出 ListView 的可视区与 cacheExtent：修复前跟读条会被 dispose 并停麦克风。
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    expect(find.text('占位 39'), findsOneWidget);
    expect(recorder.current, RecorderState.recording,
        reason: '进入底部查看文字时不能自动停止录音');

    scroll.jumpTo(0);
    await tester.pump();
    expect(find.text('停止'), findsOneWidget);
    await tester.tap(find.text('停止'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('欢迎光临吉隆坡'), findsOneWidget);

    // 滚走再滚回，结果也不应因组件被回收而消失。
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    scroll.jumpTo(0);
    await tester.pump();
    expect(find.text('欢迎光临吉隆坡'), findsOneWidget);
  });
}
