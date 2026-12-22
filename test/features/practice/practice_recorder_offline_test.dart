import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/asr/asr_models.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_scope.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/widgets/asr_model_reminder.dart';
import 'package:lvyu/features/practice/widgets/practice_recorder.dart';
import 'package:lvyu/features/settings/asr_models_page.dart';
import 'package:lvyu/features/settings/asr_model_panel.dart';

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

  Widget wrap(
      {required FakeRecorder recorder,
      required FakeClipRecognizer recognizer,
      required Widget child}) {
    return AppScope(
      settings: settings,
      learning: learning,
      child: AudioScope(
        recorder: recorder,
        player: FakeSpeechPlayer(),
        recognizer: recognizer,
        child: MaterialApp(
            home: Scaffold(body: SingleChildScrollView(child: child))),
      ),
    );
  }

  testWidgets('端侧识别路径：录音→停止→部分结果与终稿依次回填，并通知 onTranscript',
      (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: const <int>[1, 2, 3],
      clipDuration: const Duration(seconds: 2),
    );
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      reply: '欢迎来到吉隆坡',
      partialReplies: const <String>['欢迎来到'],
    );
    final List<String> transcripts = <String>[];
    await tester.pumpWidget(wrap(
      recorder: recorder,
      recognizer: recognizer,
      child: PracticeRecorder(targetSeconds: 10, onTranscript: transcripts.add),
    ));

    await tester.tap(find.text('开始说'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('说完了'), findsOneWidget);
    // 端侧路径下录音期间不应出现旧的「正在识别…」，而是保留录音提示。
    expect(find.text('录音中…'), findsOneWidget);
    expect(find.text('正在识别…'), findsNothing);

    await tester.tap(find.text('说完了'));
    await tester.pumpAndSettle();

    expect(find.text('欢迎来到吉隆坡'), findsOneWidget);
    expect(find.text('识别文字（仅供参考）'), findsOneWidget);
    expect(find.text('听我的'), findsOneWidget, reason: '识别成功后仍保留回放与再录入口');
    expect(transcripts, <String>['欢迎来到', '欢迎来到吉隆坡']);
    expect(find.textContaining('还没有下载识别模型'), findsNothing);
  });

  testWidgets('端侧模型未下载：录音仍可完成并回放，界面说明原因，不显示伪造文字', (WidgetTester tester) async {
    final FakeRecorder recorder = FakeRecorder(
      clipBytes: const <int>[1, 2, 3],
      clipDuration: const Duration(seconds: 2),
    );
    final FakeClipRecognizer recognizer =
        FakeClipRecognizer(installed: const <String>[]);
    final List<String> transcripts = <String>[];
    await tester.pumpWidget(wrap(
      recorder: recorder,
      recognizer: recognizer,
      child: PracticeRecorder(targetSeconds: 10, onTranscript: transcripts.add),
    ));

    await tester.tap(find.text('开始说'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('还没有下载识别模型'), findsOneWidget);

    await tester.tap(find.text('说完了'));
    await tester.pumpAndSettle();
    expect(find.textContaining('还没有下载识别模型'), findsOneWidget);
    expect(find.textContaining('识别到说话内容'), findsNothing);
    expect(find.text('听我的'), findsOneWidget);
    expect(find.text('识别文字（仅供参考）'), findsNothing);
    expect(transcripts, isEmpty);
  });

  testWidgets('语音识别关闭时端侧路径不转写，并提示去设置开启', (WidgetTester tester) async {
    settings.setRecognitionEnabled(false);
    final FakeRecorder recorder = FakeRecorder(clipBytes: const <int>[1, 2, 3]);
    final FakeClipRecognizer recognizer = FakeClipRecognizer(reply: '不应出现');
    await tester.pumpWidget(wrap(
      recorder: recorder,
      recognizer: recognizer,
      child: const PracticeRecorder(targetSeconds: 10),
    ));
    await tester.tap(find.text('开始说'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('已关闭语音识别文字'), findsOneWidget);
    await tester.tap(find.text('说完了'));
    await tester.pumpAndSettle();
    expect(find.text('不应出现'), findsNothing);
    expect(find.text('听我的'), findsOneWidget);
  });

  testWidgets('设置里的离线模型面板：下载→已下载可操作→删除后回到未下载', (WidgetTester tester) async {
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      installed: const <String>[],
      downloadDelay: const Duration(milliseconds: 50),
    );
    await tester.pumpWidget(wrap(
      recorder: FakeRecorder(),
      recognizer: recognizer,
      child: OnDeviceAsrModelPanel(recognizer: recognizer),
    ));
    await tester.pumpAndSettle();
    expect(find.text('离线识别模型'), findsOneWidget);
    expect(find.text('轻量模型 · Paraformer'), findsOneWidget);
    expect(find.text('高精度模型 · SenseVoice'), findsOneWidget);
    expect(find.text('未下载'), findsNWidgets(2));
    expect(find.text('当前使用'), findsNothing,
        reason: '未下载的模型只是已选偏好，不能显示为使用中');
    expect(find.text('已选 · 待下载'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('asr.model.bundleNote')),
        findsOneWidget);

    await tester.tap(find.text('下载并使用').first);
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(recognizer.selectedModelId, defaultAsrModelId);
    expect(find.text('已下载'), findsOneWidget);
    expect(find.text('当前使用'), findsOneWidget);
    expect(find.text('已选 · 待下载'), findsNothing);
    expect(find.text('重新下载'), findsOneWidget);
    expect(find.text('删除模型'), findsOneWidget);

    await tester.tap(find.text('删除模型'));
    await tester.pumpAndSettle();
    expect(find.text('已下载'), findsNothing);
    expect(find.text('已选 · 待下载'), findsOneWidget);
    expect(find.textContaining('还没有下载识别模型'), findsOneWidget);
  });

  testWidgets('无模型练习提醒说明影响，并可直达语音模型下载页', (WidgetTester tester) async {
    final FakeClipRecognizer recognizer =
        FakeClipRecognizer(installed: const <String>[]);
    await tester.pumpWidget(wrap(
      recorder: FakeRecorder(),
      recognizer: recognizer,
      child: const AsrModelReminder(),
    ));
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('asr.reminder')),
        findsOneWidget);
    expect(find.textContaining('仍可听示范、录音回放和自评'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('asr.reminder.action')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AsrModelsPage), findsOneWidget);
    expect(find.text('离线识别模型'), findsOneWidget);
    expect(find.text('下载并使用'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('设置里的离线模型面板：下载失败显示原因且不标记已下载', (WidgetTester tester) async {
    final FakeClipRecognizer recognizer = FakeClipRecognizer(
      installed: const <String>[],
      failDownload: true,
      downloadDelay: const Duration(milliseconds: 20),
    );
    await tester.pumpWidget(wrap(
      recorder: FakeRecorder(),
      recognizer: recognizer,
      child: OnDeviceAsrModelPanel(recognizer: recognizer),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('下载并使用').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('模型下载失败'), findsOneWidget);
    expect(find.text('已下载'), findsNothing);
    expect(recognizer.isInstalled(defaultAsrModelId), isFalse);
  });
}
