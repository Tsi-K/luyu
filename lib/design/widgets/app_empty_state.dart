import 'package:flutter/material.dart';

import '../app_density.dart';
import '../tokens.dart';
import 'app_button.dart';

/// 空状态。用一条极简的「地平线 + 弧」插画代替通用图标，
/// 让空页面也像一页安静的版式，而不是报错提示。
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.illustrationHeight = 132,
  });

  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double illustrationHeight;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    // 手机端空态收紧：默认插画 132→84，上下留白与标题间距同步减小，
    // 避免「一屏只有一张插画和一行字」；调用方显式传入的高度不变。
    final double artHeight =
        density.compact && illustrationHeight == 132 ? 84 : illustrationHeight;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: density.compact ? AppSpace.xl : AppSpace.x3l,
          vertical: density.compact ? AppSpace.xl : AppSpace.x3l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              height: artHeight,
              width: artHeight * 1.5,
              child: CustomPaint(painter: _EmptyArtPainter(palette: p)),
            ),
            SizedBox(height: density.compact ? AppSpace.md : AppSpace.x2l),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.tt.headlineSmall?.copyWith(color: p.ink),
            ),
            if (message != null) ...<Widget>[
              SizedBox(height: density.compact ? AppSpace.xs : AppSpace.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: context.tt.bodyMedium,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...<Widget>[
              SizedBox(
                height: density.compact ? AppSpace.md : AppSpace.x2l,
              ),
              AppButton(
                label: actionLabel!,
                onPressed: onAction,
                variant: AppButtonVariant.outline,
                size: AppButtonSize.sm,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyArtPainter extends CustomPainter {
  _EmptyArtPainter({required this.palette});

  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double horizon = h * 0.72;

    // 太阳
    canvas.drawCircle(
      Offset(w * 0.5, horizon - h * 0.34),
      h * 0.12,
      Paint()..color = fade(palette.accent, 0.35),
    );

    // 山脊（两条弧线）
    final Path back = Path()
      ..moveTo(0, horizon)
      ..quadraticBezierTo(w * 0.28, horizon - h * 0.34, w * 0.56, horizon)
      ..lineTo(0, horizon)
      ..close();
    canvas.drawPath(back, Paint()..color = fade(palette.primary, 0.10));

    final Path front = Path()
      ..moveTo(w * 0.34, horizon)
      ..quadraticBezierTo(w * 0.66, horizon - h * 0.44, w, horizon)
      ..lineTo(w, horizon)
      ..lineTo(w * 0.34, horizon)
      ..close();
    canvas.drawPath(front, Paint()..color = fade(palette.primary, 0.18));

    // 地平线
    canvas.drawLine(
      Offset(0, horizon),
      Offset(w, horizon),
      Paint()
        ..color = fade(palette.ink, 0.22)
        ..strokeWidth = AppStroke.hair,
    );

    // 水波纹
    for (int i = 0; i < 3; i++) {
      final double y = horizon + h * 0.06 * (i + 1);
      final double inset = w * 0.12 * (i + 1);
      canvas.drawLine(
        Offset(inset, y),
        Offset(w - inset, y),
        Paint()
          ..color = fade(palette.ink, 0.10)
          ..strokeWidth = AppStroke.hair,
      );
    }
  }

  @override
  bool shouldRepaint(_EmptyArtPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
