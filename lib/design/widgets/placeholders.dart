import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens.dart';

/// ============================================================================
/// 占位视觉素材（全部由代码绘制，不含任何外部图片）
/// ============================================================================
/// 后续接入真实插画时，只需把这些 widget 的实现替换为 Image.asset 即可，
/// 调用方无需改动。替换位置见 docs/ASSETS.md。
/// ============================================================================

/// 品牌标记：v0.9.8 起使用随包的「南洋手帖」方印 PNG（深玉 + 暖金 + 浪纹）；
/// 资源不可用时回退到代码绘制的同构图，页面布局尺寸保持不变。
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44, this.tone});

  final double size;
  final CoverTone? tone;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.27),
      child: Image.asset(
        'assets/images/travel/brand-mark.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => _paintedMark(),
      ),
    );
  }

  Widget _paintedMark() {
    final CoverTone t = tone ?? CoverPalette.teal;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[t.base, t.deep],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: CustomPaint(painter: _BrandPainter()),
    );
  }
}

class _BrandPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    canvas.drawCircle(
      Offset(w * 0.68, h * 0.33),
      w * 0.11,
      Paint()..color = const Color(0xFFEBD3A6),
    );

    final Paint wave = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.055
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFFFFF);

    for (int i = 0; i < 2; i++) {
      final double y = h * (0.62 + i * 0.16);
      final Path p = Path()..moveTo(w * 0.2, y);
      p.quadraticBezierTo(w * 0.35, y - h * 0.08, w * 0.5, y);
      p.quadraticBezierTo(w * 0.65, y + h * 0.08, w * 0.8, y);
      canvas.drawPath(
        p,
        wave
          ..color = i == 0 ? const Color(0xFFFFFFFF) : const Color(0x99FFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(_BrandPainter oldDelegate) => false;
}

/// 场景封面占位图。用 6 种几何母题 + 6 组色阶生成不重复的「抽象版画」，
/// 让课程列表一眼能分辨，又不至于变成彩色贴纸。
class SceneCover extends StatelessWidget {
  const SceneCover({
    super.key,
    required this.tone,
    this.variant = 0,
    this.height = 120,
    this.width,
    this.radius = AppRadius.md,
    this.child,
  });

  final CoverTone tone;
  final int variant;
  final double height;
  final double? width;
  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _CoverPainter(tone: tone, variant: variant),
          child: child,
        ),
      ),
    );
  }
}

class _CoverPainter extends CustomPainter {
  _CoverPainter({required this.tone, required this.variant});

  final CoverTone tone;
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 1 || size.height <= 1) {
      return;
    }
    final Rect rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[tone.base, tone.deep],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipRect(rect);
    final Paint white = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final Paint solid = Paint()..style = PaintingStyle.fill;

    switch (variant % 6) {
      case 0:
        // 罗盘同心弧
        final Offset c = Offset(size.width * 0.18, size.height * 1.05);
        for (int i = 1; i <= 5; i++) {
          final double r = size.height * 0.28 * i;
          canvas.drawArc(
            Rect.fromCircle(center: c, radius: r),
            -math.pi / 2,
            math.pi / 1.4,
            false,
            white..color = fade(Colors.white, 0.16 - i * 0.02),
          );
        }
        break;
      case 1:
        // 海面波纹
        for (int i = 0; i < 6; i++) {
          final double y = size.height * (0.22 + i * 0.14);
          final Path p = Path()..moveTo(-10, y);
          final double amp = size.height * 0.045;
          for (double x = 0; x < size.width + 40; x += size.width / 3) {
            p.quadraticBezierTo(
              x + size.width / 6,
              y + ((x / size.width).round().isEven ? amp : -amp),
              x + size.width / 3,
              y,
            );
          }
          canvas.drawPath(
            p,
            white..color = fade(Colors.white, 0.09 + i * 0.015),
          );
        }
        break;
      case 2:
        // 蜡染斜纹 + 点阵
        final Paint hatch = Paint()
          ..color = fade(Colors.white, 0.10)
          ..strokeWidth = 1;
        for (double x = -size.height; x < size.width; x += 9) {
          canvas.drawLine(
            Offset(x, size.height),
            Offset(x + size.height, 0),
            hatch,
          );
        }
        solid.color = fade(const Color(0xFFEBD3A6), 0.55);
        for (int r = 0; r < 3; r++) {
          for (int c = 0; c < 5; c++) {
            canvas.drawCircle(
              Offset(
                size.width * 0.14 + c * size.width * 0.18,
                size.height * 0.26 + r * size.height * 0.26,
              ),
              1.6,
              solid,
            );
          }
        }
        break;
      case 3:
        // Kawung 交叠圆
        for (int r = 0; r < 3; r++) {
          for (int c = 0; c < 4; c++) {
            canvas.drawCircle(
              Offset(
                size.width * 0.12 + c * size.width * 0.26,
                size.height * 0.2 + r * size.height * 0.34,
              ),
              size.height * 0.19,
              white..color = fade(Colors.white, 0.10),
            );
          }
        }
        break;
      case 4:
        // 棕榈叶弧
        final Offset base = Offset(size.width * 0.3, size.height * 0.95);
        for (int i = 0; i < 4; i++) {
          final double r = size.height * (0.42 + i * 0.16);
          canvas.drawArc(
            Rect.fromCircle(center: base, radius: r),
            -math.pi * 0.62,
            math.pi * 0.42,
            false,
            white..color = fade(Colors.white, 0.14 - i * 0.02),
          );
        }
        solid.color = fade(const Color(0xFFEBD3A6), 0.5);
        canvas.drawCircle(
          Offset(size.width * 0.78, size.height * 0.24),
          size.height * 0.055,
          solid,
        );
        break;
      default:
        // 竖向织纹
        for (int i = 0; i < 8; i++) {
          final double x = size.width * (0.08 + i * 0.12);
          canvas.drawLine(
            Offset(x, size.height * 0.12),
            Offset(x, size.height * 0.88),
            white..color = fade(Colors.white, i.isEven ? 0.16 : 0.07),
          );
        }
    }
    canvas.restore();

    // 底部压暗，保证叠加文字可读
    final Rect bottom =
        Rect.fromLTWH(0, size.height * 0.55, size.width, size.height * 0.45);
    canvas.drawRect(
      bottom,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[fade(Colors.black, 0), fade(Colors.black, 0.28)],
        ).createShader(bottom),
    );
  }

  @override
  bool shouldRepaint(_CoverPainter oldDelegate) =>
      oldDelegate.tone != tone || oldDelegate.variant != variant;
}

/// 头像占位：底色 + 姓名首字母（中文取首字）。
class AvatarMark extends StatelessWidget {
  const AvatarMark({
    super.key,
    required this.initials,
    this.size = 44,
    this.toneIndex = 0,
  });

  final String initials;
  final double size;
  final int toneIndex;

  @override
  Widget build(BuildContext context) {
    final CoverTone t = CoverPalette.byIndex(toneIndex);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[t.base, t.deep],
        ),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// 蜡染底纹：极低对比度的几何母题，铺在引导页 / 焦点卡背后。
/// 直接使用会干扰阅读，所以只在大色块的留白处出现。
class BatikBackdrop extends StatelessWidget {
  const BatikBackdrop({
    super.key,
    this.color,
    this.opacity = 0.06,
    this.spacing = 34,
  });

  final Color? color;
  final double opacity;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BatikPainter(
        color: color ?? context.palette.primary,
        opacity: opacity,
        spacing: spacing,
      ),
    );
  }
}

class _BatikPainter extends CustomPainter {
  _BatikPainter({
    required this.color,
    required this.opacity,
    required this.spacing,
  });

  final Color color;
  final double opacity;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = fade(color, opacity);

    int row = 0;
    for (double y = 0; y < size.height + spacing; y += spacing) {
      final double offset = row.isEven ? 0 : spacing / 2;
      for (double x = -spacing; x < size.width + spacing; x += spacing) {
        final Offset c = Offset(x + offset, y);
        final Path diamond = Path()
          ..moveTo(c.dx, c.dy - spacing * 0.30)
          ..lineTo(c.dx + spacing * 0.30, c.dy)
          ..lineTo(c.dx, c.dy + spacing * 0.30)
          ..lineTo(c.dx - spacing * 0.30, c.dy)
          ..close();
        canvas.drawPath(diamond, stroke);
        canvas.drawCircle(
          c,
          spacing * 0.055,
          Paint()..color = fade(color, opacity * 0.8),
        );
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(_BatikPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.opacity != opacity ||
      oldDelegate.spacing != spacing;
}
