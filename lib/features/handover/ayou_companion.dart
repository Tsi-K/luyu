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

/// 阿游：一个会三语提示的本地导游搭档。
///
/// 这里画的是一个可复用的角色形象，不依赖图片资源；同一形象也出现在
/// 点开后的伴学卡里，让「桌宠」与「陪练」看起来是同一个伙伴。
class AyouMascot extends StatelessWidget {
  const AyouMascot({super.key, this.size = 58});

  final double size;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AyouPainter(
          background: p.primarySoft,
          hat: p.accent,
          band: p.clay,
          face: p.isDark ? p.surfaceRaised : p.surface,
          vest: p.primary,
          ink: p.ink,
          smile: p.clay,
          rim: p.line,
        ),
      ),
    );
  }
}

class _AyouPainter extends CustomPainter {
  const _AyouPainter({
    required this.background,
    required this.hat,
    required this.band,
    required this.face,
    required this.vest,
    required this.ink,
    required this.smile,
    required this.rim,
  });

  final Color background;
  final Color hat;
  final Color band;
  final Color face;
  final Color vest;
  final Color ink;
  final Color smile;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset c = Offset(w / 2, h / 2);
    final double r = math.min(w, h) / 2;

    canvas.drawCircle(c, r, Paint()..color = background);
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r - 1)));

    // 绿松石色小马甲与暖砂草帽：像一位在码头等你的本地导游。
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 1.01), width: w * 0.84, height: h * 0.42),
      Paint()..color = vest,
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.86),
      w * 0.035,
      Paint()..color = face,
    );

    // 脸
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.575),
          width: w * 0.49,
          height: h * 0.49),
      Paint()..color = face,
    );

    // 草帽帽檐与帽冠
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.365),
          width: w * 0.82,
          height: h * 0.15),
      Paint()..color = hat,
    );
    final RRect crown = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.25), width: w * 0.44, height: h * 0.27),
      Radius.circular(w * 0.11),
    );
    canvas.drawRRect(crown, Paint()..color = hat);
    canvas.save();
    canvas.clipRRect(crown);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.2, h * 0.335, w * 0.6, h * 0.05),
      Paint()..color = band,
    );
    canvas.restore();

    // 眼睛、笑与一点腮红
    final Paint eye = Paint()..color = ink;
    canvas.drawCircle(Offset(w * 0.418, h * 0.59), w * 0.026, eye);
    canvas.drawCircle(Offset(w * 0.582, h * 0.59), w * 0.026, eye);
    final Paint blush = Paint()..color = fade(smile, 0.28);
    canvas.drawCircle(Offset(w * 0.352, h * 0.645), w * 0.035, blush);
    canvas.drawCircle(Offset(w * 0.648, h * 0.645), w * 0.035, blush);
    final Path mouth = Path()
      ..moveTo(w * 0.44, h * 0.665)
      ..quadraticBezierTo(w * 0.5, h * 0.722, w * 0.56, h * 0.665);
    canvas.drawPath(
      mouth,
      Paint()
        ..color = smile
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.4, w * 0.026)
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
    canvas.drawCircle(
      c,
      r - 0.7,
      Paint()
        ..color = fade(rim, 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _AyouPainter old) =>
      old.background != background ||
      old.hat != hat ||
      old.band != band ||
      old.face != face ||
      old.vest != vest ||
      old.ink != ink ||
      old.smile != smile ||
      old.rim != rim;
}

/// 挂在页面最上层的浮层：把 [AyouDock] 放进任意带约束的 Stack 顶层。
///
/// 默认停在左下角；可拖动，松手吸附到最近的左右边缘。位置只保留在当前
/// 页面会话，不写业务数据。伴学内容完全来自传进来的 [hint]，不在此处
/// 伪造学习进度。
class AyouDockLayer extends StatefulWidget {
  const AyouDockLayer({super.key, required this.hint});

  final L10nText hint;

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
            topLimit, constraints.maxHeight - _dockHeight - AppSpace.x2l);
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
