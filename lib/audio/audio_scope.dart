import 'package:flutter/widgets.dart';

import 'audio_fake.dart';
import 'audio_port.dart';
import 'recognizer_port.dart';

/// 把录音器与示范音播放器挂到树上。
///
/// 放在 `MaterialApp` 之上（与 `AppScope` 同层），Navigator 里的页面都能取到；
/// 默认注入 Fake，保证任何环境（测试、无麦克风的桌面）都不会白屏。
class AudioScope extends InheritedWidget {
  const AudioScope({
    super.key,
    required this.recorder,
    required this.player,
    required this.recognizer,
    required super.child,
  });

  final RecorderPort recorder;
  final SpeechPlayer player;
  final RecognizerPort recognizer;

  static AudioScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AudioScope>();
  }

  /// 取不到时返回一个共享的 Fake —— 宁可降级成「假录音」也不让页面崩。
  static AudioScope of(BuildContext context) {
    final AudioScope? scope = maybeOf(context);
    if (scope != null) {
      return scope;
    }
    assert(false, 'AudioScope 未找到：请确认 LvyuApp 包住了页面树。');
    return _fallback;
  }

  static final AudioScope _fallback = AudioScope(
    recorder: FakeRecorder(),
    player: FakeSpeechPlayer(),
    recognizer: FakeRecognizer(supported: false),
    child: const SizedBox.shrink(),
  );

  @override
  bool updateShouldNotify(AudioScope oldWidget) =>
      recorder != oldWidget.recorder ||
      player != oldWidget.player ||
      recognizer != oldWidget.recognizer;
}

extension AudioScopeContext on BuildContext {
  RecorderPort get recorder => AudioScope.of(this).recorder;

  SpeechPlayer get speech => AudioScope.of(this).player;

  RecognizerPort get recognizer => AudioScope.of(this).recognizer;
}
