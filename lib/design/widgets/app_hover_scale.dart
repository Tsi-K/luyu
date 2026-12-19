import 'package:flutter/material.dart';

import '../tokens.dart';

/// 给可点击的卡片 / 行一个统一、克制的鼠标反馈：悬停微微放大，按下再轻轻
/// 缩回，移开复原。只改变绘制变换，不改变布局尺寸，不引起列表跳动。
///
/// 父级本身也可点击时（例如卡片内没有嵌套点击区），只让最内层可点击项
/// 负责 [enabled]；不可点击的卡片传 `enabled: false` 保持完全静止。
class AppHoverScale extends StatefulWidget {
  const AppHoverScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.hoverScale = 1.012,
    this.pressedScale = 0.992,
  });

  final Widget child;
  final bool enabled;
  final double hoverScale;
  final double pressedScale;

  @override
  State<AppHoverScale> createState() => _AppHoverScaleState();
}

class _AppHoverScaleState extends State<AppHoverScale> {
  bool _hovered = false;
  bool _pressed = false;

  void _setHovered(bool value) {
    if (widget.enabled && _hovered != value) {
      setState(() => _hovered = value);
    }
  }

  void _setPressed(bool value) {
    if (widget.enabled && _pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  void didUpdateWidget(covariant AppHoverScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && (_hovered || _pressed)) {
      _hovered = false;
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.enabled;
    final double scale = !enabled
        ? 1.0
        : _pressed
            ? widget.pressedScale
            : _hovered
                ? widget.hoverScale
                : 1.0;
    return MouseRegion(
      onEnter: enabled ? (_) => _setHovered(true) : null,
      onExit: enabled ? (_) => _setHovered(false) : null,
      child: Listener(
        behavior: HitTestBehavior.deferToChild,
        onPointerDown: enabled ? (_) => _setPressed(true) : null,
        onPointerUp: enabled ? (_) => _setPressed(false) : null,
        onPointerCancel: enabled ? (_) => _setPressed(false) : null,
        child: AnimatedScale(
          scale: scale,
          duration: AppMotion.resolve(context, AppMotion.fast),
          curve: AppMotion.enter,
          child: widget.child,
        ),
      ),
    );
  }
}
