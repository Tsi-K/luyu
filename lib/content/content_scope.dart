import 'package:flutter/widgets.dart';

import 'content_models.dart';
import 'content_repository.dart';

/// 把内容注入整棵树。页面只拿 [of]，不关心仓库怎么加载。
class ContentScope extends InheritedWidget {
  const ContentScope({
    super.key,
    required this.result,
    required super.child,
  });

  final ContentLoadResult result;

  ContentBundle get bundle => result.bundle;

  static ContentLoadResult of(BuildContext context) {
    final ContentScope? scope =
        context.dependOnInheritedWidgetOfExactType<ContentScope>();
    assert(scope != null, '组件树上层缺少 ContentScope');
    return scope!.result;
  }

  /// 允许在没有 Scope 的测试里取到 null，方便只测单个组件。
  static ContentLoadResult? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ContentScope>()?.result;
  }

  @override
  bool updateShouldNotify(ContentScope oldWidget) => result != oldWidget.result;
}
