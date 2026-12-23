import 'package:flutter/material.dart';

import '../app_density.dart';
import '../tokens.dart';

/// 按钮层级：一个界面里同一屏最多出现一个 [primary]。
enum AppButtonVariant {
  /// 主行动（实心绿松石）
  primary,

  /// 次行动（浅色底）
  tonal,

  /// 描边
  outline,

  /// 文字按钮
  ghost,

  /// 破坏性操作
  danger,
}

enum AppButtonSize { sm, md }

/// 基础按钮。自绘而不用 FilledButton/OutlinedButton，
/// 是为了让圆角、高度、字号、按下态在所有平台完全一致。
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.expand = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool expand;
  final bool loading;

  bool get _enabled => onPressed != null && !loading;

  double get _radius => size == AppButtonSize.md ? AppRadius.md : AppRadius.sm;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool on = _enabled;
    final AppDensity density = AppDensity.of(context);
    // 手机端紧凑密度：主按钮 52→46、次级 40→44，仍保证 ≥44px 可点热区；
    // 左右内边距 24→18 / 16→14，短按钮不再「大框小字」。桌面保持原样。
    final double height = size == AppButtonSize.md
        ? density.buttonHeight
        : density.smallButtonHeight;
    final double horizontalPadding = size == AppButtonSize.md
        ? density.buttonPadding
        : density.smallButtonPadding;

    Color bg;
    Color fg;
    Color? border;

    switch (variant) {
      case AppButtonVariant.primary:
        bg = on ? p.primary : fade(p.primary, 0.32);
        fg = p.onPrimary;
        border = null;
        break;
      case AppButtonVariant.tonal:
        bg = on ? p.primarySoft : fade(p.primarySoft, 0.5);
        fg = on ? p.primary : p.inkMuted;
        border = null;
        break;
      case AppButtonVariant.outline:
        bg = Colors.transparent;
        fg = on ? p.ink : p.inkMuted;
        border = on ? p.line : p.lineSoft;
        break;
      case AppButtonVariant.ghost:
        bg = Colors.transparent;
        fg = on ? p.inkSecondary : p.inkMuted;
        border = null;
        break;
      case AppButtonVariant.danger:
        bg = on ? fade(p.danger, 0.10) : Colors.transparent;
        fg = on ? p.danger : p.inkMuted;
        border = null;
        break;
    }

    final double fontSize = size == AppButtonSize.md
        ? density.buttonFontSize
        : (density.compact ? 13.5 : 14);
    final double iconSize = size == AppButtonSize.md
        ? (density.compact ? 18 : 19)
        : (density.compact ? 16 : 17);
    final double iconGap = density.compact ? 6 : AppSpace.sm;
    final Widget content = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: _Spinner(color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: iconSize, color: fg),
                SizedBox(width: iconGap),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: fg,
                    height: 1.2,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              if (trailingIcon != null) ...<Widget>[
                SizedBox(width: iconGap),
                Icon(
                  trailingIcon,
                  size: iconSize,
                  color: fg,
                ),
              ],
            ],
          );

    return Semantics(
      button: true,
      enabled: on,
      label: label,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.enter,
        height: height,
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(_radius),
          border: border == null
              ? null
              : Border.all(color: border, width: AppStroke.hair),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: on ? onPressed : null,
            borderRadius: BorderRadius.circular(_radius),
            splashColor: fade(fg, 0.08),
            highlightColor: fade(fg, 0.04),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
              ),
              child: Center(widthFactor: 1, child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// 圆形图标按钮（顶栏用）。
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.filled = false,
    this.size = 40,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Widget button = SizedBox(
      width: size,
      height: size,
      child: Material(
        color: filled ? p.surfaceMuted : Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Icon(
            icon,
            size: size * 0.5,
            color: onPressed == null ? p.inkMuted : p.inkSecondary,
          ),
        ),
      ),
    );
    if (tooltip == null) {
      return button;
    }
    return Tooltip(message: tooltip!, child: button);
  }
}

/// 按钮内嵌的极简旋转指示器（避免 CircularProgressIndicator 的默认配色）。
class _Spinner extends StatefulWidget {
  const _Spinner({required this.color});

  final Color color;

  @override
  State<_Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<_Spinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: CustomPaint(painter: _SpinnerPainter(color: widget.color)),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  _SpinnerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = fade(color, 0.25);
    final Rect rect = Offset.zero & size;
    canvas.drawArc(rect.deflate(1), 0, 6.2831, false, track);

    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect.deflate(1), -1.57, 1.6, false, arc);
  }

  @override
  bool shouldRepaint(_SpinnerPainter oldDelegate) => oldDelegate.color != color;
}
