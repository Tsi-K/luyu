import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/placeholders.dart';
import 'handover_copy.dart';
import 'shift_models.dart';

/// 三档切换：A0 / A1 / A2。用一句话说清这一档要做什么，而不是只丢字母。
class ShiftLevelPicker extends StatelessWidget {
  const ShiftLevelPicker({
    super.key,
    required this.level,
    required this.onChanged,
    this.compact = false,
  });

  final ShiftLevel level;
  final ValueChanged<ShiftLevel> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final ShiftLevel item in ShiftLevel.values)
              AppChoiceChip(
                key: ValueKey<String>('shift.level.${item.code}'),
                label: '${item.cefrCode} · ${shiftLevelMood(context, item)}',
                selected: item == level,
                onTap: () => onChanged(item),
              ),
          ],
        ),
        if (!compact) ...<Widget>[
          const SizedBox(height: AppSpace.sm),
          Text(
            shiftLevelPromise(context, level),
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.55,
            ),
          ),
        ],
      ],
    );
  }
}

/// 票根上的齿孔线：一条虚线 + 两端的半圆缺口。
class HandoverPerforation extends StatelessWidget {
  const HandoverPerforation({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox(
      height: 20,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _DashPainter(color: color ?? p.line),
            ),
          ),
          Positioned(
            left: -34,
            child: _Notch(color: p.canvas),
          ),
          Positioned(
            right: -34,
            child: _Notch(color: p.canvas),
          ),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: context.palette.line, width: 1),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    const double dash = 5;
    const double gap = 5;
    final double y = size.height / 2;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dash, size.width), y),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 对话气泡。客人靠左（纸白 + 描边），学习者靠右（品牌色）。
class ShiftBubble extends StatelessWidget {
  const ShiftBubble({
    super.key,
    required this.fromGuest,
    required this.text,
    required this.guestName,
  });

  final bool fromGuest;
  final String text;
  final String guestName;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (fromGuest) {
      final String initial =
          guestName.isEmpty ? '客' : guestName.substring(0, 1);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AvatarMark(initials: initial, size: 36, toneIndex: 1),
          const SizedBox(width: AppSpace.md),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 6),
                  child: Text(
                    '${handoverText(context, '客人', 'Guest')} · $guestName',
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.lg,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border.all(color: p.line, width: AppStroke.hair),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(5),
                      topRight: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                    ),
                  ),
                  child: Text(
                    text,
                    style: context.tt.bodyLarge?.copyWith(
                      color: p.ink,
                      height: 1.6,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 48),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        const SizedBox(width: 48),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(right: 2, bottom: 6),
                child: Text(
                  handoverText(context, '你 · 当班的人', 'You · on shift'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.lg,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: p.primary,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(5),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                ),
                child: Text(
                  text,
                  style: context.tt.bodyLarge?.copyWith(
                    color: p.onPrimary,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: p.primarySoft,
            shape: BoxShape.circle,
            border: Border.all(color: fade(p.primary, 0.25)),
          ),
          child: Icon(
            Icons.badge_outlined,
            size: 18,
            color: p.isDark ? p.primary : p.primaryPressed,
          ),
        ),
      ],
    );
  }
}

/// 教练反馈：只用品牌浅底 + 赤陶边线，像值班长在旁边低声提醒。
class ShiftCoachNote extends StatelessWidget {
  const ShiftCoachNote({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      key: const ValueKey<String>('shift.coach'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: fade(p.clay, 0.35),
          width: AppStroke.hair,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.tips_and_updates_outlined, size: 18, color: p.clay),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  handoverText(context, '值班长提醒', 'Shift-lead note'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.clay,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: context.tt.bodySmall?.copyWith(
                    color: p.ink,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 完成页的圆形「交班」章。旋转一点，像真的盖在本子上。
class ShiftSeal extends StatelessWidget {
  const ShiftSeal({super.key, this.size = 84});

  final double size;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color ink = p.accent;
    return Transform.rotate(
      angle: -0.16,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter:
              _SealPainter(ink: ink, fill: p.isDark ? p.surface : p.surface),
          child: Center(
            child: Text(
              handoverText(context, '交\n班', 'DONE'),
              textAlign: TextAlign.center,
              style: context.tt.titleMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w700,
                height:
                    handoverText(context, '1.15', '1.0') == '1.15' ? 1.15 : 1.0,
                letterSpacing: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  const _SealPainter({required this.ink, required this.fill});

  final Color ink;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double r = size.shortestSide / 2 - 3;
    canvas.drawCircle(c, r, Paint()..color = fade(fill, 0.55));
    final Paint stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawCircle(c, r, stroke);
    canvas.drawCircle(
      c,
      r - 5,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _SealPainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.fill != fill;
}

/// 完成页里的小标签行，供交班章下展示「今晚做过的动作」。
class ShiftTagWrap extends StatelessWidget {
  const ShiftTagWrap({super.key, required this.tags, this.dense = true});

  final Iterable<String> tags;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final List<String> list = tags.toList(growable: false);
    if (list.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final String tag in list)
          AppTag(
            label: handoverTagLabel(context, tag),
            tone: tag == 'handoff'
                ? AppTagTone.clay
                : tag == 'confirm' || tag == 'swap' || tag == 'comp'
                    ? AppTagTone.primary
                    : AppTagTone.sand,
            dense: dense,
          ),
      ],
    );
  }
}

/// 没有内容时的便笺占位（右侧栏）。
class ShiftBlankNote extends StatelessWidget {
  const ShiftBlankNote({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      tone: AppCardTone.muted,
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.sticky_note_2_outlined, size: 20, color: p.inkMuted),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              handoverText(
                context,
                '说出去的每句话，都会在这里留下痕迹。',
                'Everything you say leaves a trace here.',
              ),
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
