import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens.dart';

/// 线性进度。用于「本周目标」「课程完成度」这类连续量。
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.color,
    this.trackColor,
    this.label,
    this.trailing,
    this.animate = true,
  });

  /// 0.0 ~ 1.0
  final double value;
  final double height;
  final Color? color;
  final Color? trackColor;
  final String? label;
  final String? trailing;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double v = value.clamp(0.0, 1.0).toDouble();

    final Widget bar = ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: <Widget>[
            Container(color: trackColor ?? p.surfaceMuted),
            animate
                ? TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: v),
                    duration: AppMotion.slow,
                    curve: AppMotion.enter,
                    builder: (BuildContext context, double t, Widget? _) {
                      return FractionallySizedBox(
                        widthFactor: t.clamp(0.0, 1.0).toDouble(),
                        child: Container(color: color ?? p.primary),
                      );
                    },
                  )
                : FractionallySizedBox(
                    widthFactor: v,
                    child: Container(color: color ?? p.primary),
                  ),
          ],
        ),
      ),
    );

    if (label == null && trailing == null) {
      return bar;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (label != null)
              Expanded(
                child: Text(label!, style: context.tt.bodySmall),
              ),
            if (trailing != null)
              Text(
                trailing!,
                style: context.tt.labelMedium?.copyWith(color: p.inkSecondary),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        bar,
      ],
    );
  }
}

/// 环形进度。中心可放任意内容（百分比、图标、天数）。
class AppProgressRing extends StatelessWidget {
  const AppProgressRing({
    super.key,
    required this.value,
    this.size = 64,
    this.strokeWidth = 5,
    this.color,
    this.trackColor,
    this.child,
  });

  final double value;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double v = value.clamp(0.0, 1.0).toDouble();

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: v),
        duration: AppMotion.slow,
        curve: AppMotion.enter,
        builder: (BuildContext context, double t, Widget? _) {
          return CustomPaint(
            painter: _RingPainter(
              value: t,
              strokeWidth: strokeWidth,
              color: color ?? p.primary,
              trackColor: trackColor ?? p.surfaceMuted,
            ),
            child: Center(child: child),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double value;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = trackColor;

    canvas.drawCircle(center, radius, track);

    if (value <= 0) {
      return;
    }

    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * value,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.strokeWidth != strokeWidth ||
      old.color != color ||
      old.trackColor != trackColor;
}
