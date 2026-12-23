import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tokens.dart';

/// 娘惹花砖 / 宋吉（songket）菱格纹样，用代码绘制，不增加安装包体积。
///
/// 仅作装饰（`IgnorePointer` + `CustomPaint`），不参与交互，也不改变文字对比。
class SongketMotif extends StatelessWidget {
  const SongketMotif({
    super.key,
    required this.color,
    this.cell = 26,
    this.strokeWidth = 1.1,
    this.opacity = 0.18,
  });

  final Color color;
  final double cell;
  final double strokeWidth;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: CustomPaint(
          painter: _SongketPainter(
            color: color,
            cell: cell,
            strokeWidth: strokeWidth,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _SongketPainter extends CustomPainter {
  const _SongketPainter({
    required this.color,
    required this.cell,
    required this.strokeWidth,
  });

  final Color color;
  final double cell;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }
    final Paint line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final Paint dot = Paint()..color = color;
    final double step = cell;
    for (double y = -step; y < size.height + step; y += step) {
      for (double x = -step; x < size.width + step; x += step) {
        final Offset c = Offset(x, y);
        // 八瓣星：两枚叠放的方钻 + 四向花瓣点，近似宋吉金线菱纹。
        final Path diamond = Path()
          ..moveTo(c.dx, c.dy - step * 0.44)
          ..lineTo(c.dx + step * 0.44, c.dy)
          ..lineTo(c.dx, c.dy + step * 0.44)
          ..lineTo(c.dx - step * 0.44, c.dy)
          ..close();
        canvas.drawPath(diamond, line);
        final Path inner = Path()
          ..moveTo(c.dx, c.dy - step * 0.22)
          ..lineTo(c.dx + step * 0.22, c.dy)
          ..lineTo(c.dx, c.dy + step * 0.22)
          ..lineTo(c.dx - step * 0.22, c.dy)
          ..close();
        canvas.drawPath(inner, line);
        canvas.drawCircle(c, step * 0.07, dot);
        for (final double angle in <double>[
          0,
          math.pi / 2,
          math.pi,
          3 * math.pi / 2
        ]) {
          final Offset p =
              c + Offset(math.cos(angle), math.sin(angle)) * step * 0.32;
          canvas.drawCircle(p, step * 0.035, dot);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SongketPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.cell != cell ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// 娘惹花砖色带：玫红、姜黄、松石与咖啡棕的菱形连续纹。
class NyonyaTileBand extends StatelessWidget {
  const NyonyaTileBand({super.key, this.height = 10});

  final double height;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppFizzTheme? fizz = p.fizz;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _TileBandPainter(
            colors: fizz != null
                ? <Color>[
                    fizz.pop(0),
                    fizz.pop(1),
                    fizz.pop(2),
                    fizz.pop(3),
                  ]
                : dark
                    ? const <Color>[
                        Color(0xFF5AC9B9),
                        Color(0xFFE6B86D),
                        Color(0xFFF08A8C),
                        Color(0xFFC99B78),
                      ]
                    : const <Color>[
                        Color(0xFF0C6B64),
                        Color(0xFFD99A2B),
                        Color(0xFFC1494B),
                        Color(0xFF6F4A32),
                      ],
          ),
        ),
      ),
    );
  }
}

class _TileBandPainter extends CustomPainter {
  const _TileBandPainter({required this.colors});

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    const double tileW = 18;
    final int count = (w / tileW).ceil() + 1;
    for (int i = 0; i < count; i++) {
      final Paint paint = Paint()..color = colors[i % colors.length];
      final double x = i * tileW;
      final Path p = Path()
        ..moveTo(x, 0)
        ..lineTo(x + tileW, 0)
        ..lineTo(x + tileW + h, h)
        ..lineTo(x + h, h)
        ..close();
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(_TileBandPainter oldDelegate) =>
      oldDelegate.colors != colors;
}
