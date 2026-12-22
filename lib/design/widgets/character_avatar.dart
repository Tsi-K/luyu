import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';

/// 情景对话里的两方角色。所有笔画都由 Canvas 绘制，不依赖网络或额外图片资源。
enum DialogueAvatarRole { guest, guide }

/// 手绘感的小头像：草帽讲解员与戴遮阳帽的游客。
///
/// 用在对话气泡标题、情景头图和课程卡片，让「谁在问、谁在答」有一个稳定、
/// 亲切的视觉锚点。小尺寸下仍保留肤色、帽檐与领口的色块区分。
class CharacterAvatar extends StatelessWidget {
  const CharacterAvatar({
    super.key,
    required this.role,
    this.size = 32,
    this.showRing = true,
  });

  final DialogueAvatarRole role;
  final double size;
  final bool showRing;

  @override
  Widget build(BuildContext context) {
    final AppPaletteTokens tokens = _paletteFor(role, context);
    final String avatarLabel = role == DialogueAvatarRole.guide
        ? context.localized(
            '阿游 · 讲解方',
            'Guide · explains',
            'Pemandu · menerangkan',
          )
        : context.localized(
            '游客 · 提问方',
            'Visitor · asks',
            'Tetamu · bertanya',
          );
    return Semantics(
      image: true,
      label: avatarLabel,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _CharacterPainter(
            role: role,
            tokens: tokens,
            ring: showRing ? Theme.of(context).colorScheme.surface : null,
          ),
        ),
      ),
    );
  }
}

class AppPaletteTokens {
  const AppPaletteTokens({
    required this.background,
    required this.skin,
    required this.hair,
    required this.hat,
    required this.band,
    required this.cloth,
    required this.accent,
  });

  final Color background;
  final Color skin;
  final Color hair;
  final Color hat;
  final Color band;
  final Color cloth;
  final Color accent;
}

AppPaletteTokens _paletteFor(DialogueAvatarRole role, BuildContext context) {
  final bool dark = Theme.of(context).brightness == Brightness.dark;
  if (role == DialogueAvatarRole.guide) {
    return AppPaletteTokens(
      background: dark ? const Color(0xFF2B423A) : const Color(0xFFDCE9DF),
      skin: const Color(0xFFE8B486),
      hair: const Color(0xFF35261F),
      hat: const Color(0xFFD9A44A),
      band: const Color(0xFFC76545),
      cloth: const Color(0xFF2F7468),
      accent: const Color(0xFFF2C56F),
    );
  }
  return AppPaletteTokens(
    background: dark ? const Color(0xFF293B55) : const Color(0xFFDCE7F3),
    skin: const Color(0xFFF0C49E),
    hair: const Color(0xFF4A2E27),
    hat: const Color(0xFFE5D8BF),
    band: const Color(0xFF4C83A8),
    cloth: const Color(0xFFB45C4D),
    accent: const Color(0xFFFFFFFF),
  );
}

class _CharacterPainter extends CustomPainter {
  const _CharacterPainter({
    required this.role,
    required this.tokens,
    required this.ring,
  });

  final DialogueAvatarRole role;
  final AppPaletteTokens tokens;
  final Color? ring;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double r = s / 2;
    // 圆形底与留白描边，保证在浅色气泡与深色气泡上都不贴边。
    canvas.drawCircle(c, r, Paint()..color = tokens.background);
    canvas.save();
    canvas
        .clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r - 0.5)));

    final Paint skin = Paint()..color = tokens.skin;
    final Paint hair = Paint()..color = tokens.hair;
    final Paint hat = Paint()..color = tokens.hat;
    final Paint cloth = Paint()..color = tokens.cloth;
    final Paint ink = Paint()
      ..color = const Color(0xFF3A2A24)
      ..strokeWidth = math.max(1.2, s * 0.045)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // 肩颈与领口。
    final Rect shoulders =
        Rect.fromLTRB(s * 0.13, s * 0.73, s * 0.87, s * 1.04);
    canvas.drawOval(shoulders, cloth);
    if (role == DialogueAvatarRole.guide) {
      final Path collar = Path()
        ..moveTo(s * 0.36, s * 0.74)
        ..lineTo(s * 0.50, s * 0.90)
        ..lineTo(s * 0.64, s * 0.74);
      canvas.drawPath(
        collar,
        Paint()
          ..color = tokens.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, s * 0.05)
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      // 游客斜挎包带。
      canvas.drawLine(
        Offset(s * 0.25, s * 0.83),
        Offset(s * 0.72, s * 1.0),
        Paint()
          ..color = tokens.hat
          ..strokeWidth = math.max(2.0, s * 0.07)
          ..strokeCap = StrokeCap.round,
      );
    }

    // 脖子和耳朵。
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(s * 0.42, s * 0.60, s * 0.58, s * 0.78),
        Radius.circular(s * 0.07),
      ),
      skin,
    );
    canvas.drawCircle(Offset(s * 0.29, s * 0.49), s * 0.075, skin);
    canvas.drawCircle(Offset(s * 0.71, s * 0.49), s * 0.075, skin);

    // 脸与发型。
    canvas.drawOval(
      Rect.fromLTRB(s * 0.29, s * 0.25, s * 0.71, s * 0.68),
      skin,
    );
    final Path fringe = Path()
      ..moveTo(s * 0.29, s * 0.43)
      ..quadraticBezierTo(s * 0.30, s * 0.20, s * 0.51, s * 0.22)
      ..quadraticBezierTo(s * 0.72, s * 0.20, s * 0.71, s * 0.44)
      ..quadraticBezierTo(s * 0.62, s * 0.32, s * 0.52, s * 0.34)
      ..quadraticBezierTo(s * 0.40, s * 0.31, s * 0.29, s * 0.43)
      ..close();
    canvas.drawPath(fringe, hair);

    // 眼睛：弯弯的笑眼和小高光。
    final double eyeY = s * 0.48;
    for (final double x in <double>[0.42, 0.58]) {
      canvas.drawCircle(
          Offset(s * x, eyeY), s * 0.027, ink..style = PaintingStyle.fill);
      canvas.drawCircle(
        Offset(s * (x - 0.009), eyeY - s * 0.012),
        s * 0.009,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }
    ink.style = PaintingStyle.stroke;
    // 鼻子与微笑。
    final Path smile = Path()
      ..moveTo(s * 0.43, s * 0.575)
      ..quadraticBezierTo(s * 0.50, s * 0.625, s * 0.58, s * 0.575);
    canvas.drawPath(smile, ink);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(s * 0.50, s * 0.53), radius: s * 0.07),
      math.pi * 0.30,
      math.pi * 0.35,
      false,
      Paint()
        ..color = tokens.skin.withValues(alpha: 0.0)
        ..style = PaintingStyle.stroke,
    );
    // 腮红。
    final Paint blush = Paint()..color = const Color(0x55D87A6A);
    canvas.drawOval(
      Rect.fromCircle(center: Offset(s * 0.36, s * 0.56), radius: s * 0.045),
      blush,
    );
    canvas.drawOval(
      Rect.fromCircle(center: Offset(s * 0.64, s * 0.56), radius: s * 0.045),
      blush,
    );

    // 帽子：讲解员是宽檐草帽；游客是软遮阳帽。
    if (role == DialogueAvatarRole.guide) {
      final Path crown = Path()
        ..moveTo(s * 0.32, s * 0.31)
        ..quadraticBezierTo(s * 0.36, s * 0.07, s * 0.51, s * 0.10)
        ..quadraticBezierTo(s * 0.65, s * 0.08, s * 0.69, s * 0.31)
        ..close();
      canvas.drawPath(crown, hat);
      canvas.drawOval(
        Rect.fromLTRB(s * 0.15, s * 0.25, s * 0.85, s * 0.37),
        hat,
      );
      canvas.drawLine(
        Offset(s * 0.33, s * 0.275),
        Offset(s * 0.68, s * 0.275),
        Paint()
          ..color = tokens.band
          ..strokeWidth = math.max(2, s * 0.055),
      );
    } else {
      final Path brim = Path()
        ..moveTo(s * 0.12, s * 0.34)
        ..quadraticBezierTo(s * 0.50, s * 0.20, s * 0.88, s * 0.34)
        ..quadraticBezierTo(s * 0.50, s * 0.40, s * 0.12, s * 0.34)
        ..close();
      canvas.drawPath(brim, hat);
      final Path crown = Path()
        ..moveTo(s * 0.32, s * 0.32)
        ..quadraticBezierTo(s * 0.38, s * 0.12, s * 0.52, s * 0.14)
        ..quadraticBezierTo(s * 0.64, s * 0.14, s * 0.68, s * 0.32)
        ..close();
      canvas.drawPath(crown, hat);
      canvas.drawLine(
        Offset(s * 0.32, s * 0.30),
        Offset(s * 0.68, s * 0.30),
        Paint()
          ..color = tokens.band
          ..strokeWidth = math.max(2, s * 0.06),
      );
    }
    canvas.restore();

    // 外圈细描边。
    if (ring != null) {
      canvas.drawCircle(
        c,
        r - 0.6,
        Paint()
          ..color = ring!
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, s * 0.045),
      );
    }
    canvas.drawCircle(
      c,
      r - 0.6,
      Paint()
        ..color = const Color(0x22000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _CharacterPainter oldDelegate) {
    return oldDelegate.role != role ||
        oldDelegate.tokens.background != tokens.background ||
        oldDelegate.ring != ring;
  }
}
