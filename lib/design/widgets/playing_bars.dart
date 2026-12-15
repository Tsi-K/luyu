import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens.dart';

/// 播放动效：三根上下起伏的竖条，直观提示「声音正在播放」。
///
/// 只在 [playing] 为 true 时循环起伏；页面把它放在原播放按钮 / 音量图标的位置，
/// 声音播完或被下一次播放打断时，[SpeechPlayer.playing] 变回 false，动效随之停下。
class PlayingBars extends StatefulWidget {
  const PlayingBars({
    super.key,
    this.color,
    this.size = 16,
    this.playing = true,
  });

  final Color? color;
  final double size;
  final bool playing;

  @override
  State<PlayingBars> createState() => _PlayingBarsState();
}

class _PlayingBarsState extends State<PlayingBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PlayingBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.playing && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color = widget.color ?? context.palette.primary;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              for (int i = 0; i < 3; i++) _bar(color, i),
            ],
          );
        },
      ),
    );
  }

  Widget _bar(Color color, int index) {
    final double phase = _controller.value * 2 * math.pi + index * 0.9;
    final double wave = (0.5 + 0.5 * math.sin(phase)).clamp(0.0, 1.0);
    final double factor = widget.playing ? 0.3 + 0.7 * wave : 0.3;
    return Container(
      width: math.max(2.0, widget.size / 5),
      height: widget.size * factor,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }
}
