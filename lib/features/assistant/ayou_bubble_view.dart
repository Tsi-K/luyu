import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import 'ayou_assistant_models.dart';

/// 气泡尾巴的朝向。
///
/// 默认 [down] 表示气泡在阿游上方、尾巴向下指着角色；把气泡放到角色下方时
/// 传 [up]。宿主只需把气泡摆到角色旁边并把 [AyouBubbleView.tailAlignment]
/// 对准角色中心即可。
enum AyouBubbleTail { down, up }

String _bubbleText(BuildContext context, String zh, String en, String ms) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 阿游的随行小气泡：纯展示，不自己计时、不读控制器。
///
/// 外形是一张带小尾巴的暖纸便笺：尾巴与圆角卡片共用一条连续描边，
/// 因此指向明确且不会在深色主题下出现拼接缝。关闭、静默、主行动与
/// 「问阿游」都只上报回调，自动消失、冷却与静默持久化由宿主控制器负责。
class AyouBubbleView extends StatelessWidget {
  const AyouBubbleView({
    super.key,
    required this.bubble,
    required this.onDismiss,
    required this.onAction,
    required this.onOpenChat,
    required this.onMute,
    this.compact = false,
    this.tail = AyouBubbleTail.down,
    this.tailAlignment = 0.5,
    this.maxWidth = 320,
    this.accentColor,
    this.highlight = false,
  });

  final AyouBubbleData bubble;
  final VoidCallback onDismiss;
  final VoidCallback onAction;
  final VoidCallback onOpenChat;
  final VoidCallback onMute;

  /// 紧凑排版：缩小内边距，适合窄屏或角色贴近屏幕角落时。
  final bool compact;
  final AyouBubbleTail tail;

  /// 尾巴在气泡水平方向上的落点，0 靠左、1 靠右，默认居中。
  final double tailAlignment;
  final double maxWidth;

  /// 设置里的阿游浮窗强调色；为空时保持原始主题配色。
  final Color? accentColor;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = accentColor ?? p.clay;
    final bool tailUp = tail == AyouBubbleTail.up;
    const double tailHeight = 10;
    final double horizontal = compact ? AppSpace.lg : AppSpace.xl;
    final double vertical = compact ? AppSpace.sm : AppSpace.md;
    final String chatLabel =
        _bubbleText(context, '问阿游', 'Ask Ayou', 'Tanya Ayou');
    final bool hasAction = bubble.hasAction;

    final Widget content = Padding(
      padding: EdgeInsets.fromLTRB(
        horizontal,
        (tailUp ? tailHeight : 0) + vertical,
        horizontal,
        (tailUp ? 0 : tailHeight) + vertical,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(left: AppSpace.xs),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: accent,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  bubble.title,
                  key: const ValueKey<String>('ayou.bubble.title'),
                  style: context.tt.titleSmall?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
              if (bubble.showMute)
                _AyouBubbleIconButton(
                  key: const ValueKey<String>('ayou.bubble.mute'),
                  icon: bubble.muted
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  tooltip: _bubbleText(
                    context,
                    bubble.muted ? '恢复气泡提醒' : '先不提醒',
                    bubble.muted ? 'Turn bubble reminders back on' : 'Mute reminders',
                    bubble.muted ? 'Hidupkan semula peringatan' : 'Senyapkan peringatan',
                  ),
                  onTap: onMute,
                ),
              _AyouBubbleIconButton(
                key: const ValueKey<String>('ayou.bubble.close'),
                icon: Icons.close_rounded,
                tooltip: _bubbleText(
                  context,
                  '关闭提醒',
                  'Dismiss reminder',
                  'Tutup peringatan',
                ),
                onTap: onDismiss,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            bubble.message,
            key: const ValueKey<String>('ayou.bubble.message'),
            style: context.tt.bodyMedium?.copyWith(
              color: p.ink,
              height: 1.58,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (hasAction)
                _AyouPillButton(
                  key: const ValueKey<String>('ayou.bubble.action'),
                  icon: _actionIcon(bubble.action),
                  label: bubble.actionLabel!,
                  filled: true,
                  onTap: onAction,
                ),
              _AyouPillButton(
                key: const ValueKey<String>('ayou.bubble.chat'),
                icon: Icons.chat_bubble_outline_rounded,
                label: chatLabel,
                filled: !hasAction,
                onTap: onOpenChat,
              ),
            ],
          ),
        ],
      ),
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: compact ? 224 : 248,
        maxWidth: maxWidth,
      ),
      child: IntrinsicWidth(
        child: CustomPaint(
          painter: _AyouBubblePainter(
            fill: p.surfaceRaised,
            stroke: accentColor == null ? p.line : fade(accent, 0.58),
            shadows: <BoxShadow>[
              if (accentColor != null && highlight)
                BoxShadow(
                  color: fade(accent, 0.36),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ...AppShadow.of(context, level: 2),
            ],
            tailUp: tailUp,
            tailAlignment: tailAlignment,
          ),
          child: content,
        ),
      ),
    );
  }

  IconData _actionIcon(AyouAssistantBubbleAction action) {
    switch (action) {
      case AyouAssistantBubbleAction.nextStage:
        return Icons.play_arrow_rounded;
      case AyouAssistantBubbleAction.review:
        return Icons.replay_rounded;
      case AyouAssistantBubbleAction.academy:
        return Icons.explore_outlined;
      case AyouAssistantBubbleAction.chat:
        return Icons.arrow_forward_rounded;
      case AyouAssistantBubbleAction.none:
        return Icons.arrow_forward_rounded;
    }
  }
}

class _AyouBubbleIconButton extends StatelessWidget {
  const _AyouBubbleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      iconSize: 19,
      color: p.inkSecondary,
      icon: Icon(icon, color: p.inkSecondary),
    );
  }
}

class _AyouPillButton extends StatelessWidget {
  const _AyouPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color bg = filled ? p.primary : p.primarySoft;
    final Color fg = filled ? p.onPrimary : p.primary;
    final BorderRadius radius = BorderRadius.circular(AppRadius.pill);
    return Material(
      color: bg,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: fade(fg, 0.10),
        highlightColor: fade(fg, 0.06),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: 17, color: fg),
                const SizedBox(width: AppSpace.sm),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: context.tt.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 把圆角便笺与指向角色的尾巴画成同一条闭合路径。
class _AyouBubblePainter extends CustomPainter {
  const _AyouBubblePainter({
    required this.fill,
    required this.stroke,
    required this.shadows,
    required this.tailUp,
    required this.tailAlignment,
  });

  final Color fill;
  final Color stroke;
  final List<BoxShadow> shadows;
  final bool tailUp;
  final double tailAlignment;

  static const double _tailHeight = 10;
  static const double _tailHalfBase = 9;
  static const double _strokeWidth = AppStroke.hair;
  static const double _inset = _strokeWidth / 2 + 0.5;

  Path _shape(Size size) {
    final double left = _inset;
    final double right = size.width - _inset;
    final double top = tailUp ? _inset + _tailHeight : _inset;
    final double bottom =
        tailUp ? size.height - _inset : size.height - _inset - _tailHeight;
    final double r = math.min(
      AppRadius.lg,
      math.max(0, (bottom - top) / 2),
    );
    // 尾巴的根部要落在圆角之间的直边上，避免从弧线里“劈”出来。
    final double minX = left + r + _tailHalfBase;
    final double maxX = right - r - _tailHalfBase;
    final double t = tailAlignment.clamp(0.0, 1.0).toDouble();
    final double tailX =
        maxX >= minX ? minX + (maxX - minX) * t : (left + right) / 2;
    final double half = maxX >= minX
        ? _tailHalfBase
        : math.min(_tailHalfBase, math.max(0, (right - left) / 2 - r));
    final Radius corner = Radius.circular(r);
    final Path path = Path()..moveTo(left + r, top);
    if (tailUp) {
      path
        ..lineTo(tailX - half, top)
        ..quadraticBezierTo(
          tailX - half * 0.35,
          top - _tailHeight * 0.45,
          tailX,
          top - _tailHeight,
        )
        ..quadraticBezierTo(
          tailX + half * 0.35,
          top - _tailHeight * 0.45,
          tailX + half,
          top,
        )
        ..lineTo(right - r, top);
    } else {
      path.lineTo(right - r, top);
    }
    path
      ..arcToPoint(Offset(right, top + r), radius: corner)
      ..lineTo(right, bottom - r)
      ..arcToPoint(Offset(right - r, bottom), radius: corner);
    if (!tailUp) {
      path
        ..lineTo(tailX + half, bottom)
        ..quadraticBezierTo(
          tailX + half * 0.35,
          bottom + _tailHeight * 0.45,
          tailX,
          bottom + _tailHeight,
        )
        ..quadraticBezierTo(
          tailX - half * 0.35,
          bottom + _tailHeight * 0.45,
          tailX - half,
          bottom,
        )
        ..lineTo(left + r, bottom);
    } else {
      path.lineTo(left + r, bottom);
    }
    path
      ..arcToPoint(Offset(left, bottom - r), radius: corner)
      ..lineTo(left, top + r)
      ..arcToPoint(Offset(left + r, top), radius: corner)
      ..close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) {
      return;
    }
    final Path shape = _shape(size);
    for (final BoxShadow shadow in shadows) {
      canvas.drawPath(
        shape.shift(shadow.offset),
        Paint()
          ..color = shadow.color
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            math.max(0.1, shadow.blurRadius * 0.5),
          ),
      );
    }
    canvas.drawPath(shape, Paint()..color = fill);
    canvas.drawPath(
      shape,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _AyouBubblePainter old) =>
      old.fill != fill ||
      old.stroke != stroke ||
      old.shadows != shadows ||
      old.tailUp != tailUp ||
      old.tailAlignment != tailAlignment;
}
