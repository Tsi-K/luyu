import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens.dart';

/// 纯键盘无障碍焦点框的开关与绘制层。
///
/// - 普通键鼠模式下完全不绘制任何焦点框（按 Ctrl / Alt 也不会）；
/// - 只有按下 Tab 才进入纯键盘模式，跟随系统焦点遍历；
/// - 焦点框只包住当前主焦点控件，采用品牌主色的圆角描边 + 柔和外发光；
/// - 鼠标移动、滚轮或任何指针按下都会立刻退出并移除焦点框；
/// - 焦点变化、页面滚动与窗口尺寸变化时同步重绘。
class AppKeyboardFocusRegion extends StatefulWidget {
  const AppKeyboardFocusRegion({super.key, required this.child});

  final Widget child;

  @override
  State<AppKeyboardFocusRegion> createState() => _AppKeyboardFocusRegionState();
}

class _AppKeyboardFocusRegionState extends State<AppKeyboardFocusRegion> {
  final GlobalKey _stackKey = GlobalKey();
  final ValueNotifier<int> _repaint = ValueNotifier<int>(0);
  bool _keyboardMode = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
    FocusManager.instance.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    FocusManager.instance.removeListener(_onFocusChanged);
    _repaint.dispose();
    super.dispose();
  }

  bool _onKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.tab &&
        !_keyboardMode &&
        mounted) {
      setState(() => _keyboardMode = true);
    }
    // 返回 false：Tab / Shift+Tab 仍交给 Flutter 默认焦点遍历处理。
    return false;
  }

  void _onFocusChanged() {
    if (!_keyboardMode || !mounted) {
      return;
    }
    // primaryFocus 变化会重建 painter；同一焦点内位置变化由滚动通知刷新。
    _repaint.value++;
    setState(() {});
  }

  void _leaveKeyboardMode() {
    if (_keyboardMode && mounted) {
      setState(() => _keyboardMode = false);
    }
  }

  /// 焦点框随滚动容器移动时重绘（Tab 后滚动长页面仍能跟着焦点控件）。
  void _repaintOnScroll() {
    if (_keyboardMode) {
      _repaint.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Widget content = NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        _repaintOnScroll();
        return false;
      },
      child: Stack(
        key: _stackKey,
        fit: StackFit.expand,
        children: <Widget>[
          widget.child,
          if (_keyboardMode)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  key: const ValueKey<String>('app.keyboardFocusRing'),
                  painter: KeyboardFocusRingPainter(
                    rootKey: _stackKey,
                    focusNode: FocusManager.instance.primaryFocus,
                    color: p.primary,
                    glowColor: fade(p.primary, p.isDark ? 0.38 : 0.28),
                    repaint: _repaint,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _leaveKeyboardMode(),
      onPointerSignal: (_) => _leaveKeyboardMode(),
      child: MouseRegion(
        onHover: (_) => _leaveKeyboardMode(),
        child: content,
      ),
    );
  }
}

/// 绘制当前主焦点控件的圆角描边 + 柔和外晕。公开给 widget 测试读取矩形。
class KeyboardFocusRingPainter extends CustomPainter {
  KeyboardFocusRingPainter({
    required this.rootKey,
    required this.focusNode,
    required this.color,
    required this.glowColor,
    super.repaint,
  });

  final GlobalKey rootKey;
  final FocusNode? focusNode;
  final Color color;
  final Color glowColor;

  /// 焦点控件在根 Stack 坐标中的外扩矩形；无可用焦点时返回 null。
  Rect? focusRect() {
    final FocusNode? node = focusNode;
    if (node == null || node is FocusScopeNode || !node.hasPrimaryFocus) {
      return null;
    }
    final BuildContext? focusContext = node.context;
    final RenderObject? rootObject = rootKey.currentContext?.findRenderObject();
    final RenderObject? targetObject = focusContext?.findRenderObject();
    if (rootObject is! RenderBox ||
        targetObject is! RenderBox ||
        !rootObject.attached ||
        !targetObject.attached ||
        !rootObject.hasSize ||
        !targetObject.hasSize) {
      return null;
    }
    final Rect raw = targetObject.localToGlobal(
          Offset.zero,
          ancestor: rootObject,
        ) &
        targetObject.size;
    final Rect clipped = raw.intersect(Offset.zero & rootObject.size);
    if (clipped.width < 2 || clipped.height < 2) {
      return null;
    }
    return clipped.inflate(2.5);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Rect? rect = focusRect();
    if (rect == null) {
      return;
    }
    final Radius radius = Radius.circular(
      math.min(12.0, rect.shortestSide / 2),
    );
    final RRect shape = RRect.fromRectAndRadius(rect, radius);
    // 外发光 + 清晰描边：在浅色 / 深色与彩色卡片上都清楚可见。
    canvas.drawRRect(
      shape.inflate(2.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = glowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant KeyboardFocusRingPainter oldDelegate) {
    return oldDelegate.rootKey != rootKey ||
        oldDelegate.focusNode != focusNode ||
        oldDelegate.color != color ||
        oldDelegate.glowColor != glowColor;
  }
}
