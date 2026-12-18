import 'package:flutter/widgets.dart';

import 'ayou_assistant_controller.dart';

/// 把全局阿游助手控制器注入整棵树（必须包在 MaterialApp 之外，
/// 这样 Navigator 里的每条 push 路由都能上报题目事件）。
class AyouAssistantScope extends InheritedNotifier<AyouAssistantController> {
  const AyouAssistantScope({
    super.key,
    required AyouAssistantController controller,
    required super.child,
  }) : super(notifier: controller);

  /// 注册依赖（控制器 notify 时调用方会重建）。
  static AyouAssistantController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AyouAssistantScope>()
      ?.notifier;

  /// 只读取当前控制器，不建立重建依赖（用于 build 之外上报事件）。
  static AyouAssistantController? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AyouAssistantScope>()?.notifier;
}

extension AyouAssistantContext on BuildContext {
  AyouAssistantController? get ayouAssistant =>
      AyouAssistantScope.maybeOf(this);

  AyouAssistantController? get ayouAssistantRead =>
      AyouAssistantScope.read(this);
}
