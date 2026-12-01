import 'package:flutter/material.dart';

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
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.x3l,
          vertical: AppSpace.x3l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              height: illustrationHeight,
              width: illustrationHeight * 1.5,
              child: CustomPaint(painter: _EmptyArtPainter(palette: p)),
            ),
            const SizedBox(height: AppSpace.x2l),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.tt.headlineSmall?.copyWith(color: p.ink),
            ),
            if (message != null) ...<Widget>[
              const SizedBox(height: AppSpace.sm),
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
              const SizedBox(height: AppSpace.x2l),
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
