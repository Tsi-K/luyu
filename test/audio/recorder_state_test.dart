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

  test('示范音支持暂停与继续：暂停时不出声但保留会话，继续后恢复，stop 清空', () async {
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 2));
    final Future<void> playback = player.speak('你好');
    await Future<void>.delayed(Duration.zero);
    expect(player.playing.value, isTrue);
    expect(player.paused.value, isFalse);

    await player.pause();
    expect(player.playing.value, isFalse);
    expect(player.paused.value, isTrue);
    expect(player.pauseCalls, 1);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(player.paused.value, isTrue, reason: '暂停期间不得自行播完');

    await player.resume();
    expect(player.resumeCalls, 1);
    expect(player.playing.value, isTrue);
    expect(player.paused.value, isFalse);

    await player.pause();
    await player.stop();
    await playback;
    expect(player.playing.value, isFalse);
    expect(player.paused.value, isFalse);
    expect(player.wasStopped, isTrue);
  });

  test('Fake 示范音自然播完会复位播放与暂停状态', () async {
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(milliseconds: 30));
    await player.playAsset('assets/audio/demo.mp3');
    expect(player.playedAssets, <String>['assets/audio/demo.mp3']);
    expect(player.playing.value, isFalse);
    expect(player.paused.value, isFalse);
  });
}
