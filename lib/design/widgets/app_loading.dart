import 'package:flutter/material.dart';

import '../tokens.dart';

/// 通用旋转指示器：双色细弧，和品牌色一致（不用系统默认的蓝色圈）。
class AppSpinner extends StatefulWidget {
  const AppSpinner(
      {super.key, this.color, this.size = 20, this.strokeWidth = 2});

  final Color? color;
  final double size;
  final double strokeWidth;

  @override
  State<AppSpinner> createState() => _AppSpinnerState();
}

class _AppSpinnerState extends State<AppSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color c = widget.color ?? context.palette.primary;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RotationTransition(
        turns: _controller,
        child: CustomPaint(
          painter:
              _ArcSpinnerPainter(color: c, strokeWidth: widget.strokeWidth),
        ),
      ),
    );
  }
}

class _ArcSpinnerPainter extends CustomPainter {
  _ArcSpinnerPainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = (Offset.zero & size).deflate(strokeWidth / 2);

    canvas.drawArc(
      rect,
      0,
      6.2831,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = fade(color, 0.18),
    );
    canvas.drawArc(
      rect,
      -1.5708,
      1.7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_ArcSpinnerPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

/// 整页加载态（首次进入、切换课程时使用）。
class AppLoading extends StatelessWidget {
  const AppLoading({super.key, this.label, this.minHeight = 180});

  final String? label;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const AppSpinner(size: 26, strokeWidth: 2.2),
            if (label != null) ...<Widget>[
              const SizedBox(height: AppSpace.lg),
              Text(label!, style: context.tt.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

/// 骨架屏块：内容加载时占位，脉冲式明暗变化（不用流光，保持安静）。
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({
    super.key,
    this.height = 14,
    this.width,
    this.radius = AppRadius.xs,
  });

  final double height;
  final double? width;
  final double radius;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        return Opacity(
          opacity: 0.45 + 0.35 * _controller.value,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(widget.radius),
            ),
          ),
        );
      },
    );
  }
}

/// 一组骨架行（列表 / 课程卡加载用）。
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({super.key, this.rows = 3});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List<Widget>.generate(rows, (int i) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.lg),
          child: Row(
            children: <Widget>[
              const AppSkeleton(height: 56, width: 56, radius: AppRadius.sm),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const <Widget>[
                    AppSkeleton(height: 14, width: 180),
                    SizedBox(height: AppSpace.sm),
                    AppSkeleton(height: 12, width: 120),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
