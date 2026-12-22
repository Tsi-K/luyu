import 'dart:async';

import 'package:flutter/widgets.dart';

/// 把导览遮罩挂到最外层 Overlay（阿游浮层所在的全屏层）。
///
/// 桌面侧栏在 Navigator 之外；如果只用 Navigator 的页面路由，遮罩只能盖住
/// 正文、盖不到侧栏也圈不到左下角阿游。这里由全局阿游层在最外层注册自己的
/// Overlay；导览 Entry 插在它上面，覆盖整屏并在结束后精确移除。
abstract final class GuidedTourOverlayHost {
  static OverlayState? _overlay;

  static bool get available => _overlay != null && _overlay!.mounted;

  static void attach(OverlayState overlay) {
    _overlay = overlay;
  }

  static void detach(OverlayState overlay) {
    if (identical(_overlay, overlay)) {
      _overlay = null;
    }
  }

  /// 插入一个全屏 OverlayEntry，等待导览通过 [close] 主动移除。
  ///
  /// [builder] 获得展示上下文与关闭回调；只允许关闭一次。没有宿主时抛
  /// [StateError]，由调用方决定回退方式（单元测试可单独 pump 组件）。
  static Future<void> present({
    required Widget Function(BuildContext context, VoidCallback close) builder,
  }) {
    final OverlayState? overlay = _overlay;
    if (overlay == null || !overlay.mounted) {
      throw StateError('GuidedTourOverlayHost is not attached');
    }
    final Completer<void> done = Completer<void>();
    late final OverlayEntry entry;
    bool closed = false;
    void close() {
      if (closed) {
        return;
      }
      closed = true;
      entry.remove();
      entry.dispose();
      if (!done.isCompleted) {
        done.complete();
      }
    }

    entry = OverlayEntry(
      builder: (BuildContext context) => builder(context, close),
    );
    overlay.insert(entry);
    return done.future;
  }
}
