import 'dart:async';

import 'package:flutter/widgets.dart';

import 'audio_port.dart';
import 'recognizer_port.dart';

/// 路由切换时立刻停掉正在播放的示范音 / 合成音 / 录音回放 / 正在进行的
/// 录音与语音识别。
///
/// 页面自己 dispose 时也会停一次；这里兜住「pop 动画还没结束就点了下一条」
/// 或「在子页面里点开了新路由」的情况，避免旧声音串到新页面，也避免
/// 旧页面的录音/识别继续占着麦克风。
class AudioRouteObserver extends NavigatorObserver {
  AudioRouteObserver(this.player, this.recorder, {RecognizerPort? recognizer})
      : _recognizer = recognizer;

  final SpeechPlayer player;
  final RecorderPort recorder;
  final RecognizerPort? _recognizer;

  void _stop() {
    unawaited(player.stop());
    unawaited(recorder.stopPlayback());
    final RecorderState state = recorder.current;
    if (state == RecorderState.recording ||
        state == RecorderState.requestingPermission) {
      unawaited(recorder.stop());
    }
    unawaited(_recognizer?.cancel());
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) {
      _stop();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stop();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stop();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _stop();
  }
}
