import 'package:flutter/widgets.dart';

import 'background_update_manager.dart';

/// 把应用级后台更新管理器注入整棵页面树（包括所有 Navigator 路由）。
class UpdateScope extends InheritedNotifier<BackgroundUpdateManager> {
  const UpdateScope({
    super.key,
    required BackgroundUpdateManager manager,
    required super.child,
  }) : super(notifier: manager);

  static BackgroundUpdateManager? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<UpdateScope>()?.notifier;
  }

  static BackgroundUpdateManager of(BuildContext context) {
    final BackgroundUpdateManager? manager = maybeOf(context);
    assert(manager != null, 'UpdateScope 未找到：请确认 LvyuApp 包住了页面树。');
    return manager!;
  }
}
