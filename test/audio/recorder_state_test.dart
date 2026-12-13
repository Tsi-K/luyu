import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/audio_fake.dart';
import 'package:luyu/audio/audio_port.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('状态机：idle → recording → recorded → playing → recorded', () async {
    final FakeRecorder recorder = FakeRecorder();
    final List<RecorderState> seen = <RecorderState>[];
    recorder.state.listen(seen.add);

    await recorder.start();
    expect(recorder.current, RecorderState.recording);

    final RecordingClip? clip = await recorder.stop();
    expect(clip, isNotNull);
    expect(clip!.duration, const Duration(milliseconds: 1200));

    await recorder.play(clip);
    await recorder.stopPlayback();
    await Future<void>.delayed(Duration.zero);

    expect(seen, <RecorderState>[
      RecorderState.recording,
      RecorderState.recorded,
      RecorderState.playing,
      RecorderState.recorded,
    ]);
  });

  test('权限被拒时进入 denied，且 start 不会开始录音', () async {
    final FakeRecorder recorder = FakeRecorder(grantPermission: false);
    expect(await recorder.ensurePermission(), isFalse);
    await recorder.start();
    expect(recorder.current, RecorderState.denied);
  });

  test('没在录音时 stop 返回 null，不产生空片段', () async {
    final FakeRecorder recorder = FakeRecorder();
    expect(await recorder.stop(), isNull);
  });

  test('录音失败进入 error，不误报为 recording', () async {
    final FakeRecorder recorder = FakeRecorder(failOnStart: true);
    await recorder.start();
    expect(recorder.current, RecorderState.error);
  });

  test('Fake 语音合成记录被朗读的句子', () async {
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    expect(player.supportsTts, isTrue);
    await player.speak('欢迎来到吉隆坡', rate: 0.8);
    await player.stop();
    expect(player.spoken, <String>['欢迎来到吉隆坡']);
    expect(player.wasStopped, isTrue);
  });
}
