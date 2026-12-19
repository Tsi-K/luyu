import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../tokens.dart';

/// 计时环：目标时长内画一圈进度，中间是已用时间。
///
/// 不用第三方图表库：一个 CustomPainter 足够，还能直接用调色板的墨色与主色。
class TimerRing extends StatelessWidget {
  const TimerRing({
    super.key,
    required this.elapsed,
    required this.target,
    this.size = 132,
    this.running = false,
  });

  final Duration elapsed;
  final Duration target;
  final double size;
  final bool running;

  String _fmt(Duration d) {
    final int seconds = d.inSeconds;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double raw =
        target.inSeconds <= 0 ? 0 : elapsed.inSeconds / target.inSeconds;
    final double progress = raw.clamp(0.0, 1.0);
    final String elapsedText = _fmt(elapsed);
    final String targetText = _fmt(target);

    return Semantics(
      label: context.tn('timer.semantics', <String, String>{
        'elapsed': elapsedText,
        'target': targetText,
      }),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(
            progress: progress,
            track: p.lineSoft,
            fill: progress >= 1 ? p.success : p.primary,
            // 内圈留白，避免中间文字压到描边上。
            stroke: size * 0.055,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  elapsedText,
                  style: context.tt.headlineSmall?.copyWith(
                    color: p.ink,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  running
                      ? context.t('timer.running')
                      : context.tn('timer.target', <String, String>{
                          'target': targetText,
                        }),
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.fill,
    required this.stroke,
  });

  final double progress;
  final Color track;
  final Color fill;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - stroke) / 2;

    final Paint base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawCircle(center, radius, base);

    if (progress <= 0) {
      return;
    }
    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = fill;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.fill != fill ||
      oldDelegate.track != track;

  @override
  bool hitTest(Offset position) => true;
}
