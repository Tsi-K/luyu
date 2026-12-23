import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';

String ayouText(BuildContext context, String zh, String en, String ms) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 阿游的三种表情：平时微笑、开心眯眼、思考时抬眼。
///
/// 没有常驻循环动画：表情只跟界面状态切换，避免抢走题目与对话的注意力。
enum AyouMood { idle, happy, thinking }

/// 阿游：会三语提示的本地小导游。
///
/// 角色完全由 Canvas 绘制，不依赖图片或字体图标，放大到欢迎页、缩小到
/// 聊天气泡旁都保持同一套轮廓：宽檐草帽、帽带上的鸡蛋花与飘带、栗色短发、
/// 绿松石色马甲和胸前的黄铜导游针。底色与描边取自当前主题，人物固有色
/// 取自插画色阶 [CoverPalette]，因此明暗主题下仍是同一位阿游。
class AyouMascot extends StatelessWidget {
  const AyouMascot({
    super.key,
    this.size = 58,
    this.mood = AyouMood.idle,
  });

  final double size;
  final AyouMood mood;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AyouPainter(
          frame: p.primarySoft,
          halo: Color.lerp(
            p.primarySoft,
            CoverPalette.sand.wash,
            p.isDark ? 0.12 : 0.48,
          )!,
          rim: fade(p.primary, p.isDark ? 0.5 : 0.24),
          mood: mood,
        ),
      ),
    );
  }
}

/// 100 × 100 的逻辑画布，再按实际尺寸整体缩放；所有细节都用矢量路径，
/// 因此在 28px 的消息头像和 160px 的欢迎页插画上都不会糊。
class _AyouPainter extends CustomPainter {
  const _AyouPainter({
    required this.frame,
    required this.halo,
    required this.rim,
    required this.mood,
  });

  final Color frame;
  final Color halo;
  final Color rim;
  final AyouMood mood;

  static final Color _hair =
      Color.lerp(CoverPalette.clay.deep, CoverPalette.indigo.deep, 0.42)!;
  static final Color _skin =
      Color.lerp(CoverPalette.sand.wash, CoverPalette.sand.base, 0.42)!;
  static final Color _skinShade =
      Color.lerp(CoverPalette.sand.base, CoverPalette.clay.base, 0.22)!;
  static final Color _ink =
      Color.lerp(CoverPalette.clay.deep, CoverPalette.indigo.deep, 0.58)!;
  static final Color _cream = CoverPalette.sand.wash;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = math.min(size.width, size.height);
    if (side <= 0) {
      return;
    }
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side / 100);

    final Path clip = Path()
      ..addOval(Rect.fromCircle(center: const Offset(50, 50), radius: 49.2));
    canvas.save();
    canvas.clipPath(clip);
    canvas.drawCircle(const Offset(50, 50), 50, Paint()..color = frame);
    // 人物背后一轮柔和的日光，让草帽与脸从底色里托出来。
    canvas.drawCircle(const Offset(50, 48), 34, Paint()..color = halo);
    _paintBackgroundAccents(canvas);
    _paintHairBack(canvas);
    _paintTorso(canvas);
    _paintFace(canvas);
    _paintHat(canvas);
    canvas.restore();

    canvas.drawCircle(
      const Offset(50, 50),
      49.1,
      Paint()
        ..color = rim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.restore();
  }

  void _paintBackgroundAccents(Canvas canvas) {
    // 两道克制的同心弧线像地图上的经纬圈，不抢人物轮廓。
    final Paint arc = Paint()
      ..color = fade(CoverPalette.teal.deep, 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(50, 48), radius: 37.5),
      math.pi * 0.12,
      math.pi * 0.28,
      false,
      arc,
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(50, 48), radius: 37.5),
      math.pi * 0.60,
      math.pi * 0.28,
      false,
      arc,
    );
  }

  void _paintHairBack(Canvas canvas) {
    final Paint hair = Paint()..color = _hair;
    // 齐肩短发在两侧各留一个小弧度，让轮廓不像一颗光溜溜的蛋。
    final Path bob = Path()
      ..moveTo(27.4, 65.5)
      ..cubicTo(23.6, 55.0, 25.4, 39.0, 36.0, 33.4)
      ..cubicTo(44.0, 29.0, 59.0, 29.6, 67.4, 35.4)
      ..cubicTo(75.6, 42.0, 77.0, 56.0, 72.8, 67.0)
      ..lineTo(74.6, 75.2)
      ..cubicTo(72.2, 80.0, 66.2, 79.2, 63.0, 74.6)
      ..lineTo(37.0, 74.6)
      ..cubicTo(33.8, 79.2, 27.8, 80.0, 25.4, 75.2)
      ..close();
    canvas.drawPath(bob, hair);
    canvas.drawPath(
      Path()
        ..moveTo(29.2, 55.2)
        ..quadraticBezierTo(27.5, 63.2, 30.0, 70.6),
      Paint()
        ..color = fade(_cream, 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintTorso(Canvas canvas) {
    final Paint teal = Paint()..color = CoverPalette.teal.base;
    final Path torso = Path()
      ..moveTo(18.5, 104)
      ..cubicTo(18.8, 92.0, 28.0, 84.8, 39.0, 81.0)
      ..quadraticBezierTo(50.0, 84.6, 61.0, 81.0)
      ..cubicTo(72.0, 84.8, 81.2, 92.0, 81.5, 104)
      ..close();
    canvas.drawPath(torso, teal);
    // 右肩压一层深松石，衣服有体积但不靠渐变。
    canvas.drawPath(
      Path()
        ..moveTo(61.0, 81.0)
        ..cubicTo(72.0, 84.8, 81.2, 92.0, 81.5, 104)
        ..lineTo(69.0, 104)
        ..cubicTo(68.4, 94.0, 65.0, 87.2, 57.4, 82.6)
        ..close(),
      Paint()..color = fade(CoverPalette.teal.deep, 0.42),
    );
    // 左肩的窄高光像织物的受光面。
    canvas.drawPath(
      Path()
        ..moveTo(25.2, 97.0)
        ..cubicTo(27.6, 90.0, 32.0, 85.8, 37.4, 83.8),
      Paint()
        ..color = fade(CoverPalette.teal.wash, 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round,
    );
    // 米白衬衫领口与颈部。
    canvas.drawPath(
      Path()
        ..moveTo(38.0, 79.8)
        ..lineTo(62.0, 79.8)
        ..lineTo(50.0, 96.0)
        ..close(),
      Paint()..color = _cream,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(50, 81.6),
        width: 13.6,
        height: 18.2,
      ),
      Paint()..color = _skinShade,
    );
    // 衬衫折线，给 V 领一点层次。
    final Paint fold = Paint()
      ..color = fade(CoverPalette.sand.deep, 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(42.0, 80.8)
        ..quadraticBezierTo(46.4, 84.0, 49.0, 89.4),
      fold,
    );
    canvas.drawPath(
      Path()
        ..moveTo(58.0, 80.8)
        ..quadraticBezierTo(53.6, 84.0, 51.0, 89.4),
      fold,
    );
    // 黄铜纽扣与胸前的导游针。
    canvas.drawCircle(
      const Offset(50, 96.7),
      1.55,
      Paint()..color = CoverPalette.sand.base,
    );
    canvas.drawCircle(
      const Offset(36.7, 91.4),
      2.7,
      Paint()..color = CoverPalette.sand.wash,
    );
    canvas.drawCircle(
      const Offset(36.7, 91.4),
      1.05,
      Paint()..color = CoverPalette.clay.base,
    );
  }

  void _paintFace(Canvas canvas) {
    final Paint skin = Paint()..color = _skin;
    // 耳朵与小小的金色耳钉。
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(31.4, 63.8), width: 6.2, height: 8.0),
      skin,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(68.6, 63.8), width: 6.2, height: 8.0),
      skin,
    );
    canvas.drawCircle(
      const Offset(31.7, 68.2),
      1.25,
      Paint()..color = CoverPalette.sand.base,
    );
    canvas.drawCircle(
      const Offset(68.3, 68.2),
      1.25,
      Paint()..color = CoverPalette.sand.base,
    );
    // 脸颊略宽、下巴圆润，接近手绘旅行徽章的比例。
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(50, 62.0),
        width: 37.0,
        height: 39.0,
      ),
      skin,
    );
    final Paint hair = Paint()..color = _hair;
    // 两缕侧分刘海从草帽下探出来，包住额角。
    canvas.drawPath(
      Path()
        ..moveTo(32.2, 53.0)
        ..cubicTo(28.5, 48.5, 28.8, 42.5, 33.5, 38.8)
        ..cubicTo(40.0, 35.2, 48.5, 37.4, 54.5, 42.0)
        ..cubicTo(46.5, 40.8, 40.5, 43.5, 37.2, 49.3)
        ..cubicTo(36.0, 51.8, 34.2, 52.8, 32.2, 53.0)
        ..close(),
      hair,
    );
    canvas.drawPath(
      Path()
        ..moveTo(68.0, 53.0)
        ..cubicTo(71.7, 48.5, 71.3, 43.0, 67.2, 39.4)
        ..cubicTo(61.5, 36.0, 55.5, 37.1, 51.0, 40.4)
        ..cubicTo(58.5, 40.4, 64.0, 44.0, 66.5, 50.0)
        ..cubicTo(67.0, 51.5, 67.3, 52.5, 68.0, 53.0)
        ..close(),
      hair,
    );
    canvas.drawPath(
      Path()
        ..moveTo(35.2, 47.4)
        ..quadraticBezierTo(38.6, 42.2, 44.3, 40.8),
      Paint()
        ..color = fade(_cream, 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    // 腮红。
    final Paint blush = Paint()
      ..color = fade(
        CoverPalette.clay.base,
        mood == AyouMood.happy ? 0.42 : 0.30,
      );
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(37.0, 68.5), width: 6.6, height: 3.4),
      blush,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(63.0, 68.5), width: 6.6, height: 3.4),
      blush,
    );

    _paintEyes(canvas);

    // 小鼻尖。
    canvas.drawPath(
      Path()
        ..moveTo(49.1, 66.3)
        ..quadraticBezierTo(50.3, 68.0, 51.8, 66.4),
      Paint()
        ..color = fade(CoverPalette.sand.deep, 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );
    _paintMouth(canvas);
  }

  void _paintEyes(Canvas canvas) {
    final Paint brow = Paint()
      ..color = fade(_hair, 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final Paint dark = Paint()..color = _ink;
    final Paint glint = Paint()..color = _cream;
    if (mood == AyouMood.happy) {
      // 开心时眼睛弯成两道小月牙。
      final Paint crescent = Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(
        Path()
          ..moveTo(38.4, 62.2)
          ..quadraticBezierTo(41.5, 57.8, 44.6, 62.2),
        crescent,
      );
      canvas.drawPath(
        Path()
          ..moveTo(55.4, 62.2)
          ..quadraticBezierTo(58.5, 57.8, 61.6, 62.2),
        crescent,
      );
      canvas.drawPath(
        Path()
          ..moveTo(38.3, 53.7)
          ..quadraticBezierTo(41.4, 52.0, 44.6, 53.5),
        brow,
      );
      canvas.drawPath(
        Path()
          ..moveTo(55.4, 53.5)
          ..quadraticBezierTo(58.6, 52.0, 61.7, 53.7),
        brow,
      );
      return;
    }
    final bool thinking = mood == AyouMood.thinking;
    final double dx = thinking ? 0.45 : 0.0;
    final double dy = thinking ? -0.55 : 0.0;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(41.6 + dx, 61.3 + dy),
        width: 5.4,
        height: thinking ? 6.2 : 6.6,
      ),
      dark,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(58.4 + dx, 61.3 + dy),
        width: 5.4,
        height: thinking ? 6.2 : 6.6,
      ),
      dark,
    );
    final double glintLift = thinking ? 0.55 : 0.0;
    canvas.drawCircle(
      Offset(40.4 + dx, 59.7 + dy - glintLift),
      1.35,
      glint,
    );
    canvas.drawCircle(
      Offset(57.2 + dx, 59.7 + dy - glintLift),
      1.35,
      glint,
    );
    final Paint softGlint = Paint()..color = fade(_cream, 0.62);
    canvas.drawCircle(Offset(42.7 + dx, 63.0 + dy), 0.6, softGlint);
    canvas.drawCircle(Offset(59.5 + dx, 63.0 + dy), 0.6, softGlint);
    if (thinking) {
      // 一边眉毛轻轻挑起，像在认真听题。
      canvas.drawPath(
        Path()
          ..moveTo(38.2, 53.2)
          ..quadraticBezierTo(41.3, 50.9, 44.7, 52.5),
        brow,
      );
      canvas.drawPath(
        Path()
          ..moveTo(55.8, 54.0)
          ..quadraticBezierTo(58.9, 52.8, 62.0, 54.1),
        brow,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(38.3, 54.0)
          ..quadraticBezierTo(41.4, 52.4, 44.6, 53.9),
        brow,
      );
      canvas.drawPath(
        Path()
          ..moveTo(55.4, 53.9)
          ..quadraticBezierTo(58.6, 52.4, 61.7, 54.0),
        brow,
      );
    }
  }

  void _paintMouth(Canvas canvas) {
    if (mood == AyouMood.happy) {
      final Path openSmile = Path()
        ..moveTo(43.8, 70.4)
        ..quadraticBezierTo(50.0, 72.2, 56.2, 70.4)
        ..quadraticBezierTo(54.2, 77.0, 50.0, 77.6)
        ..quadraticBezierTo(45.8, 77.0, 43.8, 70.4)
        ..close();
      canvas.drawPath(openSmile, Paint()..color = CoverPalette.clay.deep);
      canvas.save();
      canvas.clipPath(openSmile);
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(50.0, 75.9),
          width: 5.6,
          height: 2.6,
        ),
        Paint()..color = fade(CoverPalette.clay.wash, 0.82),
      );
      canvas.restore();
      return;
    }
    if (mood == AyouMood.thinking) {
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(50.4, 72.3),
          width: 3.4,
          height: 4.4,
        ),
        Paint()..color = CoverPalette.clay.deep,
      );
      return;
    }
    canvas.drawPath(
      Path()
        ..moveTo(44.4, 71.2)
        ..quadraticBezierTo(50.0, 76.1, 55.6, 71.2),
      Paint()
        ..color = CoverPalette.clay.deep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintHat(Canvas canvas) {
    final Color sandBase = CoverPalette.sand.base;
    final Color sandDeep = CoverPalette.sand.deep;
    // 宽而微翘的草帽檐：先铺深色底，再覆盖受光面，留出下缘的自然阴影。
    final Path brim = Path()
      ..moveTo(9.8, 38.7)
      ..cubicTo(10.2, 32.4, 30.0, 28.8, 50.0, 28.8)
      ..cubicTo(70.0, 28.8, 89.8, 32.4, 90.2, 38.7)
      ..cubicTo(89.8, 45.3, 69.0, 48.6, 50.0, 48.6)
      ..cubicTo(31.0, 48.6, 10.2, 45.3, 9.8, 38.7)
      ..close();
    canvas.drawPath(brim, Paint()..color = sandDeep);
    canvas.save();
    canvas.clipPath(brim);
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(50.0, 37.3),
        width: 82.0,
        height: 19.0,
      ),
      Paint()..color = sandBase,
    );
    // 编织压线的节奏很轻：远看只是帽檐上的一圈纹理。
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(50.0, 37.2),
        width: 74.0,
        height: 15.0,
      ),
      Paint()
        ..color = fade(sandDeep, 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    final Paint weave = Paint()
      ..color = fade(sandDeep, 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(15.0, 39.0)
        ..quadraticBezierTo(17.3, 41.0, 20.8, 42.4),
      weave,
    );
    canvas.drawPath(
      Path()
        ..moveTo(18.8, 35.0)
        ..quadraticBezierTo(21.8, 36.6, 24.6, 39.1),
      weave,
    );
    canvas.drawPath(
      Path()
        ..moveTo(85.0, 39.0)
        ..quadraticBezierTo(82.7, 41.0, 79.2, 42.4),
      weave,
    );
    canvas.drawPath(
      Path()
        ..moveTo(81.2, 35.0)
        ..quadraticBezierTo(78.2, 36.6, 75.4, 39.1),
      weave,
    );
    canvas.drawPath(
      Path()
        ..moveTo(15.6, 35.8)
        ..quadraticBezierTo(26.5, 30.9, 43.0, 30.1),
      Paint()
        ..color = fade(_cream, 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    // 帽冠落在帽檐上的影子。
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(50.7, 36.2),
        width: 40.0,
        height: 6.6,
      ),
      Paint()..color = fade(sandDeep, 0.46),
    );
    final Path crown = Path()
      ..moveTo(32.2, 36.0)
      ..cubicTo(32.0, 28.8, 35.4, 22.6, 39.3, 17.8)
      ..cubicTo(42.2, 14.3, 57.8, 14.3, 60.7, 17.8)
      ..cubicTo(64.6, 22.6, 68.0, 28.8, 67.8, 36.0)
      ..close();
    canvas.drawPath(crown, Paint()..color = sandBase);
    canvas.save();
    canvas.clipPath(crown);
    // 帽冠右侧的暗面。
    canvas.drawPath(
      Path()
        ..moveTo(55.0, 13.5)
        ..cubicTo(61.4, 20.5, 65.2, 28.0, 65.6, 36.5)
        ..lineTo(60.2, 36.5)
        ..cubicTo(60.4, 28.8, 58.2, 21.0, 52.0, 14.2)
        ..close(),
      Paint()..color = fade(sandDeep, 0.30),
    );
    // 赤陶帽带与两道浅金织线。
    canvas.drawRect(
      const Rect.fromLTWH(28.0, 29.4, 44.0, 7.4),
      Paint()..color = CoverPalette.clay.base,
    );
    canvas.drawRect(
      const Rect.fromLTWH(28.0, 29.4, 44.0, 1.3),
      Paint()..color = fade(_cream, 0.86),
    );
    canvas.drawRect(
      const Rect.fromLTWH(28.0, 33.1, 44.0, 0.8),
      Paint()..color = fade(_cream, 0.36),
    );
    canvas.restore();
    canvas.drawPath(
      Path()
        ..moveTo(37.5, 28.2)
        ..cubicTo(38.3, 23.4, 40.4, 19.5, 43.8, 16.8),
      Paint()
        ..color = fade(_cream, 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    // 帽带右侧被海风吹起的两条赤陶飘带。
    canvas.drawPath(
      Path()
        ..moveTo(66.7, 33.0)
        ..cubicTo(70.0, 36.2, 72.3, 40.2, 73.2, 44.5)
        ..cubicTo(70.3, 42.4, 67.2, 38.8, 64.6, 34.8)
        ..close(),
      Paint()..color = CoverPalette.clay.deep,
    );
    canvas.drawPath(
      Path()
        ..moveTo(66.8, 32.5)
        ..cubicTo(71.0, 33.8, 75.0, 36.6, 77.2, 40.2)
        ..cubicTo(73.7, 39.2, 69.9, 37.2, 65.7, 34.2)
        ..close(),
      Paint()..color = CoverPalette.clay.base,
    );
    canvas.drawCircle(
      const Offset(66.6, 32.8),
      2.05,
      Paint()..color = CoverPalette.clay.base,
    );

    _paintFlower(canvas, const Offset(35.4, 30.6));
  }

  void _paintFlower(Canvas canvas, Offset center) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    // 两片小小绿叶把鸡蛋花别在帽带上。
    final Paint leaf = Paint()..color = CoverPalette.teal.base;
    canvas.save();
    canvas.rotate(-0.72);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(6.5, 0.8), width: 7.4, height: 3.0),
      leaf,
    );
    canvas.restore();
    canvas.save();
    canvas.rotate(0.72);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-6.5, 1.0), width: 6.6, height: 2.8),
      leaf,
    );
    canvas.restore();
    final Paint petal = Paint()..color = CoverPalette.sand.wash;
    for (int i = 0; i < 5; i++) {
      canvas.save();
      canvas.rotate(-math.pi / 2 + i * 2 * math.pi / 5);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -3.8), width: 4.8, height: 6.4),
        petal,
      );
      canvas.restore();
    }
    canvas.drawCircle(
      Offset.zero,
      1.8,
      Paint()..color = CoverPalette.sand.base,
    );
    canvas.drawCircle(
      Offset.zero,
      0.8,
      Paint()..color = CoverPalette.clay.base,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AyouPainter old) =>
      old.frame != frame ||
      old.halo != halo ||
      old.rim != rim ||
      old.mood != mood;
}

/// 挂在页面最上层的浮层：把 [AyouDock] 放进任意带约束的 Stack 顶层。
///
/// 默认停在左下角；可拖动，松手吸附到最近的左右边缘。位置只保留在当前
/// 页面会话，不写业务数据。伴学内容完全来自传进来的 [hint]，不在此处
/// 伪造学习进度。
class AyouDockLayer extends StatefulWidget {
  const AyouDockLayer({super.key, required this.hint, this.bottomInset = 0});

  final L10nText hint;

  /// 为页面底部的站点详情卡留出空间，让阿游停在底栏之上而不遮字。
  final double bottomInset;

  @override
  State<AyouDockLayer> createState() => _AyouDockLayerState();
}

class _AyouDockLayerState extends State<AyouDockLayer> {
  static const double _dockWidth = 64;
  static const double _dockHeight = 68;
  static const double _edge = 12;

  double? _left;
  double? _top;
  bool _dragging = false;

  void _open(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (BuildContext ctx) => _AyouSheet(hint: widget.hint),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxLeft =
            math.max(_edge, constraints.maxWidth - _dockWidth - _edge);
        final double topLimit = AppSpace.x4l;
        final double maxTop = math.max(
            topLimit,
            constraints.maxHeight -
                _dockHeight -
                AppSpace.x2l -
                widget.bottomInset);
        final double left = (_left ?? _edge).clamp(_edge, maxLeft).toDouble();
        final double top = (_top ?? maxTop).clamp(topLimit, maxTop).toDouble();
        return Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            AnimatedPositioned(
              duration:
                  _dragging || reduceMotion ? Duration.zero : AppMotion.base,
              curve: AppMotion.enter,
              left: left,
              top: top,
              width: _dockWidth,
              height: _dockHeight,
              child: Semantics(
                button: true,
                label: ayouText(
                  context,
                  '阿游伴学：卡住了？点我问一句',
                  'Ayou study buddy. Stuck? Tap for a hint.',
                  'Rakan belajar Ayou. Terhenti? Ketik untuk petunjuk.',
                ),
                child: GestureDetector(
                  key: const ValueKey<String>('ayou.dock'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _open(context),
                  onPanStart: (DragStartDetails _) {
                    setState(() {
                      _dragging = true;
                      _left = left;
                      _top = top;
                    });
                  },
                  onPanUpdate: (DragUpdateDetails details) {
                    setState(() {
                      _left = ((_left ?? left) + details.delta.dx)
                          .clamp(_edge, maxLeft)
                          .toDouble();
                      _top = ((_top ?? top) + details.delta.dy)
                          .clamp(topLimit, maxTop)
                          .toDouble();
                    });
                  },
                  onPanEnd: (DragEndDetails _) {
                    final double current = _left ?? left;
                    setState(() {
                      _dragging = false;
                      _left = current < (maxLeft + _edge) / 2 ? _edge : maxLeft;
                    });
                  },
                  onPanCancel: () {
                    setState(() => _dragging = false);
                  },
                  child: const _AyouDockVisual(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AyouDockVisual extends StatelessWidget {
  const _AyouDockVisual();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: <Widget>[
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: AppShadow.of(context, level: 2),
          ),
          child: const AyouMascot(size: 54),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.sm, vertical: 2),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: p.line, width: AppStroke.hair),
              ),
              child: Text(
                ayouText(context, '阿游', 'Ayou', 'Ayou'),
                style: context.tt.labelSmall?.copyWith(
                  color: p.primary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                  height: 1.25,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AyouSheet extends StatefulWidget {
  const _AyouSheet({required this.hint});

  final L10nText hint;

  @override
  State<_AyouSheet> createState() => _AyouSheetState();
}

class _AyouSheetState extends State<_AyouSheet> {
  late AppLanguage _hintLanguage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hintLanguage =
        context.language == AppLanguage.ms ? AppLanguage.ms : context.language;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.page,
          AppSpace.md,
          AppSpace.page,
          AppSpace.x2l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.xl),
            Row(
              children: <Widget>[
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: p.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const AyouMascot(size: 62),
                ),
                const SizedBox(width: AppSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        ayouText(context, '阿游伴学', 'Learn with Ayou',
                            'Belajar bersama Ayou'),
                        style: context.tt.titleLarge?.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ayouText(
                          context,
                          '你的本地导游搭档 · 中文 / English / BM',
                          'Your local guide partner · 中文 / English / BM',
                          'Rakan pemandu tempatan anda · 中文 / English / BM',
                        ),
                        style: context.tt.bodySmall
                            ?.copyWith(color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xl),
            Text(
              ayouText(
                context,
                '“别急着一次说对，先把客人这句话接住。”',
                '“You don’t have to get it perfect. Start by catching what the guest just said.”',
                '“Tidak perlu terus betul. Mulakan dengan memahami apa yang tetamu baru katakan.”',
              ),
              style: context.tt.bodyLarge?.copyWith(
                color: p.ink,
                height: 1.6,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Text(
              ayouText(context, '换一种语言看提示', 'Hint language', 'Bahasa petunjuk'),
              style: context.tt.labelMedium?.copyWith(
                color: p.inkSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: <Widget>[
                _HintLanguageChip(
                  key: const ValueKey<String>('ayou.lang.zh'),
                  label: '中文',
                  selected: _hintLanguage == AppLanguage.zh,
                  onTap: () => setState(() => _hintLanguage = AppLanguage.zh),
                ),
                _HintLanguageChip(
                  key: const ValueKey<String>('ayou.lang.en'),
                  label: 'English',
                  selected: _hintLanguage == AppLanguage.en,
                  onTap: () => setState(() => _hintLanguage = AppLanguage.en),
                ),
                _HintLanguageChip(
                  key: const ValueKey<String>('ayou.lang.ms'),
                  label: 'Bahasa Melayu',
                  selected: _hintLanguage == AppLanguage.ms,
                  onTap: () => setState(() => _hintLanguage = AppLanguage.ms),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.lg),
            AppCard(
              key: const ValueKey<String>('ayou.hintCard'),
              tone: AppCardTone.primary,
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.tips_and_updates_outlined,
                      size: 20, color: p.primary),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          ayouText(context, '阿游给你的提示', 'A hint from Ayou',
                              'Petunjuk daripada Ayou'),
                          style: context.tt.labelSmall?.copyWith(
                            color: p.primary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: AppSpace.xs),
                        Text(
                          widget.hint.of(_hintLanguage),
                          key: const ValueKey<String>('ayou.hintText'),
                          style: context.tt.bodyMedium?.copyWith(
                            color: p.ink,
                            height: 1.65,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Container(
              padding: const EdgeInsets.all(AppSpace.md),
              decoration: BoxDecoration(
                color: p.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.spa_outlined, size: 18, color: p.success),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      ayouText(
                        context,
                        '过关时答错的题，会在 1、3、7 天后回到回炉站。不用一次记完，阿游会陪你再见它三次。',
                        'Anything you miss comes back to the Warm-up Station after 1, 3 and 7 days. You do not have to remember it all at once.',
                        'Soalan yang tersilap akan kembali ke Stesen Ulangkaji selepas 1, 3 dan 7 hari. Tidak perlu hafal semuanya sekali gus.',
                      ),
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            SizedBox(
              width: double.infinity,
              child: AppCard(
                tone: AppCardTone.surface,
                padding: EdgeInsets.zero,
                radius: AppRadius.md,
                onTap: () => Navigator.of(context).pop(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.lg,
                    vertical: AppSpace.md,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        ayouText(context, '知道了，继续值班',
                            'Got it, back to the desk', 'Faham, teruskan syif'),
                        style: context.tt.labelLarge?.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HintLanguageChip extends StatelessWidget {
  const _HintLanguageChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: selected ? p.ink : p.surface,
      shape: StadiumBorder(
        side:
            BorderSide(color: selected ? p.ink : p.line, width: AppStroke.hair),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md, vertical: AppSpace.sm),
          child: Text(
            label,
            style: context.tt.labelMedium?.copyWith(
              color: selected ? p.inkInverse : p.inkSecondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
