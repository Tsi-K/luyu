import 'package:flutter/widgets.dart';

import 'audio_port.dart';

/// 路由切换时立刻停掉正在播放的示范音 / 合成音 / 录音回放。
///
/// 页面自己 dispose 时也会停一次；这里兜住「pop 动画还没结束就点了下一条」
/// 或「在子页面里点开了新路由」的情况，避免旧声音串到新页面。
class AudioRouteObserver extends NavigatorObserver {
  AudioRouteObserver(this.player, this.recorder);

  final SpeechPlayer player;
  final RecorderPort recorder;

  void _stop() {
    player.stop();
    recorder.stopPlayback();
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
