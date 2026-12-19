import 'dart:async';

import 'package:flutter/material.dart';

import '../../audio/audio_port.dart';
import '../../core/app_scope.dart';
import '../tokens.dart';
import 'playing_bars.dart';

/// 示范音按钮的统一状态机：空闲 / 启动中 / 播放中 / 已暂停。
enum SpeechPlaybackVisual { idle, starting, playing, paused }

/// 按钮文字：播放中显示「暂停」，暂停时显示「继续播放」，空闲用调用方的文案。
String speechPlaybackLabel(
  BuildContext context,
  SpeechPlaybackVisual visual, {
  required String idleLabel,
}) {
  switch (visual) {
    case SpeechPlaybackVisual.idle:
    case SpeechPlaybackVisual.starting:
      return idleLabel;
    case SpeechPlaybackVisual.playing:
      return context.t('audio.pause');
    case SpeechPlaybackVisual.paused:
      return context.t('audio.resume');
  }
}

/// 配套图标：播放中显示声波，暂停时显示继续播放的三角，空闲显示喇叭。
class SpeechPlaybackStateIcon extends StatelessWidget {
  const SpeechPlaybackStateIcon({
    super.key,
    required this.visual,
    this.size = 18,
    this.color,
    this.idleIcon = Icons.volume_up_rounded,
  });

  final SpeechPlaybackVisual visual;
  final double size;
  final Color? color;
  final IconData idleIcon;

  @override
  Widget build(BuildContext context) {
    final Color tint = color ?? context.palette.primary;
    final Widget glyph = switch (visual) {
      SpeechPlaybackVisual.playing => PlayingBars(size: size - 2, color: tint),
      SpeechPlaybackVisual.paused =>
        Icon(Icons.play_arrow_rounded, size: size + 2, color: tint),
      SpeechPlaybackVisual.idle ||
      SpeechPlaybackVisual.starting =>
        Icon(idleIcon, size: size, color: tint),
    };
    // 固定占位，切换「喇叭 / 声波 / 继续」时按钮宽度不跳动，鼠标停在原处
    // 也能继续点到暂停 / 继续，而不是按钮缩窄后从指针下溜走。
    return SizedBox(width: size, height: size, child: Center(child: glyph));
  }
}

/// 把「播一段示范音」与「暂停 / 继续 / 被另一段打断」封装成可复用状态。
///
/// 每个按钮只认领自己发起的播放会话：
///   - 空闲时点按调用 [onStart]；回调应播放到结束 / 被打断才返回。
///   - 播放中点按调用 [SpeechPlayer.pause]；暂停态点按调用
///     [SpeechPlayer.resume]，不重新走 [onStart]，因此同一句不会从头重读。
///   - 另一个按钮开始播放或调用 `stop` 时，[onStart] 的 Future 结束，旧按钮
///     自动回到空闲；拥有中的按钮被移出组件树也会停止播放。
///
/// 页面只负责画按钮（图标 / 文案 / 样式），不重复写播放状态判断。
class SpeechPlaybackToggle extends StatefulWidget {
  const SpeechPlaybackToggle({
    super.key,
    required this.player,
    required this.onStart,
    required this.builder,
  });

  final SpeechPlayer player;

  /// 播放一段新的示范音，Future 在播完 / 失败 / 被打断时才完成。
  final Future<void> Function() onStart;

  final Widget Function(
    BuildContext context,
    SpeechPlaybackVisual visual,
    VoidCallback toggle,
  ) builder;

  @override
  State<SpeechPlaybackToggle> createState() => _SpeechPlaybackToggleState();
}

class _SpeechPlaybackToggleState extends State<SpeechPlaybackToggle> {
  bool _active = false;
  bool _starting = false;
  bool _disposed = false;

  SpeechPlaybackVisual get _visual {
    if (!_active) {
      return SpeechPlaybackVisual.idle;
    }
    if (widget.player.paused.value) {
      return SpeechPlaybackVisual.paused;
    }
    if (widget.player.playing.value) {
      return SpeechPlaybackVisual.playing;
    }
    return _starting
        ? SpeechPlaybackVisual.starting
        : SpeechPlaybackVisual.idle;
  }

  Future<void> _handle() async {
    final SpeechPlayer player = widget.player;
    if (_active) {
      if (player.playing.value) {
        await player.pause();
        return;
      }
      if (player.paused.value) {
        await player.resume();
        return;
      }
    }
    if (_starting) {
      return;
    }
    // 先停掉同页其它示范音（或上一段尚未归位的播放），同一时刻只响一段。
    if (player.playing.value || player.paused.value) {
      await player.stop();
    }
    if (!mounted || _disposed) {
      return;
    }
    setState(() {
      _active = true;
      _starting = true;
    });
    try {
      await widget.onStart();
    } on Object {
      // 页面回调负责展示不可用原因；按钮只确保不会卡在加载态。
    } finally {
      if (!_disposed && mounted) {
        setState(() {
          _active = false;
          _starting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (_active) {
      _active = false;
      unawaited(widget.player.stop());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        widget.player.playing,
        widget.player.paused,
      ]),
      builder: (BuildContext context, Widget? _) {
        return widget.builder(context, _visual, _handle);
      },
    );
  }
}
