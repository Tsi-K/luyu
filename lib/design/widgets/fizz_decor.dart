import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens.dart';

/// 「南洋汽水」主题的多色氛围背景：透明底上叠柔和色团、渐变薄雾与
/// 几何彩纸屑。只做装饰（`IgnorePointer`），不参与命中测试，也不改变文字
/// 对比度；手帖经典 / 默认 santai 下直接不渲染，保持原视觉。
class FizzBackdrop extends StatelessWidget {
  const FizzBackdrop({super.key, this.intensity = 1.0});

  final double intensity;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppFizzTheme? fizz = p.fizz;
    if (fizz == null) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _FizzBackdropPainter(
            fizz: fizz,
            dark: p.isDark,
            intensity: intensity,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _FizzBackdropPainter extends CustomPainter {
  const _FizzBackdropPainter({
    required this.fizz,
    required this.dark,
    required this.intensity,
  });

  final AppFizzTheme fizz;
  final bool dark;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final double w = size.width;
    final double h = size.height;
    final Rect full = Offset.zero & size;
    final double k = intensity.clamp(0.0, 1.5);

    // 整页的斜向多色薄雾：从主渐变到对比浅彩，叠在纸色底上仍保持轻盈。
    canvas.drawRect(
      full,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            fade(fizz.gradient[0], (dark ? 0.20 : 0.10) * k),
            fade(fizz.gradient[1], (dark ? 0.10 : 0.07) * k),
            fade(fizz.washes[1], (dark ? 0.16 : 0.26) * k),
            fade(fizz.washes[2], (dark ? 0.12 : 0.22) * k),
            fade(fizz.gradient.last, (dark ? 0.18 : 0.09) * k),
          ],
          stops: const <double>[0, 0.28, 0.54, 0.78, 1],
        ).createShader(full),
    );

    void blob(Offset center, double radius, Color color, double alpha) {
      final double a = alpha * k;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              fade(color, a),
              fade(color, a * 0.45),
              fade(color, 0)
            ],
            stops: const <double>[0, 0.55, 1],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    // 四颗汽水色的大色团，哪怕被卡片遮住大半，边缘仍透出不同颜色。
    blob(Offset(w * 1.02, h * 0.05), math.max(150, w * 0.46), fizz.pop(0),
        dark ? 0.30 : 0.20);
    blob(Offset(-w * 0.06, h * 0.30), math.max(140, w * 0.40), fizz.pop(1),
        dark ? 0.22 : 0.16);
    blob(Offset(w * 0.94, h * 0.62), math.max(150, w * 0.44), fizz.pop(2),
        dark ? 0.24 : 0.17);
    blob(Offset(w * 0.08, h * 0.90), math.max(140, w * 0.38), fizz.pop(3),
        dark ? 0.22 : 0.15);

    final double s = math.min(1.0, math.max(0.72, w / 420));
    void dot(Offset c, double r, Color color, double alpha) {
      canvas.drawCircle(c, r, Paint()..color = fade(color, alpha * k));
    }

    void ring(Offset c, double r, Color color, double alpha, double stroke) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = fade(color, alpha * k),
      );
    }

    void diamond(Offset c, double r, Color color, double alpha) {
      final Path path = Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r, c.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = fade(color, alpha * k));
    }

    // 几何彩纸屑：集中在各页上、下与左右边缘，不压住正文与操作。
    dot(Offset(w - 36 * s, 24 * s), 8 * s, fizz.pop(0), 0.58);
    ring(Offset(w - 66 * s, 54 * s), 13 * s, fizz.pop(1), 0.55, 3 * s);
    diamond(Offset(w - 24 * s, 82 * s), 8 * s, fizz.pop(2), 0.55);
    dot(Offset(w - 92 * s, 22 * s), 4 * s, fizz.pop(3), 0.70);
    diamond(Offset(18 * s, h * 0.17), 7 * s, fizz.pop(1), 0.42);
    dot(Offset(11 * s, h * 0.235), 5 * s, fizz.pop(2), 0.48);
    ring(Offset(w - 17 * s, h * 0.43), 10 * s, fizz.pop(3), 0.42, 2.5 * s);
    dot(Offset(w - 30 * s, h * 0.76), 6 * s, fizz.pop(1), 0.46);
    diamond(Offset(24 * s, h * 0.82), 6 * s, fizz.pop(0), 0.40);
    ring(Offset(44 * s, h * 0.90), 9 * s, fizz.pop(3), 0.40, 2.2 * s);
  }

  @override
  bool shouldRepaint(covariant _FizzBackdropPainter oldDelegate) =>
      oldDelegate.fizz != fizz ||
      oldDelegate.dark != dark ||
      oldDelegate.intensity != intensity;
}

/// 四段汽水色带：用于卡片顶部 / 分组标题的多色分隔条。
class FizzRibbon extends StatelessWidget {
  const FizzRibbon({super.key, this.height = 6, this.radius = 99});

  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final AppFizzTheme? fizz = context.palette.fizz;
    if (fizz == null) {
      return const SizedBox.shrink();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Row(
          children: <Widget>[
            for (int i = 0; i < 4; i++)
              Expanded(
                flex: i.isEven ? 5 : 4,
                child: ColoredBox(color: fizz.pop(i)),
              ),
          ],
        ),
      ),
    );
  }
}

/// 主渐变细条：贴在顶栏底部，让每页页头都有汽水色的过渡。
class FizzGradientBar extends StatelessWidget {
  const FizzGradientBar({super.key, this.height = 3});

  final double height;

  @override
  Widget build(BuildContext context) {
    final AppFizzTheme? fizz = context.palette.fizz;
    if (fizz == null) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              fizz.gradient[0],
              fizz.gradient[1],
              fizz.gradient[fizz.gradient.length - 1],
              fizz.pop(1),
            ],
            stops: const <double>[0, 0.38, 0.72, 1],
          ),
        ),
        child: SizedBox(height: height, width: double.infinity),
      ),
    );
  }
}

/// 四枚汽水色圆点（可指定任意一套预设的色板），用于分组标题与色板预览。
class FizzDotRow extends StatelessWidget {
  const FizzDotRow({
    super.key,
    required this.colors,
    this.size = 8,
    this.overlap = 3,
  });

  final List<Color> colors;
  final double size;
  final double overlap;

  @override
  Widget build(BuildContext context) {
    final double step = size - overlap;
    final double width = colors.isEmpty ? 0 : size + step * (colors.length - 1);
    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        children: <Widget>[
          for (int i = 0; i < colors.length; i++)
            Positioned(
              left: i * step,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: colors[i],
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: context.palette.surface, width: 1.4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
