import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ayou_character_models.dart';

/// 120 × 150 逻辑画布上的阿游矢量角色。
///
/// 人物由头、颈、躯干、双臂、双手、双腿和鞋履分层绘制，而不是给旧圆框
/// 头像换色。四套造型共享同一骨架，却各有不同的发型、帽饰、服装纹样、
/// 配色与鞋履；八种姿势改变四肢、头部倾角、眼睛与嘴形。
///
/// v0.9.17 起 `sleepy` 不再直立托腮，而是让整个人形横向伏在地面上：
/// 双脚朝左、头枕在交叠的手臂上，身体随呼吸轻微起伏，闭眼趴睡。
class AyouCharacterPainter extends CustomPainter {
  const AyouCharacterPainter({
    required this.look,
    required this.pose,
    required this.period,
    required this.phase,
    this.longStudy = false,
    this.showTimeCharm = true,
  });

  final AyouCharacterLook look;
  final AyouCharacterPose pose;
  final AyouDayPeriod period;
  final double phase;
  final bool longStudy;
  final bool showTimeCharm;

  static const double logicalWidth = 120;
  static const double logicalHeight = 150;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }
    final double scale = math.min(
      size.width / logicalWidth,
      size.height / logicalHeight,
    );
    canvas.save();
    canvas.translate(
      (size.width - logicalWidth * scale) / 2,
      (size.height - logicalHeight * scale) / 2,
    );
    canvas.scale(scale);
    _paintScene(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant AyouCharacterPainter old) =>
      old.look != look ||
      old.pose != pose ||
      old.period != period ||
      old.phase != phase ||
      old.longStudy != longStudy ||
      old.showTimeCharm != showTimeCharm;

  void _paintScene(Canvas canvas) {
    final _LookPalette p = _LookPalette.forLook(look);
    final double turn = ((phase % 1.0) + 1.0) % 1.0;
    final double t = turn * math.pi * 2;
    final _Rig rig = _rigFor(t);

    final bool prone = pose == AyouCharacterPose.sleepy;
    if (prone) {
      // 趴睡时人形横向铺开，地面投影随呼吸轻微伸缩。
      final double breath = 0.5 + 0.5 * rig.wave.abs();
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(60, 143.2),
          width: 104 + breath * 1.4,
          height: 9.4 - breath * 0.35,
        ),
        Paint()..color = _alpha(p.ink, 0.13),
      );
    } else {
      // 人物只在地面投下一小片软影；没有圆形相框、底板或描边。
      final double lift = math.max(0.0, -rig.bodyDy);
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(60, 144.6),
          width: 64 - lift * 1.5,
          height: 8.6 - lift * 0.25,
        ),
        Paint()..color = _alpha(p.ink, 0.14 - lift * 0.01),
      );
    }

    canvas.save();
    if (prone) {
      // 把原直立骨架顺时针转 90° 后放到画布下方：头朝右、脚朝左。
      // 横向总长约 110 个逻辑像素，仍在 120×150 画布内，脚底贴近地面。
      canvas.translate(60, 110.0);
      canvas.rotate(math.pi / 2);
      canvas.scale(0.80);
      canvas.translate(-60, -78);
    } else {
      canvas.translate(0, rig.bodyDy);
      canvas.translate(60, 97);
      canvas.rotate(rig.bodyRot);
      canvas.translate(-60, -97);
    }
    _paintLegs(canvas, p, rig);
    _paintNeck(canvas, p);
    _paintTorso(canvas, p, rig);
    _paintHead(canvas, p, rig, t);
    _paintArm(
      canvas,
      p,
      left: true,
      shoulder: rig.shoulderL,
      elbow: rig.elbowL,
      wrist: rig.wristL,
      style: rig.leftHand,
    );
    _paintArm(
      canvas,
      p,
      left: false,
      shoulder: rig.shoulderR,
      elbow: rig.elbowR,
      wrist: rig.wristR,
      style: rig.rightHand,
    );
    _paintProps(canvas, p, rig);
    canvas.restore();

    _paintEffects(canvas, p, rig, t);
    if (showTimeCharm) {
      _paintTimeCharm(canvas, p, t);
    }
  }

  // ---------------------------------------------------------------------------
  // 姿势骨架
  // ---------------------------------------------------------------------------
  _Rig _rigFor(double t) {
    final double wave = math.sin(t);
    final double absWave = wave.abs();
    final double blink =
        math.pow(math.max(0.0, math.sin(t)), 14).toDouble().clamp(0.0, 1.0);
    double bodyDy = 0;
    double bodyRot = 0;
    double headRot = 0;
    double headDy = 0;
    double talk = 0;
    double splay = 0;
    Offset elbowL = Offset(37.8, 83.4 + wave * 0.6);
    Offset wristL = Offset(42.8, 99.2 + wave * 0.6);
    Offset elbowR = Offset(82.2, 83.4 + wave * 0.6);
    Offset wristR = Offset(77.2, 99.2 + wave * 0.6);
    _HandStyle leftHand = _HandStyle.relaxed;
    _HandStyle rightHand = _HandStyle.relaxed;

    switch (pose) {
      case AyouCharacterPose.idle:
        bodyDy = 0.65 * wave;
        bodyRot = 0.007 * wave;
        headRot = 0.018 * wave;
      case AyouCharacterPose.greeting:
        bodyDy = -1.8 * absWave;
        bodyRot = 0.016 * wave;
        headRot = -0.045 + 0.022 * wave;
        final double handWave = math.sin(t * 2);
        elbowL = const Offset(37.2, 84.2);
        wristL = const Offset(48.8, 92.2);
        elbowR = const Offset(90.8, 59.0);
        wristR = Offset(97.0 + 3.2 * handWave, 35.8 + 1.3 * handWave);
        rightHand = _HandStyle.open;
      case AyouCharacterPose.explaining:
        bodyDy = 0.55 * wave;
        headRot = 0.028 * math.sin(t);
        talk = (0.6 + 0.4 * math.sin(t + 0.35)).clamp(0.08, 1.0);
        elbowL = const Offset(38.2, 84.2);
        wristL = const Offset(47.4, 85.6);
        elbowR = const Offset(88.2, 78.0);
        wristR = Offset(97.8 + 1.4 * wave, 69.0 + 1.4 * wave);
        rightHand = _HandStyle.open;
      case AyouCharacterPose.happy:
        final double hop = absWave;
        bodyDy = -5.0 * hop;
        bodyRot = 0.035 * wave;
        headRot = -0.045 + 0.035 * wave;
        splay = 2.6 * hop;
        elbowL = Offset(29.4 - 1.0 * hop, 59.2);
        wristL = Offset(23.4 - 2.0 * hop, 37.0 - 2.4 * hop);
        elbowR = Offset(90.6 + 1.0 * hop, 59.2);
        wristR = Offset(96.6 + 2.0 * hop, 37.0 - 2.4 * hop);
        leftHand = _HandStyle.open;
        rightHand = _HandStyle.open;
      case AyouCharacterPose.listening:
        bodyDy = 0.45 * wave;
        bodyRot = 0.032 + 0.009 * wave;
        headRot = 0.115 + 0.022 * wave;
        elbowL = const Offset(38.4, 84.0);
        wristL = const Offset(50.8, 81.6);
        elbowR = const Offset(92.6, 63.8);
        wristR = Offset(86.0, 45.2 + 0.5 * wave);
        rightHand = _HandStyle.smallOpen;
      case AyouCharacterPose.thinking:
        bodyDy = 0.45 * wave;
        bodyRot = -0.018;
        headRot = -0.075 + 0.018 * wave;
        headDy = -0.3;
        elbowL = const Offset(37.6, 84.2);
        wristL = const Offset(61.6, 88.0);
        elbowR = const Offset(88.2, 82.0);
        wristR = Offset(67.2 + 0.35 * wave, 56.5);
        rightHand = _HandStyle.fist;
      case AyouCharacterPose.reminding:
        bodyDy = -1.3 * absWave;
        bodyRot = 0.018 * wave;
        headRot = -0.028 + 0.022 * wave;
        talk = 0.55 + 0.25 * math.sin(t);
        elbowL = const Offset(36.6, 84.0);
        wristL = const Offset(49.0, 92.0);
        elbowR = const Offset(86.0, 61.2);
        wristR = Offset(91.6 + 1.0 * wave, 39.6 + 1.0 * wave);
        rightHand = _HandStyle.point;
      case AyouCharacterPose.sleepy:
        // 在旋转前仍是直立骨架坐标：两只手都朝头部抬起并交叠，
        // 横放后就变成掌心垫在脸颊下、肘部贴着地面的趴睡姿势。
        bodyDy = 0.35 * wave;
        bodyRot = 0.012 * wave;
        headRot = 0.32 + 0.025 * wave;
        headDy = 1.6 + 0.45 * wave;
        elbowL = Offset(34.8, 56.4 + 0.3 * wave);
        wristL = Offset(41.2, 46.0 + 0.45 * wave);
        elbowR = Offset(87.8, 61.0 - 0.25 * wave);
        wristR = Offset(66.0, 56.2 + 0.4 * wave);
        leftHand = _HandStyle.smallOpen;
        rightHand = _HandStyle.smallOpen;
    }

    return _Rig(
      t: t,
      wave: wave,
      absWave: absWave,
      blink: blink,
      bodyDy: bodyDy,
      bodyRot: bodyRot,
      headRot: headRot,
      headDy: headDy,
      talk: talk,
      shoulderL: const Offset(44.6, 66.2),
      shoulderR: const Offset(75.4, 66.2),
      elbowL: elbowL,
      elbowR: elbowR,
      wristL: wristL,
      wristR: wristR,
      leftHand: leftHand,
      rightHand: rightHand,
      hipL: const Offset(51.5, 95.0),
      hipR: const Offset(68.5, 95.0),
      kneeL: Offset(49.0 - splay * 0.45, 117.0),
      kneeR: Offset(71.0 + splay * 0.45, 117.0),
      ankleL: Offset(48.2 - splay, 136.4),
      ankleR: Offset(71.8 + splay, 136.4),
    );
  }

  // ---------------------------------------------------------------------------
  // 腿与鞋
  // ---------------------------------------------------------------------------
  void _paintLegs(Canvas canvas, _LookPalette p, _Rig rig) {
    final bool longTrousers = look == AyouCharacterLook.batikPoet ||
        look == AyouCharacterLook.kopiBuddy;
    final bool wideLeg = look == AyouCharacterLook.batikPoet;
    final double upperWidth = wideLeg ? 17.0 : 15.2;
    final double lowerWidth = wideLeg ? 16.0 : (longTrousers ? 12.8 : 13.4);
    final double ankleWidth = wideLeg ? 15.0 : (longTrousers ? 11.4 : 9.0);

    void oneLeg(Offset hip, Offset knee, Offset ankle, {required bool left}) {
      if (longTrousers) {
        _paintLimb(
          canvas,
          points: <Offset>[hip, knee, ankle],
          widths: <double>[upperWidth, lowerWidth, ankleWidth],
          colors: <Color>[
            p.bottoms,
            p.bottoms,
            p.bottoms,
          ],
          outline: p.ink,
        );
        if (look == AyouCharacterLook.kopiBuddy) {
          final Offset cuff = Offset.lerp(ankle, knee, 0.16)!;
          _paintCuff(
            canvas,
            from: Offset(cuff.dx - 6.4, cuff.dy),
            to: Offset(cuff.dx + 6.4, cuff.dy),
            color: p.bottomsDark,
          );
        }
      } else {
        final Offset hem = Offset.lerp(hip, knee, 0.86)!;
        _paintLimb(
          canvas,
          points: <Offset>[hip, hem, ankle],
          widths: <double>[upperWidth, upperWidth - 1.2, 9.1],
          colors: <Color>[p.bottoms, p.bottoms, p.skin],
          outline: p.ink,
        );
        // 短袜：在皮肤上叠一圈白袜边，再让鞋履压住袜脚。
        final Offset sockTop = Offset(ankle.dx, ankle.dy - 6.0);
        final Offset sockBottom = Offset(ankle.dx, ankle.dy - 1.0);
        canvas.drawLine(
          sockTop,
          sockBottom,
          _stroke(p.ink, 13.2),
        );
        canvas.drawLine(
          sockTop,
          sockBottom,
          _stroke(p.socks, 10.2),
        );
        if (look == AyouCharacterLook.forestScout) {
          canvas.drawLine(
            Offset(sockTop.dx, sockTop.dy + 2.2),
            Offset(sockBottom.dx, sockBottom.dy - 1.2),
            _stroke(p.accent2, 10.4),
          );
          canvas.drawLine(
            Offset(sockTop.dx, sockTop.dy + 3.2),
            Offset(sockBottom.dx, sockBottom.dy - 1.2),
            _stroke(p.accent2, 7.0),
          );
        }
      }
      _paintShoe(canvas, p, ankle, left: left);
    }

    oneLeg(rig.hipL, rig.kneeL, rig.ankleL, left: true);
    oneLeg(rig.hipR, rig.kneeR, rig.ankleR, left: false);
  }

  void _paintShoe(
    Canvas canvas,
    _LookPalette p,
    Offset ankle, {
    required bool left,
  }) {
    final double dx = left ? -1.0 : 1.0;
    final Offset toe = Offset(ankle.dx + dx * 2.6, 140.8);
    final bool boot = look == AyouCharacterLook.islandGuide ||
        look == AyouCharacterLook.forestScout;
    final bool sneaker = look == AyouCharacterLook.kopiBuddy;
    final bool sandal = look == AyouCharacterLook.batikPoet;

    if (sandal) {
      canvas.drawOval(
        Rect.fromCenter(
            center: toe + const Offset(0, 2.3), width: 19, height: 7.5),
        _fill(p.sole),
      );
      _oval(canvas, Rect.fromCenter(center: toe, width: 17, height: 8.2),
          p.shoe, p.ink, 1.5);
      canvas.drawLine(
        Offset(toe.dx - dx * 1.0, toe.dy - 2.7),
        Offset(toe.dx + dx * 3.0, toe.dy + 1.2),
        _stroke(p.accent2, 2.4),
      );
      canvas.drawLine(
        Offset(toe.dx + dx * 3.2, toe.dy - 2.4),
        Offset(toe.dx - dx * 1.0, toe.dy + 1.6),
        _stroke(p.accent2, 2.0),
      );
      return;
    }

    // 深色外底先落在最下层，再叠鞋面。
    canvas.drawOval(
      Rect.fromCenter(
          center: toe + const Offset(0, 2.1), width: 21.5, height: 8.4),
      _fill(sneaker ? p.shoeDark : p.shoeDark),
    );

    if (boot) {
      final RRect shaft = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(ankle.dx + dx * 0.3, ankle.dy + 1.2),
          width: 13.2,
          height: 14.0,
        ),
        const Radius.circular(4.2),
      );
      canvas.drawRRect(shaft, _fill(p.shoe));
      canvas.drawRRect(shaft, _stroke(p.ink, 1.6));
    }
    if (sandal) {
      return;
    }
    _oval(
      canvas,
      Rect.fromCenter(
        center: toe + const Offset(0, -0.2),
        width: 19.5,
        height: 9.6,
      ),
      p.shoe,
      p.ink,
      1.6,
    );

    if (boot) {
      _paintCuff(
        canvas,
        from: Offset(ankle.dx - 5.6, ankle.dy + 0.4),
        to: Offset(ankle.dx + 5.6, ankle.dy + 0.4),
        color: p.shoeDark,
      );
      for (int i = 0; i < 2; i++) {
        final double y = ankle.dy + 3.0 + i * 3.2;
        canvas.drawLine(
          Offset(ankle.dx - 2.4 + dx * 1.5, y),
          Offset(ankle.dx + 3.2 + dx * 1.8, y + 0.5),
          _stroke(p.cream, 1.2),
        );
      }
    } else if (sneaker) {
      for (int i = 0; i < 2; i++) {
        final double y = toe.dy - 2.2 + i * 2.5;
        canvas.drawLine(
          Offset(toe.dx - 3.0, y),
          Offset(toe.dx + 3.0, y + 0.5),
          _stroke(p.accent, 1.3),
        );
      }
      canvas.drawLine(
        Offset(toe.dx - 6.5, toe.dy + 3.1),
        Offset(toe.dx + 6.5, toe.dy + 3.1),
        _stroke(p.shoeDark, 1.3),
      );
    } else {
      // 最后兜底：普通皮鞋也有一道鞋底压线。
      canvas.drawLine(
        Offset(toe.dx - 6.0, toe.dy + 3.2),
        Offset(toe.dx + 6.0, toe.dy + 3.2),
        _stroke(p.sole, 1.2),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 颈、躯干与服饰
  // ---------------------------------------------------------------------------
  void _paintNeck(Canvas canvas, _LookPalette p) {
    final RRect neck = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: const Offset(60, 61.2), width: 11.4, height: 15.0),
      const Radius.circular(4.2),
    );
    canvas.drawRRect(neck, _fill(p.skinShade));
    canvas.drawRRect(neck, _stroke(p.ink, 1.5));
  }

  Path _torsoPath({double bottom = 100.0, double flare = 0.0}) {
    return Path()
      ..moveTo(43.5, 62)
      ..quadraticBezierTo(60, 57.2, 76.5, 62)
      ..cubicTo(79.0, 72.0, 75.8, 82.5, 73.5, 90.0)
      ..quadraticBezierTo(78.5 + flare, bottom - 8, 79.5 + flare, bottom)
      ..quadraticBezierTo(60, bottom + 5.0, 40.5 - flare, bottom)
      ..quadraticBezierTo(41.5 - flare, bottom - 8, 46.5, 90.0)
      ..cubicTo(44.2, 82.5, 41.0, 72.0, 43.5, 62)
      ..close();
  }

  void _paintTorso(Canvas canvas, _LookPalette p, _Rig rig) {
    if (pose == AyouCharacterPose.sleepy) {
      _paintProneTorsoBack(canvas, p);
      return;
    }
    switch (look) {
      case AyouCharacterLook.islandGuide:
        _paintIslandTorso(canvas, p);
      case AyouCharacterLook.batikPoet:
        _paintBatikTorso(canvas, p);
      case AyouCharacterLook.kopiBuddy:
        _paintKopiTorso(canvas, p);
      case AyouCharacterLook.forestScout:
        _paintForestTorso(canvas, p);
    }
  }

  /// 趴睡时从背后看到衣身：保留四套造型的主色与标志性配件，
  /// 不画正面的开襟、胸章、围裙胸兜或拉链，避免横向人形仍像正面站立。
  void _paintProneTorsoBack(Canvas canvas, _LookPalette p) {
    final bool batik = look == AyouCharacterLook.batikPoet;
    final Path torso = _torsoPath(
      bottom: batik ? 110.2 : 100.4,
      flare: batik ? 2.4 : 0.0,
    );
    _shape(canvas, torso, p.outfit, outline: p.ink, stroke: 1.75);
    canvas.save();
    canvas.clipPath(torso);
    canvas.drawPath(
      Path()
        ..moveTo(72.4, 63)
        ..cubicTo(75.6, 75, 72.4, 87, 71.2, 99)
        ..lineTo(66.4, 99)
        ..cubicTo(68.2, 87, 69.8, 76, 68.0, 65)
        ..close(),
      _fill(_alpha(p.outfitDark, 0.42)),
    );
    switch (look) {
      case AyouCharacterLook.islandGuide:
        // 从背后看到的珊瑚领巾带；马甲后片只有暗缝与一枚小铜扣。
        final Path band = Path()
          ..moveTo(47.6, 62.0)
          ..quadraticBezierTo(60, 69.4, 72.4, 62.0)
          ..lineTo(71.0, 66.1)
          ..quadraticBezierTo(60, 73.2, 49.0, 66.1)
          ..close();
        _shape(canvas, band, p.accent, outline: p.ink, stroke: 1.4);
        canvas.drawLine(
          const Offset(60, 69.0),
          const Offset(60, 94.6),
          _stroke(_alpha(p.outfitDark, 0.76), 1.4),
        );
        canvas.drawPath(
          Path()
            ..moveTo(45.6, 89.6)
            ..quadraticBezierTo(60, 92.0, 74.4, 89.6),
          _stroke(_alpha(p.accent2, 0.85), 1.6),
        );
        _circle(canvas, const Offset(60, 92.7), 1.9, p.accent2,
            outline: p.ink, stroke: 1.0);
      case AyouCharacterLook.batikPoet:
        // 蜡染纹样在后背继续对称铺开，腰间保留金线束带。
        for (final List<double> pos in <List<double>>[
          <double>[51.0, 73.4, 0.86],
          <double>[68.8, 73.4, 0.86],
          <double>[52.2, 83.0, 0.8],
          <double>[67.6, 83.0, 0.8],
          <double>[55.0, 101.0, 0.76],
          <double>[65.0, 101.0, 0.76],
        ]) {
          final double x = pos[0];
          final double y = pos[1];
          final double scale = pos[2];
          canvas.drawCircle(
              Offset(x, y), 0.95 * scale, _fill(_alpha(p.accent, 0.95)));
          for (final double angle in <double>[0, 1.5708, 3.1416, 4.7124]) {
            canvas.drawOval(
              Rect.fromCenter(
                center: Offset(
                  x + math.cos(angle) * 2.4 * scale,
                  y + math.sin(angle) * 2.4 * scale,
                ),
                width: 3.0 * scale,
                height: 1.55 * scale,
              ),
              _fill(_alpha(p.accent, 0.78)),
            );
          }
        }
        final Path sash = Path()
          ..moveTo(44.0, 87.6)
          ..quadraticBezierTo(60, 91.0, 77.4, 88.0)
          ..lineTo(79.0, 95.0)
          ..quadraticBezierTo(60, 99.2, 40.8, 95.2)
          ..close();
        _shape(canvas, sash, p.accent, outline: p.ink, stroke: 1.4);
        for (double x = 43; x < 80; x += 5.2) {
          canvas.drawLine(
            Offset(x, 98.4),
            Offset(x + 6.0, 87.0),
            _stroke(_alpha(p.accent2, 0.65), 1.45),
          );
        }
      case AyouCharacterLook.kopiBuddy:
        // 焦糖围裙的交叉背带、后腰系带和小蝴蝶结。
        for (final List<Offset> strap in <List<Offset>>[
          <Offset>[const Offset(50.2, 63.0), const Offset(70.0, 86.2)],
          <Offset>[const Offset(69.8, 63.0), const Offset(50.0, 86.2)],
        ]) {
          canvas.drawLine(strap[0], strap[1], _stroke(p.ink, 5.0));
          canvas.drawLine(strap[0], strap[1], _stroke(p.accent, 2.9));
        }
        canvas.drawPath(
          Path()
            ..moveTo(44.8, 86.6)
            ..quadraticBezierTo(60, 89.2, 75.2, 86.6),
          _stroke(p.accentDark, 2.0),
        );
        _circle(canvas, const Offset(60, 88.0), 3.3, p.accent,
            outline: p.ink, stroke: 1.15);
        for (final bool left in <bool>[true, false]) {
          final Path bow = Path()
            ..moveTo(60, 88.0)
            ..quadraticBezierTo(left ? 52.0 : 68.0, 81.0,
                left ? 50.8 : 69.2, 88.8)
            ..quadraticBezierTo(left ? 53.0 : 67.0, 95.0, 60, 88.0)
            ..close();
          _shape(canvas, bow, p.accentLight, outline: p.ink, stroke: 1.05);
        }
        // 衬衫后领的小折线。
        canvas.drawPath(
          Path()
            ..moveTo(52.0, 65.0)
            ..quadraticBezierTo(60, 67.0, 68.0, 65.0),
          _stroke(_alpha(p.accentDark, 0.7), 1.2),
        );
      case AyouCharacterLook.forestScout:
        // 放下的兜帽在后背隆起；斜挎带从右肩走向左腰。
        final Path hood = Path()
          ..moveTo(46.0, 61.4)
          ..cubicTo(48.0, 65.0, 53.0, 68.0, 60.0, 68.4)
          ..cubicTo(67.0, 68.0, 72.0, 65.0, 74.0, 61.4)
          ..cubicTo(76.4, 71.0, 71.2, 84.0, 60.0, 86.6)
          ..cubicTo(48.8, 84.0, 43.6, 71.0, 46.0, 61.4)
          ..close();
        _shape(canvas, hood, p.outfitDark, outline: p.ink, stroke: 1.55);
        canvas.drawPath(
          Path()
            ..moveTo(49.6, 68.0)
            ..quadraticBezierTo(52.6, 78.0, 60.0, 80.2)
            ..quadraticBezierTo(67.4, 78.0, 70.4, 68.0),
          _stroke(_alpha(p.outfit, 0.8), 1.25),
        );
        final Path strap = Path()
          ..moveTo(72.0, 63.0)
          ..cubicTo(67.4, 73.0, 55.2, 82.0, 47.0, 93.4);
        canvas.drawPath(strap, _stroke(p.ink, 5.0));
        canvas.drawPath(strap, _stroke(p.bag, 3.0));
        canvas.drawPath(strap, _stroke(_alpha(p.cream, 0.3), 0.75));
        canvas.drawPath(
          Path()
            ..moveTo(51.2, 64.4)
            ..quadraticBezierTo(60, 67.6, 68.8, 64.4),
          _stroke(p.accent, 2.6),
        );
    }
    canvas.restore();
    canvas.drawPath(torso, _stroke(p.ink, 1.75));
  }

  void _paintIslandTorso(Canvas canvas, _LookPalette p) {
    final Path torso = _torsoPath(bottom: 100.4);
    _shape(canvas, torso, p.outfit, outline: p.ink, stroke: 1.75);

    // 米白衬衫的 V 形开襟。
    final Path shirtV = Path()
      ..moveTo(49.6, 60.2)
      ..quadraticBezierTo(60, 62.8, 70.4, 60.2)
      ..quadraticBezierTo(66.2, 72.2, 60, 82.8)
      ..quadraticBezierTo(53.8, 72.2, 49.6, 60.2)
      ..close();
    _shape(canvas, shirtV, p.cream, outline: p.ink, stroke: 1.35);

    // 右肩和侧腰压深半阶，保持旅行插画的平涂体积。
    final Path shade = Path()
      ..moveTo(74.8, 65.2)
      ..cubicTo(77.0, 76.0, 73.8, 88.0, 72.0, 98.6)
      ..lineTo(67.8, 98.6)
      ..cubicTo(69.6, 88.0, 70.8, 76.0, 68.6, 66.6)
      ..close();
    canvas.drawPath(shade, _fill(_alpha(p.outfitDark, 0.42)));
    canvas.drawPath(torso, _stroke(p.ink, 1.75));

    // 珊瑚色领巾：一条绕颈带 + 小结 + 倒三角。
    final Path band = Path()
      ..moveTo(48.0, 61.2)
      ..quadraticBezierTo(60, 67.6, 72.0, 61.2)
      ..lineTo(70.6, 65.4)
      ..quadraticBezierTo(60, 71.8, 49.4, 65.4)
      ..close();
    _shape(canvas, band, p.accent, outline: p.ink, stroke: 1.45);
    final Path scarfTail = Path()
      ..moveTo(60.2, 66.6)
      ..lineTo(54.4, 75.4)
      ..quadraticBezierTo(60, 74.2, 65.6, 75.4)
      ..close();
    _shape(canvas, scarfTail, p.accent, outline: p.ink, stroke: 1.4);
    _circle(canvas, const Offset(60.2, 66.5), 2.4, p.accentLight,
        outline: p.ink, stroke: 1.3);
    canvas.drawLine(
      const Offset(58.9, 69.8),
      const Offset(57.9, 73.4),
      _stroke(_alpha(p.ink, 0.38), 1.0),
    );
    canvas.drawLine(
      const Offset(61.8, 69.8),
      const Offset(62.5, 73.0),
      _stroke(_alpha(p.ink, 0.38), 1.0),
    );

    // 风衣马甲的金扣与小口袋。
    for (final double y in <double>[85.8, 91.0, 96.2]) {
      _circle(canvas, Offset(60.0, y), 1.65, p.accent2,
          outline: p.ink, stroke: 1.0);
    }
    final Path pocket = Path()
      ..moveTo(65.6, 92.4)
      ..quadraticBezierTo(69.3, 90.6, 72.2, 92.8);
    canvas.drawPath(pocket, _stroke(p.accentDark, 1.25));

    // 胸前的黄铜导游星章。
    _circle(canvas, const Offset(49.2, 85.0), 3.8, p.accent2,
        outline: p.ink, stroke: 1.3);
    _star(canvas, const Offset(49.2, 85.0), 2.2, 0.95, p.cream, points: 5);
    canvas.drawLine(
      const Offset(49.2, 88.8),
      const Offset(48.1, 92.6),
      _stroke(p.accent, 2.1),
    );
    canvas.drawLine(
      const Offset(49.2, 88.8),
      const Offset(50.5, 92.2),
      _stroke(p.accent, 1.7),
    );
  }

  void _paintBatikTorso(Canvas canvas, _LookPalette p) {
    final Path tunic = _torsoPath(bottom: 110.2, flare: 2.4);
    _shape(canvas, tunic, p.outfit);
    canvas.save();
    canvas.clipPath(tunic);

    // 右侧暗面。
    final Path sideShade = Path()
      ..moveTo(73.5, 63)
      ..quadraticBezierTo(74.4, 88, 82.5, 112)
      ..lineTo(92, 112)
      ..lineTo(92, 60)
      ..close();
    canvas.drawPath(sideShade, _fill(_alpha(p.outfitDark, 0.62)));

    // Kawung 风格的蜡染花纹：小金点 + 四瓣花 + 斜向点线。
    void motif(double x, double y, double scale) {
      canvas.drawCircle(
        Offset(x, y),
        0.95 * scale,
        _fill(_alpha(p.accent, 0.95)),
      );
      for (final double angle in <double>[0, 1.5708, 3.1416, 4.7124]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(
              x + math.cos(angle) * 2.4 * scale,
              y + math.sin(angle) * 2.4 * scale,
            ),
            width: 3.0 * scale,
            height: 1.55 * scale,
          ),
          _fill(_alpha(p.accent, 0.78)),
        );
      }
    }

    for (final List<double> pos in <List<double>>[
      <double>[50.8, 73.2, 0.92],
      <double>[67.4, 73.8, 0.92],
      <double>[49.4, 82.4, 0.8],
      <double>[68.4, 82.8, 0.86],
      <double>[54.2, 101.2, 0.78],
      <double>[68.0, 101.6, 0.8],
      <double>[60.4, 106.2, 0.65],
    ]) {
      motif(pos[0], pos[1], pos[2]);
    }
    for (int i = 0; i < 6; i++) {
      final double y = 69.0 + i * 7.0;
      canvas.drawCircle(
        Offset(74.0 - i * 0.55, y),
        0.85,
        _fill(_alpha(p.accent2, 0.72)),
      );
    }
    canvas.restore();
    canvas.drawPath(tunic, _stroke(p.ink, 1.75));

    // 立领与金色盘扣。
    final Path collar = Path()
      ..moveTo(51.2, 59.6)
      ..quadraticBezierTo(60, 62.5, 68.8, 59.6)
      ..lineTo(70.0, 65.4)
      ..quadraticBezierTo(60, 68.8, 50.0, 65.4)
      ..close();
    _shape(canvas, collar, p.outfit, outline: p.ink, stroke: 1.6);
    final Path collarTrim = Path()
      ..moveTo(51.8, 63.6)
      ..quadraticBezierTo(60, 66.5, 68.2, 63.6);
    canvas.drawPath(collarTrim, _stroke(p.accent, 1.15));

    canvas.drawLine(
      const Offset(60, 66.6),
      const Offset(60, 104.8),
      _stroke(p.accent, 1.35),
    );
    for (final double y in <double>[71.2, 79.5, 86.3, 98.0, 103.6]) {
      canvas.drawLine(
        Offset(56.4, y),
        Offset(63.6, y),
        _stroke(p.accent, 1.55),
      );
      _circle(canvas, Offset(56.2, y), 1.25, p.accent,
          outline: p.ink, stroke: 0.8);
      _circle(canvas, Offset(63.8, y), 1.25, p.accent,
          outline: p.ink, stroke: 0.8);
      _circle(canvas, Offset(60, y), 1.45, p.accent2,
          outline: p.ink, stroke: 0.8);
    }

    // 金线腰带与垂下的织带。
    final Path tailA = Path()
      ..moveTo(46.6, 94.5)
      ..lineTo(39.8, 108.6)
      ..lineTo(43.6, 110.4)
      ..lineTo(49.0, 96.6)
      ..close();
    _shape(canvas, tailA, p.accent2, outline: p.ink, stroke: 1.35);
    final Path tailB = Path()
      ..moveTo(48.2, 96.2)
      ..lineTo(46.0, 111.8)
      ..lineTo(49.8, 111.6)
      ..lineTo(51.0, 96.6)
      ..close();
    _shape(canvas, tailB, p.accent, outline: p.ink, stroke: 1.3);
    final Path sash = Path()
      ..moveTo(44.8, 88.8)
      ..quadraticBezierTo(60, 91.3, 75.2, 88.8)
      ..lineTo(76.0, 95.6)
      ..quadraticBezierTo(60, 98.7, 44.0, 95.6)
      ..close();
    _shape(canvas, sash, p.accent);
    canvas.save();
    canvas.clipPath(sash);
    for (double x = 39; x < 82; x += 5.0) {
      canvas.drawLine(
        Offset(x, 99),
        Offset(x + 7, 87),
        _stroke(_alpha(p.accent2, 0.72), 1.8),
      );
    }
    canvas.restore();
    canvas.drawPath(sash, _stroke(p.ink, 1.6));
    _circle(canvas, const Offset(47.2, 93.5), 4.0, p.accent2,
        outline: p.ink, stroke: 1.4);
    _circle(canvas, const Offset(47.2, 93.5), 1.35, p.accent,
        outline: p.ink, stroke: 0.8);
  }

  void _paintKopiTorso(Canvas canvas, _LookPalette p) {
    final Path torso = _torsoPath(bottom: 100.4);
    _shape(canvas, torso, p.outfit, outline: p.ink, stroke: 1.75);
    canvas.drawPath(
      Path()
        ..moveTo(74.2, 64)
        ..cubicTo(77, 76, 73.4, 88, 72.0, 98)
        ..lineTo(68, 98)
        ..cubicTo(69.8, 87, 70.8, 76, 68.8, 66)
        ..close(),
      _fill(_alpha(p.outfitDark, 0.42)),
    );
    canvas.drawPath(torso, _stroke(p.ink, 1.75));

    // 围裙肩带。
    for (final List<Offset> strap in <List<Offset>>[
      <Offset>[const Offset(51.2, 68.8), const Offset(47.8, 61.6)],
      <Offset>[const Offset(68.8, 68.8), const Offset(72.2, 61.6)],
    ]) {
      canvas.drawLine(strap[0], strap[1], _stroke(p.ink, 4.7));
      canvas.drawLine(strap[0], strap[1], _stroke(p.accent, 2.8));
    }

    // 焦糖色围裙：胸兜 + 伞状下摆。
    final Path apron = Path()
      ..moveTo(51.5, 68.2)
      ..quadraticBezierTo(60, 66.8, 68.5, 68.2)
      ..lineTo(69.8, 83.0)
      ..quadraticBezierTo(75.4, 94.0, 76.4, 105.6)
      ..quadraticBezierTo(60, 111.0, 43.6, 105.6)
      ..quadraticBezierTo(44.6, 94.0, 50.2, 83.0)
      ..close();
    _shape(canvas, apron, p.accent, outline: p.ink, stroke: 1.75);
    final Path apronShade = Path()
      ..moveTo(69.8, 84)
      ..quadraticBezierTo(73.6, 95, 74.2, 105.0)
      ..quadraticBezierTo(70.8, 107.0, 68.4, 107.2)
      ..quadraticBezierTo(69.6, 95, 66.8, 84)
      ..close();
    canvas.drawPath(apronShade, _fill(_alpha(p.accentDark, 0.38)));
    canvas.drawPath(apron, _stroke(p.ink, 1.75));

    // 围裙胸口的咖啡杯徽章。
    final Paint creamMark = _fill(p.cream);
    final Paint creamStroke = _stroke(p.cream, 1.15);
    final RRect cup = RRect.fromRectAndRadius(
      const Rect.fromLTWH(56.4, 74.4, 7.0, 6.0),
      const Radius.circular(1.6),
    );
    canvas.drawRRect(cup, creamMark);
    canvas.drawArc(
      const Rect.fromLTWH(62.2, 75.5, 4.6, 4.1),
      -1.2,
      2.7,
      false,
      creamStroke,
    );
    canvas.drawPath(
      Path()
        ..moveTo(58.2, 72.8)
        ..quadraticBezierTo(57.2, 71.6, 58.2, 70.4),
      creamStroke,
    );
    canvas.drawPath(
      Path()
        ..moveTo(61.4, 72.8)
        ..quadraticBezierTo(60.4, 71.6, 61.4, 70.4),
      creamStroke,
    );
    canvas.drawLine(
      const Offset(55.6, 81.4),
      const Offset(64.4, 81.4),
      _stroke(p.accentDark, 1.0),
    );

    // 围裙腰带与大口袋。
    final Path waist = Path()
      ..moveTo(45.8, 86.7)
      ..quadraticBezierTo(60, 89.5, 74.2, 86.7);
    canvas.drawPath(waist, _stroke(p.accentDark, 1.8));
    final RRect pocket = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: const Offset(60, 94.8),
        width: 24.0,
        height: 13.0,
      ),
      const Radius.circular(4.4),
    );
    canvas.drawRRect(pocket, _fill(p.accentLight));
    canvas.drawRRect(pocket, _stroke(p.ink, 1.5));
    canvas.drawLine(
      const Offset(49.0, 91.2),
      const Offset(71.0, 91.2),
      _stroke(p.accentDark, 1.25),
    );
    for (int i = 0; i < 4; i++) {
      final double x = 52.0 + i * 4.6;
      canvas.drawLine(
        Offset(x, 97.2),
        Offset(x + 1.2, 99.3),
        _stroke(_alpha(p.cream, 0.65), 1.0),
      );
    }
    // 侧腰的围裙系带小结。
    _circle(canvas, const Offset(45.4, 89.2), 2.8, p.accentDark,
        outline: p.ink, stroke: 1.25);
    final Path tie = Path()
      ..moveTo(44.0, 91.0)
      ..quadraticBezierTo(39.8, 95.0, 39.8, 99.0)
      ..lineTo(42.2, 98.2)
      ..quadraticBezierTo(42.4, 95.0, 46.0, 92.4)
      ..close();
    _shape(canvas, tie, p.accent, outline: p.ink, stroke: 1.2);
  }

  void _paintForestTorso(Canvas canvas, _LookPalette p) {
    // 放下的兜帽：先垫在肩后，再让外套覆盖下半圈。
    final Path hood = Path()
      ..moveTo(42.0, 63.2)
      ..cubicTo(43.2, 55.8, 51.6, 52.8, 60.0, 54.0)
      ..cubicTo(68.4, 52.8, 76.8, 55.8, 78.0, 63.2)
      ..quadraticBezierTo(69.0, 68.0, 60.0, 65.8)
      ..quadraticBezierTo(51.0, 68.0, 42.0, 63.2)
      ..close();
    _shape(canvas, hood, p.outfitDark, outline: p.ink, stroke: 1.6);

    final Path torso = _torsoPath(bottom: 100.4);
    _shape(canvas, torso, p.outfit, outline: p.ink, stroke: 1.75);
    final Path shade = Path()
      ..moveTo(74.4, 64.2)
      ..cubicTo(77.2, 76, 73.8, 88, 72.3, 98.4)
      ..lineTo(68, 98.4)
      ..cubicTo(69.8, 87, 71.0, 76, 68.8, 66.2)
      ..close();
    canvas.drawPath(shade, _fill(_alpha(p.outfitDark, 0.46)));
    canvas.drawPath(torso, _stroke(p.ink, 1.75));

    // 斜挎包带。
    final Path strap = Path()
      ..moveTo(48.8, 63.4)
      ..cubicTo(56.0, 74.0, 67.0, 86.0, 75.8, 95.0);
    canvas.drawPath(strap, _stroke(p.ink, 5.4));
    canvas.drawPath(strap, _stroke(p.bag, 3.2));
    canvas.drawPath(
      strap,
      _stroke(_alpha(p.cream, 0.34), 0.8),
    );

    // 橙色领巾。
    final Path band = Path()
      ..moveTo(48.0, 61.0)
      ..quadraticBezierTo(60, 67.3, 72.0, 61.0)
      ..lineTo(70.6, 65.3)
      ..quadraticBezierTo(60, 71.8, 49.4, 65.3)
      ..close();
    _shape(canvas, band, p.accent, outline: p.ink, stroke: 1.45);
    final Path tail = Path()
      ..moveTo(59.8, 66.5)
      ..lineTo(53.2, 75.6)
      ..quadraticBezierTo(59.6, 74.2, 66.6, 75.1)
      ..close();
    _shape(canvas, tail, p.accent, outline: p.ink, stroke: 1.4);
    _circle(canvas, const Offset(59.8, 66.5), 2.35, p.accentLight,
        outline: p.ink, stroke: 1.25);

    // 拉链、拉头与抽绳。
    canvas.drawLine(
      const Offset(60, 68.2),
      const Offset(60, 100.0),
      _stroke(p.accent2, 1.7),
    );
    canvas.drawLine(
      const Offset(60, 68.2),
      const Offset(60, 100.0),
      _stroke(_alpha(p.outfitDark, 0.65), 0.55),
    );
    final RRect pull = RRect.fromRectAndRadius(
      const Rect.fromLTWH(58.3, 63.5, 3.4, 5.0),
      const Radius.circular(1.4),
    );
    canvas.drawRRect(pull, _fill(p.accent2));
    canvas.drawRRect(pull, _stroke(p.ink, 1.0));
    // 斜挎带压在拉链上方，拉链被自然遮住一小段。
    canvas.drawPath(strap, _stroke(p.ink, 5.4));
    canvas.drawPath(strap, _stroke(p.bag, 3.2));

    for (final double dx in <double>[-4.6, 4.6]) {
      final Path string = Path()
        ..moveTo(60 + dx, 67.0)
        ..quadraticBezierTo(60 + dx * 0.72, 71.0, 60 + dx, 75.2);
      canvas.drawPath(string, _stroke(p.ink, 2.4));
      canvas.drawPath(string, _stroke(p.cream, 1.25));
      _circle(canvas, Offset(60 + dx, 75.8), 1.55, p.accent2,
          outline: p.ink, stroke: 0.9);
    }

    // 两侧工装口袋。
    for (final double x in <double>[46.6, 63.8]) {
      final RRect pocket = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 86.8, 9.6, 8.2),
        const Radius.circular(2.2),
      );
      canvas.drawRRect(pocket, _fill(p.outfitDark));
      canvas.drawRRect(pocket, _stroke(p.ink, 1.25));
      canvas.drawLine(
        Offset(x + 1.0, 89.1),
        Offset(x + 8.6, 89.1),
        _stroke(p.accent2, 1.4),
      );
    }

    // 右髋的小腰包。
    canvas.save();
    canvas.translate(73.4, 95.2);
    canvas.rotate(0.08);
    final RRect pouch = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 14.6, height: 13.0),
      const Radius.circular(3.8),
    );
    canvas.drawRRect(pouch, _fill(p.bag));
    canvas.drawRRect(pouch, _stroke(p.ink, 1.55));
    final Path flap = Path()
      ..moveTo(-6.3, -4.4)
      ..quadraticBezierTo(0, 1.2, 6.3, -4.4)
      ..lineTo(5.6, -6.2)
      ..lineTo(-5.6, -6.2)
      ..close();
    _shape(canvas, flap, p.accentDark, outline: p.ink, stroke: 1.15);
    _circle(canvas, const Offset(0, -1.8), 1.45, p.accent2,
        outline: p.ink, stroke: 0.85);
    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // 头部、表情与帽饰
  // ---------------------------------------------------------------------------
  void _paintHead(Canvas canvas, _LookPalette p, _Rig rig, double t) {
    if (pose == AyouCharacterPose.sleepy) {
      _paintProneHeadBack(canvas, p, rig, t);
      return;
    }
    canvas.save();
    canvas.translate(0, rig.headDy);
    canvas.translate(60, 61.5);
    canvas.rotate(rig.headRot);
    canvas.translate(-60, -61.5);

    _paintHairBack(canvas, p);
    _paintEar(canvas, p, left: true);
    _paintEar(canvas, p, left: false);

    final Path face = Path()
      ..moveTo(60, 19.4)
      ..cubicTo(73.8, 19.4, 83.2, 28.2, 82.8, 41.4)
      ..cubicTo(82.4, 54.0, 73.2, 63.2, 60, 63.2)
      ..cubicTo(46.8, 63.2, 37.6, 54.0, 37.2, 41.4)
      ..cubicTo(36.8, 28.2, 46.2, 19.4, 60, 19.4)
      ..close();
    _shape(canvas, face, p.skin, outline: p.ink, stroke: 1.7);

    // 额头与下巴的一点受光/暗面。
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(39.2, 40.2),
        width: 2.2,
        height: 11.0,
      ),
      _fill(_alpha(p.skinShade, 0.28)),
    );
    _paintBlush(canvas, p);
    _paintEyes(canvas, p, rig, t);
    _paintNose(canvas, p);
    _paintMouth(canvas, p, rig);
    _paintHairFront(canvas, p);
    _paintHeadAccessory(canvas, p, rig, t);
    canvas.restore();
  }

  /// 趴睡时露出后脑勺与发饰，把脸埋在交叠的手臂里；不画五官与正面发片。
  void _paintProneHeadBack(
    Canvas canvas,
    _LookPalette p,
    _Rig rig,
    double t,
  ) {
    canvas.save();
    canvas.translate(0, rig.headDy);
    canvas.translate(60, 61.5);
    canvas.rotate(rig.headRot);
    canvas.translate(-60, -61.5);

    // 整个后脑由发色覆盖；各造型的刘海、发髻、卷发和配饰仍按原实现叠上。
    final Path skull = Path()
      ..moveTo(60, 19.4)
      ..cubicTo(73.8, 19.4, 83.2, 28.2, 82.8, 41.4)
      ..cubicTo(82.4, 54.0, 73.2, 63.2, 60, 63.2)
      ..cubicTo(46.8, 63.2, 37.6, 54.0, 37.2, 41.4)
      ..cubicTo(36.8, 28.2, 46.2, 19.4, 60, 19.4)
      ..close();
    _shape(canvas, skull, p.hair, outline: p.ink, stroke: 1.7);
    _paintHairBack(canvas, p);
    canvas.drawArc(
      Rect.fromCenter(
        center: const Offset(52.0, 36.6),
        width: 27.0,
        height: 19.0,
      ),
      3.35,
      1.25,
      false,
      _stroke(_alpha(p.hairLight, 0.5), 1.35),
    );
    // 后脑看不到镜片，只保留眼镜的镜腿；其余三套帽饰与发带照常可见。
    if (look == AyouCharacterLook.batikPoet) {
      canvas.drawPath(
        Path()
          ..moveTo(41.2, 39.6)
          ..lineTo(35.8, 37.4),
        _stroke(p.ink, 2.15),
      );
      canvas.drawPath(
        Path()
          ..moveTo(78.8, 39.6)
          ..lineTo(84.2, 37.4),
        _stroke(p.ink, 2.15),
      );
    } else {
      _paintHeadAccessory(canvas, p, rig, t);
    }
    canvas.restore();
  }

  void _paintHairBack(Canvas canvas, _LookPalette p) {
    switch (look) {
      case AyouCharacterLook.islandGuide:
        final Path bob = Path()
          ..moveTo(38.2, 34)
          ..cubicTo(36.0, 43.5, 37.6, 54.0, 34.8, 62.6)
          ..quadraticBezierTo(37.0, 67.4, 42.2, 63.8)
          ..lineTo(77.8, 63.8)
          ..quadraticBezierTo(83.0, 67.4, 85.2, 62.6)
          ..cubicTo(82.4, 54.0, 84.0, 43.5, 81.8, 34)
          ..cubicTo(76.0, 22.2, 44.0, 22.2, 38.2, 34)
          ..close();
        _shape(canvas, bob, p.hair, outline: p.ink, stroke: 1.65);
        canvas.drawPath(
          Path()
            ..moveTo(38.6, 51.0)
            ..quadraticBezierTo(37.2, 57.0, 38.6, 61.8),
          _stroke(_alpha(p.hairLight, 0.55), 1.4),
        );
        canvas.drawPath(
          Path()
            ..moveTo(81.4, 51.0)
            ..quadraticBezierTo(82.8, 57.0, 81.4, 61.8),
          _stroke(_alpha(p.hairLight, 0.45), 1.4),
        );
      case AyouCharacterLook.batikPoet:
        final Path hairBack = Path()
          ..moveTo(38.5, 33.2)
          ..cubicTo(39.5, 24.0, 48.8, 18.4, 60.0, 18.4)
          ..cubicTo(71.2, 18.4, 80.5, 24.0, 81.5, 33.2)
          ..lineTo(82.0, 49.0)
          ..cubicTo(82.2, 56.2, 79.8, 61.4, 75.4, 64.0)
          ..lineTo(74.0, 54.5)
          ..cubicTo(63.5, 48.5, 46.0, 48.8, 40.0, 55.0)
          ..lineTo(39.2, 63.8)
          ..cubicTo(34.8, 61.0, 37.4, 55.2, 37.8, 49.0)
          ..close();
        _shape(canvas, hairBack, p.hair, outline: p.ink, stroke: 1.65);
        // 低发髻。
        _circle(canvas, const Offset(60, 10.4), 10.7, p.hair,
            outline: p.ink, stroke: 1.7);
        canvas.drawArc(
          const Rect.fromLTWH(52.0, 4.0, 15.0, 12.5),
          3.3,
          1.8,
          false,
          _stroke(_alpha(p.hairLight, 0.55), 1.5),
        );
        // 木簪与金珠。
        canvas.drawLine(
          const Offset(49.2, 13.6),
          const Offset(73.4, 7.1),
          _stroke(p.ink, 4.4),
        );
        canvas.drawLine(
          const Offset(49.2, 13.6),
          const Offset(73.4, 7.1),
          _stroke(const Color(0xFFD3A363), 2.5),
        );
        _circle(canvas, const Offset(73.4, 7.1), 2.35, p.accent,
            outline: p.ink, stroke: 1.0);
      case AyouCharacterLook.kopiBuddy:
        _paintPuffClusters(
          canvas,
          p,
          centers: const <Offset>[
            Offset(42.2, 33.0),
            Offset(39.8, 41.5),
            Offset(77.8, 33.0),
            Offset(80.2, 41.5),
            Offset(45.4, 26.4),
            Offset(74.6, 26.4),
            Offset(53.0, 21.8),
            Offset(67.0, 21.8),
            Offset(60.0, 20.2),
          ],
          radii: const <double>[
            7.5,
            7.0,
            7.5,
            7.0,
            7.1,
            7.1,
            6.8,
            6.8,
            7.2,
          ],
          color: p.hair,
        );
        for (final List<double> curl in <List<double>>[
          <double>[42.5, 48.2, 1.7, 1.1],
          <double>[45.4, 49.8, 1.2, 0.8],
          <double>[77.5, 48.0, 1.7, 1.1],
          <double>[73.8, 49.7, 1.1, 0.75],
        ]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(curl[0], curl[1]),
              width: curl[2],
              height: curl[3],
            ),
            _stroke(_alpha(p.hairLight, 0.6), 0.8),
          );
        }
      case AyouCharacterLook.forestScout:
        _paintPuffClusters(
          canvas,
          p,
          centers: const <Offset>[
            Offset(43.0, 31.4),
            Offset(40.2, 39.2),
            Offset(77.0, 31.4),
            Offset(79.8, 39.2),
            Offset(48.0, 23.8),
            Offset(72.0, 23.8),
            Offset(55.0, 20.4),
            Offset(65.0, 20.4),
            Offset(60.0, 19.6),
          ],
          radii: const <double>[
            6.9,
            6.4,
            6.9,
            6.4,
            6.4,
            6.4,
            6.0,
            6.0,
            6.5,
          ],
          color: p.hair,
        );
    }
  }

  void _paintPuffClusters(
    Canvas canvas,
    _LookPalette p, {
    required List<Offset> centers,
    required List<double> radii,
    required Color color,
  }) {
    for (int i = 0; i < centers.length; i++) {
      canvas.drawCircle(
        centers[i],
        radii[i] + 1.65,
        _fill(p.ink),
      );
    }
    for (int i = 0; i < centers.length; i++) {
      canvas.drawCircle(centers[i], radii[i], _fill(color));
    }
    for (final Offset c in <Offset>[
      Offset(centers[1].dx + 1.0, centers[1].dy - 1.0),
      Offset(centers[3].dx - 1.0, centers[3].dy - 1.0),
    ]) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 3.0),
        3.4,
        1.5,
        false,
        _stroke(_alpha(p.hairLight, 0.55), 1.2),
      );
    }
  }

  void _paintHairFront(Canvas canvas, _LookPalette p) {
    switch (look) {
      case AyouCharacterLook.islandGuide:
        final Path leftFringe = Path()
          ..moveTo(38.2, 34.2)
          ..cubicTo(39.2, 27.0, 47.6, 22.4, 58.6, 23.8)
          ..cubicTo(52.4, 27.2, 47.2, 33.2, 44.6, 39.2)
          ..cubicTo(42.4, 37.2, 40.4, 35.2, 38.2, 34.2)
          ..close();
        _shape(canvas, leftFringe, p.hair, outline: p.ink, stroke: 1.5);
        final Path rightFringe = Path()
          ..moveTo(81.8, 34.2)
          ..cubicTo(80.8, 27.0, 72.4, 22.4, 61.4, 23.8)
          ..cubicTo(67.6, 27.2, 72.8, 33.2, 75.4, 39.2)
          ..cubicTo(77.6, 37.2, 79.6, 35.2, 81.8, 34.2)
          ..close();
        _shape(canvas, rightFringe, p.hair, outline: p.ink, stroke: 1.5);
        canvas.drawPath(
          Path()
            ..moveTo(42.2, 31.6)
            ..quadraticBezierTo(45.2, 27.6, 50.0, 26.4),
          _stroke(_alpha(p.hairLight, 0.62), 1.25),
        );
      case AyouCharacterLook.batikPoet:
        final Path swept = Path()
          ..moveTo(38.2, 34.4)
          ..cubicTo(39.2, 25.0, 49.4, 19.8, 61.8, 21.2)
          ..cubicTo(70.4, 22.2, 77.8, 27.4, 81.8, 34.4)
          ..cubicTo(74.2, 29.4, 64.8, 29.6, 56.4, 34.6)
          ..cubicTo(51.2, 37.6, 45.4, 37.0, 38.2, 34.4)
          ..close();
        _shape(canvas, swept, p.hair, outline: p.ink, stroke: 1.55);
        canvas.drawPath(
          Path()
            ..moveTo(45.2, 29.2)
            ..quadraticBezierTo(54.6, 23.8, 66.4, 25.2),
          _stroke(_alpha(p.hairLight, 0.58), 1.4),
        );
      case AyouCharacterLook.kopiBuddy:
        final Path sideBurnL = Path()
          ..moveTo(38.2, 34.4)
          ..quadraticBezierTo(39.0, 45.0, 41.2, 48.8)
          ..quadraticBezierTo(43.0, 43.0, 43.2, 35.0)
          ..close();
        _shape(canvas, sideBurnL, p.hair, outline: p.ink, stroke: 1.4);
        final Path sideBurnR = Path()
          ..moveTo(81.8, 34.4)
          ..quadraticBezierTo(81.0, 45.0, 78.8, 48.8)
          ..quadraticBezierTo(77.0, 43.0, 76.8, 35.0)
          ..close();
        _shape(canvas, sideBurnR, p.hair, outline: p.ink, stroke: 1.4);
      case AyouCharacterLook.forestScout:
        final Path fringe = Path()
          ..moveTo(40.2, 33.8)
          ..quadraticBezierTo(43.8, 27.4, 52.2, 25.8)
          ..quadraticBezierTo(47.8, 31.2, 46.2, 37.8)
          ..quadraticBezierTo(43.0, 37.2, 40.2, 33.8)
          ..close();
        _shape(canvas, fringe, p.hair, outline: p.ink, stroke: 1.4);
        final Path fringeR = Path()
          ..moveTo(79.8, 33.8)
          ..quadraticBezierTo(76.2, 27.4, 67.8, 25.8)
          ..quadraticBezierTo(72.2, 31.2, 73.8, 37.8)
          ..quadraticBezierTo(77.0, 37.2, 79.8, 33.8)
          ..close();
        _shape(canvas, fringeR, p.hair, outline: p.ink, stroke: 1.4);
    }
  }

  void _paintEar(Canvas canvas, _LookPalette p, {required bool left}) {
    final double x = left ? 37.4 : 82.6;
    _oval(
      canvas,
      Rect.fromCenter(center: Offset(x, 43.2), width: 7.4, height: 10.6),
      p.skin,
      p.ink,
      1.45,
    );
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(x + (left ? 0.5 : -0.5), 43.6),
          width: 3.8,
          height: 5.8),
      left ? 4.5 : 1.4,
      1.7,
      false,
      _stroke(_alpha(p.skinShade, 0.9), 1.15),
    );
    if (look == AyouCharacterLook.islandGuide ||
        look == AyouCharacterLook.batikPoet) {
      _circle(canvas, Offset(x + (left ? -0.5 : 0.5), 47.6), 1.15, p.accent2,
          outline: p.ink, stroke: 0.65);
    }
  }

  void _paintBlush(Canvas canvas, _LookPalette p) {
    double strength = 0.36;
    if (pose == AyouCharacterPose.happy || pose == AyouCharacterPose.greeting) {
      strength = 0.56;
    } else if (pose == AyouCharacterPose.sleepy) {
      strength = 0.26;
    }
    final Paint blush = _fill(_alpha(p.blush, strength));
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(43.8, 51.0), width: 7.3, height: 3.8),
      blush,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: const Offset(76.2, 51.0), width: 7.3, height: 3.8),
      blush,
    );
    if (look == AyouCharacterLook.forestScout) {
      final Paint freckle = _fill(_alpha(p.skinShade, 0.9));
      for (final Offset dot in const <Offset>[
        Offset(43.6, 47.4),
        Offset(46.0, 48.5),
        Offset(73.8, 47.6),
        Offset(76.2, 48.6),
        Offset(58.4, 48.0),
        Offset(62.0, 48.3),
      ]) {
        canvas.drawCircle(dot, 0.68, freckle);
      }
    }
  }

  void _paintEyes(Canvas canvas, _LookPalette p, _Rig rig, double t) {
    final Paint brow = _stroke(p.ink, 1.75);
    final Paint lash = _stroke(p.ink, 2.35);

    if (pose == AyouCharacterPose.happy || pose == AyouCharacterPose.greeting) {
      // 笑眼弯成两道向上拱起的小月牙。
      final Path left = Path()
        ..moveTo(44.6, 43.6)
        ..quadraticBezierTo(49.5, 38.8, 54.4, 43.6);
      final Path right = Path()
        ..moveTo(65.6, 43.6)
        ..quadraticBezierTo(70.5, 38.8, 75.4, 43.6);
      canvas.drawPath(left, lash);
      canvas.drawPath(right, lash);
      canvas.drawPath(
        Path()
          ..moveTo(45.0, 34.6)
          ..quadraticBezierTo(49.2, 32.5, 53.6, 34.0),
        brow,
      );
      canvas.drawPath(
        Path()
          ..moveTo(66.4, 34.0)
          ..quadraticBezierTo(70.8, 32.5, 75.0, 34.6),
        brow,
      );
      return;
    }

    if (pose == AyouCharacterPose.sleepy) {
      // 眼皮下垂：用向下弯的短弧，配合下垂的眉毛。
      final Path left = Path()
        ..moveTo(45.0, 43.4)
        ..quadraticBezierTo(49.4, 46.6, 53.8, 43.4);
      final Path right = Path()
        ..moveTo(66.2, 43.4)
        ..quadraticBezierTo(70.6, 46.6, 75.0, 43.4);
      canvas.drawPath(left, lash);
      canvas.drawPath(right, lash);
      canvas.drawPath(
        Path()
          ..moveTo(44.6, 35.0)
          ..quadraticBezierTo(49.0, 34.0, 53.2, 35.8),
        brow,
      );
      canvas.drawPath(
        Path()
          ..moveTo(66.8, 35.8)
          ..quadraticBezierTo(71.0, 34.0, 75.4, 35.0),
        brow,
      );
      return;
    }

    // 普通眼睛：深色竖椭圆 + 两枚高光；待机时眨一次眼。
    if (pose == AyouCharacterPose.idle && rig.blink > 0.82) {
      final Path left = Path()
        ..moveTo(45.2, 43.4)
        ..quadraticBezierTo(49.5, 45.9, 53.8, 43.4);
      final Path right = Path()
        ..moveTo(66.2, 43.4)
        ..quadraticBezierTo(70.5, 45.9, 74.8, 43.4);
      canvas.drawPath(left, lash);
      canvas.drawPath(right, lash);
    } else {
      final bool listening = pose == AyouCharacterPose.listening;
      final bool thinking = pose == AyouCharacterPose.thinking;
      final double eyeW = listening ? 6.1 : 5.85;
      final double eyeH = listening ? 8.7 : 8.2;
      final Offset lookAt = thinking
          ? const Offset(1.75, -1.95)
          : listening
              ? const Offset(-1.15, -0.25)
              : Offset.zero;
      final double scaleY = 1.0 - rig.blink * 0.25;
      for (final double cx in <double>[49.6, 70.4]) {
        final Offset center = Offset(cx + lookAt.dx, 42.7 + lookAt.dy);
        canvas.drawOval(
          Rect.fromCenter(
            center: center,
            width: eyeW,
            height: eyeH * scaleY,
          ),
          _fill(p.ink),
        );
        canvas.drawCircle(
          Offset(center.dx - 1.18, center.dy - 1.5),
          listening ? 1.35 : 1.2,
          _fill(p.cream),
        );
        canvas.drawCircle(
          Offset(center.dx + 1.35, center.dy + 1.6),
          0.58,
          _fill(_alpha(p.cream, 0.72)),
        );
      }
    }

    // 眉毛：思考时一高一低，倾听/讲解时轻轻上扬。
    if (pose == AyouCharacterPose.thinking) {
      canvas.drawPath(
        Path()
          ..moveTo(44.6, 34.6)
          ..quadraticBezierTo(48.8, 31.1, 53.6, 33.3),
        brow,
      );
      canvas.drawPath(
        Path()
          ..moveTo(66.4, 34.2)
          ..quadraticBezierTo(70.6, 33.6, 75.0, 35.4),
        brow,
      );
    } else if (pose == AyouCharacterPose.listening) {
      canvas.drawPath(
        Path()
          ..moveTo(44.8, 34.1)
          ..quadraticBezierTo(49.2, 31.9, 53.8, 33.4),
        brow,
      );
      canvas.drawPath(
        Path()
          ..moveTo(66.2, 33.4)
          ..quadraticBezierTo(70.8, 31.9, 75.2, 34.1),
        brow,
      );
    } else if (pose == AyouCharacterPose.explaining ||
        pose == AyouCharacterPose.reminding) {
      canvas.drawPath(
        Path()
          ..moveTo(45.0, 34.0)
          ..quadraticBezierTo(49.2, 31.8, 53.8, 33.5),
        brow,
      );
      canvas.drawPath(
        Path()
          ..moveTo(66.2, 33.5)
          ..quadraticBezierTo(70.8, 31.8, 75.0, 34.0),
        brow,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(45.0, 34.4)
          ..quadraticBezierTo(49.2, 33.0, 53.6, 34.2),
        brow,
      );
      canvas.drawPath(
        Path()
          ..moveTo(66.4, 34.2)
          ..quadraticBezierTo(70.8, 33.0, 75.0, 34.4),
        brow,
      );
    }
  }

  void _paintNose(Canvas canvas, _LookPalette p) {
    final Paint nose = _stroke(_alpha(p.skinShade, 0.95), 1.3);
    canvas.drawPath(
      Path()
        ..moveTo(59.4, 47.6)
        ..quadraticBezierTo(60.6, 50.1, 62.1, 48.7),
      nose,
    );
  }

  void _paintMouth(Canvas canvas, _LookPalette p, _Rig rig) {
    final Color mouthFill = p.mouth;
    final Color tongue = const Color(0xFFF58F86);
    switch (pose) {
      case AyouCharacterPose.idle:
        canvas.drawPath(
          Path()
            ..moveTo(54.8, 55.4)
            ..quadraticBezierTo(60.0, 59.2, 65.2, 55.4),
          _stroke(p.ink, 1.9),
        );
      case AyouCharacterPose.listening:
        canvas.drawPath(
          Path()
            ..moveTo(56.0, 55.6)
            ..quadraticBezierTo(60.0, 58.7, 64.0, 55.6),
          _stroke(p.ink, 1.85),
        );
      case AyouCharacterPose.thinking:
        _oval(
          canvas,
          Rect.fromCenter(
            center: const Offset(63.8, 56.0),
            width: 4.2,
            height: 4.4,
          ),
          mouthFill,
          p.ink,
          1.3,
        );
      case AyouCharacterPose.explaining:
        final double open = 3.3 + 3.8 * rig.talk;
        final double width = 8.0 + 1.4 * rig.talk;
        final Rect mouth = Rect.fromCenter(
          center: const Offset(60, 56.6),
          width: width,
          height: open,
        );
        _oval(canvas, mouth, mouthFill, p.ink, 1.45);
        canvas.save();
        canvas.clipPath(Path()..addOval(mouth));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(60, 58.0 + open * 0.22),
            width: width * 0.64,
            height: open * 0.4,
          ),
          _fill(tongue),
        );
        canvas.restore();
      case AyouCharacterPose.reminding:
        final double open = 4.4 + 1.8 * (rig.talk - 0.35).clamp(0.0, 1.0);
        final Path smile = Path()
          ..moveTo(52.6, 53.2)
          ..quadraticBezierTo(60, 56.0, 67.4, 53.2)
          ..quadraticBezierTo(65.2, 53.2 + open + 3.2, 60, 53.2 + open + 3.5)
          ..quadraticBezierTo(54.8, 53.2 + open + 3.2, 52.6, 53.2)
          ..close();
        _shape(canvas, smile, mouthFill, outline: p.ink, stroke: 1.45);
        canvas.save();
        canvas.clipPath(smile);
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(60, 61.2),
            width: 7.6,
            height: 3.5,
          ),
          _fill(tongue),
        );
        canvas.restore();
      case AyouCharacterPose.greeting:
      case AyouCharacterPose.happy:
        final bool big = pose == AyouCharacterPose.happy;
        final double half = big ? 8.4 : 7.6;
        final double dip = big ? 9.2 : 8.4;
        final Path smile = Path()
          ..moveTo(60 - half, 53.1)
          ..quadraticBezierTo(60, 56.0, 60 + half, 53.1)
          ..quadraticBezierTo(60 + half - 2.6, 53.1 + dip, 60, 53.1 + dip + 0.3)
          ..quadraticBezierTo(60 - half + 2.6, 53.1 + dip, 60 - half, 53.1)
          ..close();
        _shape(canvas, smile, mouthFill, outline: p.ink, stroke: 1.45);
        canvas.save();
        canvas.clipPath(smile);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(60, 57.8 + dip * 0.35),
            width: big ? 8.0 : 7.2,
            height: big ? 3.8 : 3.4,
          ),
          _fill(tongue),
        );
        canvas.restore();
      case AyouCharacterPose.sleepy:
        final double open = 4.8 + 1.4 * rig.wave.abs();
        _oval(
          canvas,
          Rect.fromCenter(
            center: const Offset(60, 56.6),
            width: open + 1.0,
            height: open + 1.8,
          ),
          mouthFill,
          p.ink,
          1.35,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(60, 58.5),
            width: open * 0.48,
            height: 1.8,
          ),
          _fill(tongue),
        );
    }
  }

  void _paintHeadAccessory(
    Canvas canvas,
    _LookPalette p,
    _Rig rig,
    double t,
  ) {
    switch (look) {
      case AyouCharacterLook.islandGuide:
        _paintStrawHat(canvas, p, t);
      case AyouCharacterLook.batikPoet:
        _paintRoundGlasses(canvas, p);
      case AyouCharacterLook.kopiBuddy:
        _paintNewsboyCap(canvas, p);
      case AyouCharacterLook.forestScout:
        _paintHeadband(canvas, p, t);
    }
  }

  void _paintStrawHat(Canvas canvas, _LookPalette p, double t) {
    final Path brim = Path()
      ..addOval(
        Rect.fromCenter(
          center: const Offset(60, 23.6),
          width: 77,
          height: 18.4,
        ),
      );
    canvas.drawPath(brim, _fill(p.sandDeep));
    canvas.save();
    canvas.clipPath(brim);
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(60, 22.2),
        width: 76.0,
        height: 16.8,
      ),
      _fill(p.sand),
    );
    // 编织纹：两道很轻的弧线，不抢面部表情。
    final Paint weave = _stroke(_alpha(p.sandDeep, 0.5), 0.9);
    for (final double inset in <double>[6.0, 9.6]) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(60, 22.6),
          width: 76 - inset * 2,
          height: 16.8 - inset * 0.62,
        ),
        0.12,
        math.pi - 0.24,
        false,
        weave,
      );
    }
    canvas.restore();
    canvas.drawPath(brim, _stroke(p.ink, 1.75));

    final Path crown = Path()
      ..moveTo(41.8, 23.0)
      ..cubicTo(40.8, 12.0, 47.4, 6.5, 60.0, 6.5)
      ..cubicTo(72.6, 6.5, 79.2, 12.0, 78.2, 23.0)
      ..quadraticBezierTo(60, 27.8, 41.8, 23.0)
      ..close();
    _shape(canvas, crown, p.sand);
    canvas.save();
    canvas.clipPath(crown);
    final Path shade = Path()
      ..moveTo(66.0, 4)
      ..cubicTo(75.0, 9, 77.2, 17, 77.8, 25)
      ..lineTo(88, 25)
      ..lineTo(88, 4)
      ..close();
    canvas.drawPath(shade, _fill(_alpha(p.sandDeep, 0.48)));
    final Rect band = Rect.fromLTWH(38, 15.0, 44, 6.6);
    canvas.drawRect(band, _fill(p.accent));
    canvas.drawRect(
      const Rect.fromLTWH(38, 17.1, 44, 1.0),
      _fill(_alpha(p.accent2, 0.9)),
    );
    canvas.restore();
    canvas.drawPath(crown, _stroke(p.ink, 1.75));
    canvas.drawLine(
      const Offset(42.0, 23.6),
      const Offset(78.0, 23.6),
      _stroke(_alpha(p.ink, 0.4), 1.1),
    );
    canvas.drawPath(
      Path()
        ..moveTo(43.8, 15.2)
        ..quadraticBezierTo(49.0, 9.3, 56.4, 8.5),
      _stroke(_alpha(p.cream, 0.45), 1.45),
    );

    // 珊瑚色帽带结、飘带与一朵鸡蛋花。
    final double flutter = math.sin(t) * 0.7;
    final Path ribbonA = Path()
      ..moveTo(78.6, 22.0)
      ..quadraticBezierTo(84.8 + flutter, 25.0, 86.0 + flutter, 30.8)
      ..lineTo(83.6 + flutter, 30.0)
      ..quadraticBezierTo(82.0, 26.0, 78.0, 24.2)
      ..close();
    _shape(canvas, ribbonA, p.accent, outline: p.ink, stroke: 1.15);
    final Path ribbonB = Path()
      ..moveTo(77.4, 23.4)
      ..quadraticBezierTo(80.4 + flutter, 27.4, 79.2 + flutter, 31.6)
      ..lineTo(77.2, 30.4)
      ..quadraticBezierTo(78.0, 26.8, 76.0, 24.2)
      ..close();
    _shape(canvas, ribbonB, p.accentDark, outline: p.ink, stroke: 1.1);
    _circle(canvas, const Offset(78.3, 22.8), 2.5, p.accent,
        outline: p.ink, stroke: 1.15);

    final Offset flower = const Offset(83.4, 23.2);
    for (int i = 0; i < 5; i++) {
      final double angle = -math.pi / 2 + i * math.pi * 2 / 5;
      _oval(
        canvas,
        Rect.fromCenter(
          center: Offset(
            flower.dx + math.cos(angle) * 3.3,
            flower.dy + math.sin(angle) * 2.8,
          ),
          width: 4.5,
          height: 3.5,
        ),
        p.cream,
        _alpha(p.ink, 0.7),
        0.85,
      );
    }
    _circle(canvas, flower, 1.9, p.accent2, outline: p.ink, stroke: 0.85);
  }

  void _paintRoundGlasses(Canvas canvas, _LookPalette p) {
    final Paint frame = _stroke(p.accent, 1.75);
    final Paint lens = _fill(_alpha(p.cream, 0.11));
    for (final double cx in <double>[49.6, 70.4]) {
      canvas.drawCircle(Offset(cx, 42.8), 8.2, lens);
      canvas.drawCircle(Offset(cx, 42.8), 8.2, frame);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, 42.8), radius: 6.3),
        3.6,
        1.1,
        false,
        _stroke(_alpha(p.cream, 0.55), 1.1),
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(57.8, 42.2)
        ..quadraticBezierTo(60.0, 40.8, 62.2, 42.2),
      frame,
    );
    canvas.drawLine(const Offset(41.4, 41.8), const Offset(37.8, 40.8), frame);
    canvas.drawLine(const Offset(78.6, 41.8), const Offset(82.2, 40.8), frame);
  }

  void _paintNewsboyCap(Canvas canvas, _LookPalette p) {
    // 帽檐在后、帽身压上，形成茶室伙计的顽皮轮廓。
    final Path visor = Path()
      ..moveTo(58.0, 23.0)
      ..cubicTo(69.0, 21.0, 85.0, 22.6, 88.4, 28.2)
      ..cubicTo(82.6, 32.0, 67.0, 30.2, 56.8, 27.0)
      ..close();
    _shape(canvas, visor, p.capDark, outline: p.ink, stroke: 1.65);
    canvas.drawPath(
      Path()
        ..moveTo(62.2, 25.7)
        ..quadraticBezierTo(74.0, 24.8, 84.0, 27.8),
      _stroke(_alpha(p.cream, 0.3), 1.05),
    );

    final Path dome = Path()
      ..moveTo(39.4, 25.4)
      ..cubicTo(38.2, 14.2, 48.8, 8.0, 62.0, 8.0)
      ..cubicTo(75.2, 8.0, 83.0, 14.6, 81.4, 25.4)
      ..quadraticBezierTo(60.0, 20.2, 39.4, 25.4)
      ..close();
    _shape(canvas, dome, p.accentDark, outline: p.ink, stroke: 1.75);
    // 帽身拼缝。
    final Paint seam = _stroke(_alpha(p.ink, 0.62), 1.15);
    canvas.drawPath(
      Path()
        ..moveTo(60.8, 8.6)
        ..quadraticBezierTo(55.0, 15.4, 52.0, 22.0),
      seam,
    );
    canvas.drawPath(
      Path()
        ..moveTo(61.2, 8.6)
        ..quadraticBezierTo(67.2, 15.0, 70.6, 22.4),
      seam,
    );
    canvas.drawPath(
      Path()
        ..moveTo(43.6, 17.8)
        ..quadraticBezierTo(50.0, 14.0, 56.8, 10.2),
      _stroke(_alpha(p.accentLight, 0.5), 1.3),
    );
    // 金棕色帽带与小扣。
    _circle(canvas, const Offset(60.4, 8.3), 2.35, p.accent2,
        outline: p.ink, stroke: 1.15);
    final RRect badge = RRect.fromRectAndRadius(
      const Rect.fromLTWH(45.4, 18.0, 5.2, 4.3),
      const Radius.circular(1.4),
    );
    canvas.drawRRect(badge, _fill(p.accent2));
    canvas.drawRRect(badge, _stroke(p.ink, 0.95));
  }

  void _paintHeadband(Canvas canvas, _LookPalette p, double t) {
    final double flutter = math.sin(t) * 0.8;
    final Path tailA = Path()
      ..moveTo(80.4, 28.6)
      ..quadraticBezierTo(89.0 + flutter, 26.2, 93.8 + flutter, 28.8)
      ..lineTo(90.2 + flutter, 32.4)
      ..quadraticBezierTo(86.0 + flutter, 30.0, 80.2, 31.6)
      ..close();
    _shape(canvas, tailA, p.accent, outline: p.ink, stroke: 1.3);
    final Path tailB = Path()
      ..moveTo(80.6, 30.4)
      ..quadraticBezierTo(88.4 + flutter, 33.0, 91.2 + flutter, 38.2)
      ..lineTo(87.8 + flutter, 37.0)
      ..quadraticBezierTo(84.6 + flutter, 33.4, 80.0, 32.8)
      ..close();
    _shape(canvas, tailB, p.accentDark, outline: p.ink, stroke: 1.2);

    final Path band = Path()
      ..moveTo(38.0, 32.2)
      ..quadraticBezierTo(58.0, 22.4, 82.0, 32.2)
      ..lineTo(82.0, 27.4)
      ..quadraticBezierTo(58.0, 18.2, 38.0, 27.4)
      ..close();
    _shape(canvas, band, p.accent2, outline: p.ink, stroke: 1.6);
    canvas.drawPath(
      Path()
        ..moveTo(42.0, 28.2)
        ..quadraticBezierTo(59.0, 21.8, 77.8, 28.0),
      _stroke(_alpha(p.cream, 0.52), 1.0),
    );
    _circle(canvas, const Offset(80.8, 29.9), 2.7, p.accent,
        outline: p.ink, stroke: 1.2);

    // 叶片徽针。
    canvas.save();
    canvas.translate(45.2, 28.8);
    canvas.rotate(-0.45);
    _oval(
        canvas,
        Rect.fromCenter(center: const Offset(-1.2, 0), width: 6.5, height: 3.5),
        p.outfitDark,
        p.ink,
        1.0);
    _oval(
        canvas,
        Rect.fromCenter(
            center: const Offset(2.2, -0.7), width: 6.2, height: 3.3),
        p.sand,
        p.ink,
        1.0);
    canvas.drawLine(
      const Offset(-3.4, 0.4),
      const Offset(3.8, -0.8),
      _stroke(_alpha(p.ink, 0.6), 0.8),
    );
    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // 双臂、手势与讲解笔记本
  // ---------------------------------------------------------------------------
  void _paintArm(
    Canvas canvas,
    _LookPalette p, {
    required bool left,
    required Offset shoulder,
    required Offset elbow,
    required Offset wrist,
    required _HandStyle style,
  }) {
    final _SleeveStyle sleeves = _sleeveStyle();
    final Offset dir = _unit(wrist - elbow);
    final Offset perp = Offset(-dir.dy, dir.dx);

    if (sleeves == _SleeveStyle.full) {
      _paintLimb(
        canvas,
        points: <Offset>[shoulder, elbow, wrist],
        widths: const <double>[11.6, 10.4, 8.9],
        colors: <Color>[p.sleeve, p.sleeve, p.sleeve],
        outline: p.ink,
      );
      // 袖口压线。
      final Offset cuffPoint = Offset.lerp(elbow, wrist, 0.8)!;
      _paintCuff(
        canvas,
        from: cuffPoint - perp * 4.8,
        to: cuffPoint + perp * 4.8,
        color: p.sleeveDark,
      );
      if (look == AyouCharacterLook.batikPoet) {
        _paintCuff(
          canvas,
          from: cuffPoint - perp * 2.1,
          to: cuffPoint + perp * 2.1,
          color: p.accent,
        );
      }
    } else if (sleeves == _SleeveStyle.short) {
      final Offset split = Offset.lerp(shoulder, elbow, 0.62)!;
      _paintLimb(
        canvas,
        points: <Offset>[shoulder, split, elbow, wrist],
        widths: const <double>[12.2, 11.4, 8.7, 8.2],
        colors: <Color>[p.sleeve, p.sleeve, p.skin, p.skin],
        outline: p.ink,
      );
      final Offset along = _unit(elbow - shoulder);
      final Offset across = Offset(-along.dy, along.dx);
      _paintCuff(
        canvas,
        from: split - across * 5.4,
        to: split + across * 5.4,
        color: p.sleeveDark,
      );
    } else {
      // 卷起长袖：上臂布料、肘部卷边、前臂皮肤。
      _paintLimb(
        canvas,
        points: <Offset>[shoulder, elbow, wrist],
        widths: const <double>[11.7, 10.6, 8.3],
        colors: <Color>[p.sleeve, p.sleeve, p.skin],
        outline: p.ink,
      );
      final Offset along = _unit(elbow - shoulder);
      final Offset across = Offset(-along.dy, along.dx);
      _paintCuff(
        canvas,
        from: elbow - across * 5.5 - along * 0.3,
        to: elbow + across * 5.5 - along * 0.3,
        color: p.sleeveDark,
      );
    }
    _paintHand(
      canvas,
      p,
      center: wrist,
      direction: dir,
      style: style,
      left: left,
    );
  }

  _SleeveStyle _sleeveStyle() {
    switch (look) {
      case AyouCharacterLook.islandGuide:
        return _SleeveStyle.short;
      case AyouCharacterLook.batikPoet:
        return _SleeveStyle.full;
      case AyouCharacterLook.kopiBuddy:
      case AyouCharacterLook.forestScout:
        return _SleeveStyle.rolled;
    }
  }

  void _paintHand(
    Canvas canvas,
    _LookPalette p, {
    required Offset center,
    required Offset direction,
    required _HandStyle style,
    required bool left,
  }) {
    final Offset dir = _unit(direction);
    final double angle = math.atan2(dir.dy, dir.dx);
    final double palmR = style == _HandStyle.open
        ? 5.35
        : style == _HandStyle.point
            ? 5.2
            : style == _HandStyle.fist
                ? 5.35
                : 4.95;
    void finger(double relativeAngle, double length, double radius) {
      final Offset fingerDir = Offset(
          math.cos(angle + relativeAngle), math.sin(angle + relativeAngle));
      final Offset start = center + fingerDir * (palmR * 0.4);
      final Offset end = center + fingerDir * (palmR + length);
      canvas.drawLine(
        start,
        end,
        _stroke(p.ink, radius * 2 + 3.0),
      );
      canvas.drawLine(
        start,
        end,
        _stroke(p.skin, radius * 2),
      );
    }

    switch (style) {
      case _HandStyle.open:
        for (final List<double> f in <List<double>>[
          <double>[-0.58, 5.0, 1.45],
          <double>[-0.2, 6.2, 1.5],
          <double>[0.2, 6.2, 1.5],
          <double>[0.58, 5.0, 1.45],
        ]) {
          finger(f[0], f[1], f[2]);
        }
        finger(left ? 1.32 : -1.32, 3.5, 1.75);
      case _HandStyle.smallOpen:
        for (final List<double> f in <List<double>>[
          <double>[-0.48, 3.4, 1.45],
          <double>[-0.15, 4.1, 1.5],
          <double>[0.2, 3.9, 1.5],
          <double>[0.52, 3.1, 1.4],
        ]) {
          finger(f[0], f[1], f[2]);
        }
        finger(left ? 1.3 : -1.3, 2.8, 1.65);
      case _HandStyle.point:
        finger(-0.05, 8.1, 1.65);
        // 其余手指蜷起，用拇指和两道小弧暗示。
        finger(left ? -0.62 : 0.62, 1.4, 1.6);
        finger(0.46, 1.1, 1.45);
        finger(0.82, 0.8, 1.3);
      case _HandStyle.relaxed:
        finger(0.42, 1.2, 1.55);
        // 拇指只露一小截。
        final Offset thumbDir = Offset(
          math.cos(angle + (left ? 1.1 : -1.1)),
          math.sin(angle + (left ? 1.1 : -1.1)),
        );
        canvas.drawLine(
          center + thumbDir * 2.6,
          center + thumbDir * 5.9,
          _stroke(p.ink, 5.2),
        );
        canvas.drawLine(
          center + thumbDir * 2.6,
          center + thumbDir * 5.8,
          _stroke(p.skin, 3.1),
        );
      case _HandStyle.fist:
        break;
    }

    _circle(canvas, center, palmR, p.skin, outline: p.ink, stroke: 1.65);
    if (style == _HandStyle.relaxed || style == _HandStyle.fist) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: palmR - 1.7),
        angle + 0.35,
        1.35,
        false,
        _stroke(_alpha(p.skinShade, 0.95), 1.15),
      );
    } else if (style == _HandStyle.point) {
      canvas.drawArc(
        Rect.fromCircle(center: center + dir * 0.3, radius: 2.7),
        angle + 0.8,
        1.9,
        false,
        _stroke(_alpha(p.skinShade, 0.95), 1.1),
      );
    } else {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: palmR - 1.6),
        angle + 1.9,
        1.1,
        false,
        _stroke(_alpha(p.skinShade, 0.9), 1.0),
      );
    }
  }

  void _paintProps(Canvas canvas, _LookPalette p, _Rig rig) {
    if (pose != AyouCharacterPose.explaining) {
      return;
    }
    // 左手捧着一本小导游手册：书脊颜色跟造型强调色，封面有一枚金叶。
    canvas.save();
    canvas.translate(rig.wristL.dx + 0.8, rig.wristL.dy + 1.4);
    canvas.rotate(-0.16);
    final RRect pages = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: const Offset(1.4, 0.8), width: 19.0, height: 13.4),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(pages, _fill(p.cream));
    canvas.drawRRect(pages, _stroke(p.ink, 1.55));
    final RRect cover = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: const Offset(-0.2, -0.2), width: 17.2, height: 12.4),
      const Radius.circular(2.0),
    );
    canvas.drawRRect(cover, _fill(p.accentDark));
    canvas.drawRRect(cover, _stroke(p.ink, 1.5));
    canvas.drawLine(
      const Offset(-6.0, -5.2),
      const Offset(-6.0, 5.2),
      _stroke(p.accent2, 1.3),
    );
    _star(canvas, const Offset(1.2, -0.5), 2.6, 1.1, p.accent2, points: 4);
    canvas.drawLine(
      const Offset(-2.4, 3.2),
      const Offset(5.0, 3.2),
      _stroke(_alpha(p.cream, 0.7), 1.0),
    );
    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // 动作特效与时间挂饰
  // ---------------------------------------------------------------------------
  void _paintEffects(Canvas canvas, _LookPalette p, _Rig rig, double t) {
    switch (pose) {
      case AyouCharacterPose.greeting:
        final Offset hand = rig.wristR;
        final Paint wavePaint = _stroke(_alpha(p.accent, 0.8), 2.0);
        for (int i = 0; i < 2; i++) {
          final double r = 11.0 + i * 4.6;
          canvas.drawArc(
            Rect.fromCircle(
                center: Offset(hand.dx - 1.0, hand.dy + 2.0), radius: r),
            -1.05,
            0.72,
            false,
            wavePaint,
          );
        }
        _star(canvas, const Offset(16.5, 38.0), 2.4 + 0.3 * rig.absWave, 1.0,
            p.accent2,
            points: 4);
      case AyouCharacterPose.explaining:
        final double pulse = 0.75 + 0.25 * math.sin(t + 0.4);
        _star(canvas, const Offset(96.4, 24.8), 2.8 * pulse, 1.05, p.accent2,
            points: 4);
        _star(canvas, const Offset(103.8, 31.2), 1.9 * pulse, 0.85, p.accent,
            points: 4);
        canvas.drawCircle(
          const Offset(91.0, 18.8),
          1.25,
          _fill(_alpha(p.accent, 0.8)),
        );
      case AyouCharacterPose.happy:
        final double pulse = 0.8 + 0.2 * rig.wave;
        _star(canvas, const Offset(102.2, 40.6), 3.4 * pulse, 1.35, p.accent2,
            points: 4);
        _star(canvas, const Offset(14.2, 51.0), 2.6 * pulse, 1.05, p.accent,
            points: 4);
        _star(canvas, const Offset(105.0, 70.0), 2.1 * pulse, 0.9, p.accent2,
            points: 4);
        _circle(canvas, const Offset(16.0, 64.0), 1.4, p.accent);
        _circle(canvas, const Offset(101.8, 55.8), 1.25, p.outfit);
        _circle(canvas, const Offset(24.0, 24.0), 1.15, p.accent2);
      case AyouCharacterPose.listening:
        final Paint sound = _stroke(_alpha(p.outfit, 0.78), 1.9);
        for (int i = 0; i < 3; i++) {
          final double r = 8.6 + i * 4.0;
          canvas.drawArc(
            Rect.fromCircle(center: const Offset(82.4, 47.8), radius: r),
            0.06,
            0.98,
            false,
            sound,
          );
        }
      case AyouCharacterPose.thinking:
        final double drift = 0.5 * rig.wave;
        _thoughtBubble(canvas, p, Offset(90.0, 27.0 - drift * 0.4), 2.7);
        _thoughtBubble(canvas, p, Offset(98.4, 19.8 + drift * 0.3), 3.7);
        _thoughtBubble(canvas, p, Offset(107.0, 11.2 - drift * 0.3), 2.5);
      case AyouCharacterPose.reminding:
        final double pulse = 0.8 + 0.2 * math.sin(t * 1.5);
        _star(canvas, const Offset(101.0, 24.4), 3.3 * pulse, 1.25, p.accent2,
            points: 4);
        _star(canvas, const Offset(106.2, 32.6), 1.9 * pulse, 0.85, p.accent,
            points: 4);
        canvas.drawArc(
          Rect.fromCircle(center: rig.wristR, radius: 12.6),
          -1.2,
          0.55,
          false,
          _stroke(_alpha(p.accent2, 0.85), 2.0),
        );
      case AyouCharacterPose.sleepy:
        // 身体伏低后，三个逐渐变大的 Z 在头侧上方轻飘，不把轮廓拉回直立。
        final double drift = rig.wave * 1.2;
        _letterZ(canvas, 84.0 + drift * 0.4, 81.0 - drift * 0.25, 4.0,
            _alpha(p.outfit, 0.86), 1.9);
        _letterZ(canvas, 92.0 + drift * 0.55, 73.0 - drift * 0.4, 5.2,
            _alpha(p.outfit, 0.72), 2.1);
        _letterZ(canvas, 101.0 + drift * 0.7, 64.0 - drift * 0.55, 6.2,
            _alpha(p.outfit, 0.6), 2.2);
      case AyouCharacterPose.idle:
        break;
    }
  }

  void _thoughtBubble(Canvas canvas, _LookPalette p, Offset center, double r) {
    _circle(canvas, center, r, p.cream,
        outline: _alpha(p.ink, 0.72), stroke: 1.45);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.52),
      3.7,
      1.3,
      false,
      _stroke(_alpha(p.outfit, 0.75), 1.2),
    );
  }

  void _letterZ(
    Canvas canvas,
    double x,
    double y,
    double size,
    Color color,
    double strokeWidth,
  ) {
    final double h = size * 1.14;
    final Path z = Path()
      ..moveTo(x - size / 2, y - h / 2)
      ..lineTo(x + size / 2, y - h / 2)
      ..lineTo(x - size / 2, y + h / 2)
      ..lineTo(x + size / 2, y + h / 2);
    canvas.drawPath(z, _stroke(color, strokeWidth));
  }

  void _paintTimeCharm(Canvas canvas, _LookPalette p, double t) {
    // 只有待机把时间挂饰放在右上，其余动作/气泡在右侧，挂饰固定在左上。
    final Offset center = pose == AyouCharacterPose.idle
        ? const Offset(105.0, 16.2)
        : const Offset(15.0, 17.0);
    final AyouTimeReminderKind kind = longStudy
        ? AyouTimeReminderKind.longStudy
        : switch (period) {
            AyouDayPeriod.morning => AyouTimeReminderKind.morning,
            AyouDayPeriod.noon => AyouTimeReminderKind.noon,
            AyouDayPeriod.afternoon => AyouTimeReminderKind.afternoon,
            AyouDayPeriod.evening => AyouTimeReminderKind.evening,
            AyouDayPeriod.night => AyouTimeReminderKind.night,
          };
    final Color disc;
    switch (kind) {
      case AyouTimeReminderKind.morning:
        disc = const Color(0xFFFFF2CF);
      case AyouTimeReminderKind.noon:
        disc = const Color(0xFFFFEAD9);
      case AyouTimeReminderKind.afternoon:
        disc = const Color(0xFFE2F5ED);
      case AyouTimeReminderKind.evening:
        disc = const Color(0xFFFFE4C9);
      case AyouTimeReminderKind.night:
        disc = const Color(0xFF2D3E63);
      case AyouTimeReminderKind.longStudy:
        disc = const Color(0xFFFFE4DC);
    }
    canvas.drawCircle(center, 10.4, _fill(disc));
    canvas.drawCircle(
      center,
      10.4,
      _stroke(
        kind == AyouTimeReminderKind.night
            ? _alpha(Colors.white, 0.28)
            : _alpha(p.ink, 0.2),
        1.15,
      ),
    );
    final double pulse = 0.5 + 0.5 * math.sin(t);
    switch (kind) {
      case AyouTimeReminderKind.morning:
        _paintSun(canvas, center + const Offset(-0.4, 0.7), 4.25,
            const Color(0xFFF6A623), 7, pulse,
            rising: true);
      case AyouTimeReminderKind.noon:
        // 一碗热汤/饭：珊瑚色碗身与三缕热气。
        final Path bowl = Path()
          ..moveTo(center.dx - 6.0, center.dy + 0.2)
          ..quadraticBezierTo(
              center.dx - 5.2, center.dy + 5.4, center.dx, center.dy + 5.6)
          ..quadraticBezierTo(center.dx + 5.2, center.dy + 5.4, center.dx + 6.0,
              center.dy + 0.2)
          ..close();
        _shape(canvas, bowl, const Color(0xFFE96858),
            outline: p.ink, stroke: 1.1);
        canvas.drawLine(
          Offset(center.dx - 4.0, center.dy + 2.2),
          Offset(center.dx + 4.0, center.dy + 2.2),
          _stroke(const Color(0xFFFFD9B5), 1.1),
        );
        for (final double dx in <double>[-2.8, 0, 2.8]) {
          canvas.drawPath(
            Path()
              ..moveTo(center.dx + dx, center.dy - 1.4)
              ..quadraticBezierTo(center.dx + dx - 1.1, center.dy - 3.0,
                  center.dx + dx, center.dy - 4.8),
            _stroke(const Color(0xFFD98C3D), 1.1),
          );
        }
      case AyouTimeReminderKind.afternoon:
        // 冰饮杯与吸管。
        final Path cup = Path()
          ..moveTo(center.dx - 4.2, center.dy - 2.4)
          ..lineTo(center.dx + 4.2, center.dy - 2.4)
          ..lineTo(center.dx + 3.0, center.dy + 5.4)
          ..lineTo(center.dx - 3.0, center.dy + 5.4)
          ..close();
        _shape(canvas, cup, const Color(0xFF2A9D8F),
            outline: p.ink, stroke: 1.1);
        canvas.drawLine(
          Offset(center.dx + 1.2, center.dy - 1.0),
          Offset(center.dx + 3.4, center.dy - 6.1),
          _stroke(const Color(0xFFEF6F61), 1.8),
        );
        canvas.drawLine(
          Offset(center.dx - 2.6, center.dy + 2.1),
          Offset(center.dx + 2.6, center.dy + 2.1),
          _stroke(_alpha(Colors.white, 0.72), 1.1),
        );
        for (final double dx in <double>[-1.7, 0.2, 1.7]) {
          canvas.drawCircle(
            Offset(center.dx + dx, center.dy + 4.0),
            1.0,
            _fill(const Color(0xFF3B2A25)),
          );
        }
      case AyouTimeReminderKind.evening:
        // 落日贴着地平线。
        canvas.save();
        canvas
            .clipRect(Rect.fromLTWH(center.dx - 10, center.dy - 10, 20, 13.0));
        _paintSun(canvas, center + const Offset(0, 3.0), 4.3,
            const Color(0xFFF08A4B), 7, pulse,
            rising: false);
        canvas.restore();
        canvas.drawLine(
          Offset(center.dx - 6.0, center.dy + 3.5),
          Offset(center.dx + 6.4, center.dy + 3.5),
          _stroke(p.ink, 1.35),
        );
        canvas.drawLine(
          Offset(center.dx - 3.4, center.dy + 6.0),
          Offset(center.dx + 1.8, center.dy + 6.0),
          _stroke(_alpha(p.ink, 0.55), 1.1),
        );
      case AyouTimeReminderKind.night:
        // 月牙与两颗星。
        canvas.drawCircle(
          center + const Offset(-0.8, 0.2),
          4.9,
          _fill(const Color(0xFFFFE08A)),
        );
        canvas.drawCircle(
          center + const Offset(1.5, -1.0),
          4.3,
          _fill(disc),
        );
        _star(canvas, center + const Offset(4.6, -3.8), 1.6, 0.8,
            const Color(0xFFFFE08A),
            points: 4);
        _star(canvas, center + const Offset(4.8, 3.8), 1.1, 0.75,
            const Color(0xFFC8DAFF),
            points: 4);
      case AyouTimeReminderKind.longStudy:
        // 沙漏：提醒起身休息，而不是继续盯屏。
        final Paint frame = _stroke(p.ink, 1.35);
        canvas.drawLine(
          Offset(center.dx - 4.4, center.dy - 5.3),
          Offset(center.dx + 4.4, center.dy - 5.3),
          frame,
        );
        canvas.drawLine(
          Offset(center.dx - 4.4, center.dy + 5.3),
          Offset(center.dx + 4.4, center.dy + 5.3),
          frame,
        );
        final Path glassTop = Path()
          ..moveTo(center.dx - 3.4, center.dy - 4.2)
          ..quadraticBezierTo(
              center.dx - 3.0, center.dy - 0.4, center.dx, center.dy)
          ..quadraticBezierTo(center.dx + 3.0, center.dy + 0.4, center.dx + 3.4,
              center.dy + 4.2)
          ..lineTo(center.dx - 3.4, center.dy + 4.2)
          ..quadraticBezierTo(
              center.dx - 3.0, center.dy + 0.4, center.dx, center.dy)
          ..quadraticBezierTo(center.dx + 3.0, center.dy - 0.4, center.dx + 3.4,
              center.dy - 4.2)
          ..close();
        _shape(canvas, glassTop, const Color(0xFFEAF7F4),
            outline: p.ink, stroke: 1.2);
        canvas.drawCircle(
          center + const Offset(0, 2.9),
          2.05,
          _fill(const Color(0xFFF2B441)),
        );
        canvas.drawLine(
          Offset(center.dx - 1.8, center.dy - 2.7),
          Offset(center.dx + 1.8, center.dy - 2.7),
          _stroke(const Color(0xFFF2B441), 1.5),
        );
    }
  }

  void _paintSun(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    int rays,
    double pulse, {
    required bool rising,
  }) {
    canvas.drawCircle(center, radius, _fill(color));
    final Paint rayPaint = _stroke(color, 1.35);
    final double spin = rising ? (pulse - 0.5) * 0.25 : 0;
    for (int i = 0; i < rays; i++) {
      final double angle = spin + i * math.pi * 2 / rays;
      canvas.drawLine(
        center + Offset(math.cos(angle), math.sin(angle)) * (radius + 1.45),
        center + Offset(math.cos(angle), math.sin(angle)) * (radius + 3.0),
        rayPaint,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 基础绘制工具
  // ---------------------------------------------------------------------------
  void _paintLimb(
    Canvas canvas, {
    required List<Offset> points,
    required List<double> widths,
    required List<Color> colors,
    required Color outline,
  }) {
    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(
        points[i],
        points[i + 1],
        _stroke(outline, widths[i] + 3.1),
      );
    }
    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(
        points[i],
        points[i + 1],
        _stroke(colors[i], widths[i]),
      );
    }
  }

  void _paintCuff(
    Canvas canvas, {
    required Offset from,
    required Offset to,
    required Color color,
  }) {
    canvas.drawLine(from, to, _stroke(_alpha(color, 0.95), 1.45));
  }

  void _shape(
    Canvas canvas,
    Path path,
    Color fill, {
    Color? outline,
    double stroke = 1.7,
  }) {
    canvas.drawPath(path, _fill(fill));
    if (outline != null) {
      canvas.drawPath(path, _stroke(outline, stroke));
    }
  }

  void _oval(
    Canvas canvas,
    Rect rect,
    Color fill, [
    Color? outline,
    double stroke = 1.5,
  ]) {
    canvas.drawOval(rect, _fill(fill));
    if (outline != null) {
      canvas.drawOval(rect, _stroke(outline, stroke));
    }
  }

  void _circle(
    Canvas canvas,
    Offset center,
    double radius,
    Color fill, {
    Color? outline,
    double stroke = 1.5,
  }) {
    canvas.drawCircle(center, radius, _fill(fill));
    if (outline != null) {
      canvas.drawCircle(center, radius, _stroke(outline, stroke));
    }
  }

  void _star(
    Canvas canvas,
    Offset center,
    double radius,
    double waist,
    Color color, {
    int points = 4,
  }) {
    final Path path = Path();
    final int count = points * 2;
    for (int i = 0; i < count; i++) {
      final bool outer = i.isEven;
      final double angle = -math.pi / 2 + i * math.pi / points;
      final double r = outer ? radius : radius * waist;
      final Offset point = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, _fill(color));
  }

  Paint _fill(Color color) => Paint()
    ..color = color
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  Offset _unit(Offset value) {
    final double length = value.distance;
    if (length < 0.0001) {
      return const Offset(0, -1);
    }
    return value / length;
  }

  static Color _alpha(Color color, double alpha) =>
      color.withAlpha((alpha.clamp(0.0, 1.0) * 255).round());
}

class _Rig {
  const _Rig({
    required this.t,
    required this.wave,
    required this.absWave,
    required this.blink,
    required this.bodyDy,
    required this.bodyRot,
    required this.headRot,
    required this.headDy,
    required this.talk,
    required this.shoulderL,
    required this.shoulderR,
    required this.elbowL,
    required this.elbowR,
    required this.wristL,
    required this.wristR,
    required this.leftHand,
    required this.rightHand,
    required this.hipL,
    required this.hipR,
    required this.kneeL,
    required this.kneeR,
    required this.ankleL,
    required this.ankleR,
  });

  final double t;
  final double wave;
  final double absWave;
  final double blink;
  final double bodyDy;
  final double bodyRot;
  final double headRot;
  final double headDy;
  final double talk;
  final Offset shoulderL;
  final Offset shoulderR;
  final Offset elbowL;
  final Offset elbowR;
  final Offset wristL;
  final Offset wristR;
  final _HandStyle leftHand;
  final _HandStyle rightHand;
  final Offset hipL;
  final Offset hipR;
  final Offset kneeL;
  final Offset kneeR;
  final Offset ankleL;
  final Offset ankleR;
}

enum _HandStyle { relaxed, open, smallOpen, point, fist }

enum _SleeveStyle { short, rolled, full }

class _LookPalette {
  const _LookPalette({
    required this.ink,
    required this.skin,
    required this.skinShade,
    required this.blush,
    required this.hair,
    required this.hairLight,
    required this.outfit,
    required this.outfitDark,
    required this.sleeve,
    required this.sleeveDark,
    required this.accent,
    required this.accentDark,
    required this.accentLight,
    required this.accent2,
    required this.bottoms,
    required this.bottomsDark,
    required this.socks,
    required this.shoe,
    required this.shoeDark,
    required this.sole,
    required this.cream,
    required this.mouth,
    required this.sand,
    required this.sandDeep,
    required this.bag,
    required this.capDark,
  });

  final Color ink;
  final Color skin;
  final Color skinShade;
  final Color blush;
  final Color hair;
  final Color hairLight;
  final Color outfit;
  final Color outfitDark;
  final Color sleeve;
  final Color sleeveDark;
  final Color accent;
  final Color accentDark;
  final Color accentLight;
  final Color accent2;
  final Color bottoms;
  final Color bottomsDark;
  final Color socks;
  final Color shoe;
  final Color shoeDark;
  final Color sole;
  final Color cream;
  final Color mouth;
  final Color sand;
  final Color sandDeep;
  final Color bag;
  final Color capDark;

  factory _LookPalette.forLook(AyouCharacterLook look) {
    switch (look) {
      case AyouCharacterLook.islandGuide:
        return const _LookPalette(
          ink: Color(0xFF3B2823),
          skin: Color(0xFFF2C59F),
          skinShade: Color(0xFFD79A74),
          blush: Color(0xFFF28B82),
          hair: Color(0xFF4A2D2A),
          hairLight: Color(0xFF8D6155),
          outfit: Color(0xFF2A9D8F),
          outfitDark: Color(0xFF1B766D),
          sleeve: Color(0xFFFFF1D8),
          sleeveDark: Color(0xFFD9BE91),
          accent: Color(0xFFEF6F61),
          accentDark: Color(0xFFB84943),
          accentLight: Color(0xFFFF9B88),
          accent2: Color(0xFFF2B441),
          bottoms: Color(0xFFD7B37E),
          bottomsDark: Color(0xFFB58B58),
          socks: Color(0xFFFFF2DD),
          shoe: Color(0xFF8B5734),
          shoeDark: Color(0xFF5D3820),
          sole: Color(0xFF5D3820),
          cream: Color(0xFFFFF5E3),
          mouth: Color(0xFF7B302A),
          sand: Color(0xFFEBC57B),
          sandDeep: Color(0xFFC08F4B),
          bag: Color(0xFFC6965E),
          capDark: Color(0xFF6F4528),
        );
      case AyouCharacterLook.batikPoet:
        return const _LookPalette(
          ink: Color(0xFF2C2430),
          skin: Color(0xFFD39B72),
          skinShade: Color(0xFFB27956),
          blush: Color(0xFFD9786C),
          hair: Color(0xFF2A2027),
          hairLight: Color(0xFF6C5A68),
          outfit: Color(0xFF304580),
          outfitDark: Color(0xFF1D2B58),
          sleeve: Color(0xFF304580),
          sleeveDark: Color(0xFFE8C46B),
          accent: Color(0xFFE9C46A),
          accentDark: Color(0xFFA77932),
          accentLight: Color(0xFFFFE4A1),
          accent2: Color(0xFFE76F51),
          bottoms: Color(0xFF30364D),
          bottomsDark: Color(0xFF1F2435),
          socks: Color(0xFFFFF0D2),
          shoe: Color(0xFF8B5B3B),
          shoeDark: Color(0xFF5E3B25),
          sole: Color(0xFF5E3B25),
          cream: Color(0xFFFFF0D2),
          mouth: Color(0xFF702F2D),
          sand: Color(0xFFE9C46A),
          sandDeep: Color(0xFFA77932),
          bag: Color(0xFF9A6E4D),
          capDark: Color(0xFF3B2E3E),
        );
      case AyouCharacterLook.kopiBuddy:
        return const _LookPalette(
          ink: Color(0xFF30211B),
          skin: Color(0xFFBE805D),
          skinShade: Color(0xFF9A6144),
          blush: Color(0xFFE17866),
          hair: Color(0xFF2D211E),
          hairLight: Color(0xFF7A5B4F),
          outfit: Color(0xFFFFEBC8),
          outfitDark: Color(0xFFE0C497),
          sleeve: Color(0xFFFFEBC8),
          sleeveDark: Color(0xFFC7A677),
          accent: Color(0xFFCC8A4B),
          accentDark: Color(0xFF9B5F2C),
          accentLight: Color(0xFFE3A86A),
          accent2: Color(0xFF267076),
          bottoms: Color(0xFF2A5A63),
          bottomsDark: Color(0xFF1C4148),
          socks: Color(0xFFFFF2DD),
          shoe: Color(0xFFF8ECD2),
          shoeDark: Color(0xFFB79F78),
          sole: Color(0xFF8D6E4A),
          cream: Color(0xFFFFF3DD),
          mouth: Color(0xFF6D2D26),
          sand: Color(0xFFF0C77B),
          sandDeep: Color(0xFFBE8B4B),
          bag: Color(0xFFC58B4C),
          capDark: Color(0xFF6B4327),
        );
      case AyouCharacterLook.forestScout:
        return const _LookPalette(
          ink: Color(0xFF2D2621),
          skin: Color(0xFFDDA87B),
          skinShade: Color(0xFFBB845B),
          blush: Color(0xFFE78372),
          hair: Color(0xFF332921),
          hairLight: Color(0xFF816756),
          outfit: Color(0xFF2F8064),
          outfitDark: Color(0xFF1F5C47),
          sleeve: Color(0xFF2F8064),
          sleeveDark: Color(0xFFC7A86B),
          accent: Color(0xFFF08A4B),
          accentDark: Color(0xFFB86130),
          accentLight: Color(0xFFFFB27D),
          accent2: Color(0xFFF1BC4A),
          bottoms: Color(0xFF53463B),
          bottomsDark: Color(0xFF382F28),
          socks: Color(0xFFF1BC4A),
          shoe: Color(0xFF1F6B73),
          shoeDark: Color(0xFF13494F),
          sole: Color(0xFF13343A),
          cream: Color(0xFFFFF1D8),
          mouth: Color(0xFF6E2F27),
          sand: Color(0xFFEACB8A),
          sandDeep: Color(0xFFB38A50),
          bag: Color(0xFFC6975F),
          capDark: Color(0xFF6B4327),
        );
    }
  }
}
