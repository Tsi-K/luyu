import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens.dart';

/// 统一设置下拉菜单中的一个选项。
///
/// - [label] 是收起时字段里显示的当前值，也是菜单里的主文案；
/// - [caption] 只在展开的菜单里作为辅助说明，避免窄屏字段被挤成两三行；
/// - [leading] 可放色点、图标等视觉标识；
/// - [optionKey] 挂在菜单项上（收起时不在树里），供测试与自动化定位。
@immutable
class AppSelectOption<T> {
  const AppSelectOption({
    required this.value,
    required this.label,
    this.caption,
    this.leading,
    this.labelStyle,
    this.optionKey,
  });

  final T value;
  final String label;
  final String? caption;
  final Widget? leading;
  final TextStyle? labelStyle;
  final Key? optionKey;
}

/// 设置页与「我的」面板共用的下拉选择控件。
///
/// 以 Material [DropdownButton] 为底座，保留原生的 Tab 聚焦、回车/空格展开、
/// 上下方向键移动、Esc 收起、读屏的按钮/展开语义；外观上统一成 48px 高的
/// 圆角输入框：左侧可选图标/色点、中间当前值、右侧展开箭头。
///
/// 所有选项只存在于展开的浮层菜单里，绝不再把整组选项铺在页面上；选中即
/// 通过 [onChanged] 写入设置，字段立即回显新值。收起时只渲染当前值。
class AppSelect<T> extends StatefulWidget {
  const AppSelect({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.fieldKey,
    this.semanticLabel,
    this.leading,
    this.enabled = true,
    this.maxWidth = 460,
    this.menuMaxHeightFactor = 0.56,
  });

  /// 当前值；必须与 [options] 中某一项的 `value` 相等。
  final T value;
  final List<AppSelectOption<T>> options;
  final ValueChanged<T> onChanged;

  /// 挂在真正可点击的 [DropdownButton] 上，测试用 `find.byKey` 直接点开。
  final Key? fieldKey;

  /// 读屏用字段名称（例如「明暗模式」「配色主题」）；为 null 时只读当前值。
  final String? semanticLabel;

  /// 选项没有自带图标时显示在字段左侧的固定图标。
  final Widget? leading;
  final bool enabled;

  /// 宽屏上不让下拉框拉满整张卡片；窄屏自动收缩到可用宽度。
  final double maxWidth;

  /// 菜单最大高度占视口高度的比例，超出时在浮层内部滚动。
  final double menuMaxHeightFactor;

  @override
  State<AppSelect<T>> createState() => _AppSelectState<T>();
}

class _AppSelectState<T> extends State<AppSelect<T>> {
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(debugLabel: 'AppSelect');
    _focusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (_focused != _focusNode.hasPrimaryFocus) {
      setState(() => _focused = _focusNode.hasPrimaryFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  AppSelectOption<T> get _selected {
    for (final AppSelectOption<T> option in widget.options) {
      if (option.value == widget.value) {
        return option;
      }
    }
    return widget.options.first;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppSelectOption<T> selected = _selected;
    final bool enabled = widget.enabled;
    final Duration motion = AppMotion.resolve(context, AppMotion.fast);
    final double menuMaxHeight = math.max(
      160.0,
      MediaQuery.sizeOf(context).height * widget.menuMaxHeightFactor,
    );
    final Color borderColor =
        _focused ? p.primary : (p.isDark ? fade(p.ink, 0.20) : p.line);
    final Widget field = AnimatedContainer(
      duration: motion,
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: enabled ? p.surfaceMuted : fade(p.surfaceMuted, 0.55),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: borderColor,
          width: _focused ? 1.8 : AppStroke.hair,
        ),
        boxShadow: _focused
            ? <BoxShadow>[
                BoxShadow(
                  color: fade(p.primary, p.isDark ? 0.30 : 0.16),
                  blurRadius: 0,
                  spreadRadius: 3,
                ),
              ]
            : const <BoxShadow>[],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          key: widget.fieldKey,
          focusNode: _focusNode,
          value: selected.value,
          isExpanded: true,
          itemHeight: null,
          padding: const EdgeInsetsDirectional.only(
            start: AppSpace.md,
            end: AppSpace.sm,
            top: AppSpace.md - 1,
            bottom: AppSpace.md - 1,
          ),
          borderRadius: BorderRadius.circular(AppRadius.md),
          dropdownColor: p.surfaceRaised,
          menuMaxHeight: menuMaxHeight,
          icon: Icon(
            Icons.expand_more_rounded,
            size: 21,
            color: enabled ? p.inkSecondary : p.inkMuted,
          ),
          iconSize: 21,
          iconEnabledColor: p.inkSecondary,
          iconDisabledColor: p.inkMuted,
          focusColor: Colors.transparent,
          onChanged: enabled
              ? (T? value) {
                  if (value != null) {
                    widget.onChanged(value);
                  }
                }
              : null,
          // IndexedStack 只展示当前项：其余位置留空，避免把未选中的名称、
          // 图标和读屏文案藏进收起状态的无障碍/查找树里。
          selectedItemBuilder: (BuildContext context) => <Widget>[
            for (final AppSelectOption<T> option in widget.options)
              if (option.value == selected.value)
                _SelectFieldContent(
                  option: option,
                  fallbackLeading: widget.leading,
                  enabled: enabled,
                  semanticLabel: widget.semanticLabel,
                )
              else
                const SizedBox.shrink(),
          ],
          items: <DropdownMenuItem<T>>[
            for (final AppSelectOption<T> option in widget.options)
              DropdownMenuItem<T>(
                value: option.value,
                child: KeyedSubtree(
                  key: option.optionKey,
                  child: _SelectMenuContent(
                    option: option,
                    selected: option.value == selected.value,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: SizedBox(width: double.infinity, child: field),
      ),
    );
  }
}

/// 收起状态字段里的一行：色点/图标 + 当前值。
class _SelectFieldContent extends StatelessWidget {
  const _SelectFieldContent({
    required this.option,
    required this.enabled,
    required this.fallbackLeading,
    required this.semanticLabel,
  });

  final AppSelectOption<Object?> option;
  final bool enabled;
  final Widget? fallbackLeading;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Widget? leading = option.leading ?? fallbackLeading;
    final TextStyle base = context.tt.bodyMedium?.copyWith(
          color: enabled ? p.ink : p.inkMuted,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ) ??
        TextStyle(
          color: enabled ? p.ink : p.inkMuted,
          fontWeight: FontWeight.w600,
          height: 1.45,
        );
    final TextStyle labelStyle = base.merge(option.labelStyle);
    final Widget label = Text(
      option.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: labelStyle,
    );
    return Row(
      children: <Widget>[
        if (leading != null) ...<Widget>[
          // 色点等高、不随字号变形的标识统一放在 24×24 的盒子里。
          SizedBox(
            width: 24,
            height: 24,
            child: Center(child: leading),
          ),
          const SizedBox(width: AppSpace.sm),
        ],
        Expanded(
          child: Semantics(
            label: semanticLabel,
            child: label,
          ),
        ),
      ],
    );
  }
}

/// 展开菜单里的一行：色点/图标 + 名称（+ 说明）+ 当前选中勾。
class _SelectMenuContent extends StatelessWidget {
  const _SelectMenuContent({
    required this.option,
    required this.selected,
  });

  final AppSelectOption<Object?> option;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final TextStyle base = context.tt.bodyMedium?.copyWith(
          color: selected ? p.primary : p.ink,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          height: 1.4,
        ) ??
        TextStyle(
          color: selected ? p.primary : p.ink,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          height: 1.4,
        );
    final TextStyle labelStyle = base.merge(option.labelStyle);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
        children: <Widget>[
          if (option.leading != null) ...<Widget>[
            SizedBox(
              width: 26,
              height: 26,
              child: Center(child: option.leading),
            ),
            const SizedBox(width: AppSpace.md),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  option.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: labelStyle,
                ),
                if (option.caption != null &&
                    option.caption!.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    option.caption!,
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.4,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (selected) ...<Widget>[
            const SizedBox(width: AppSpace.sm),
            Icon(Icons.check_rounded, size: 20, color: p.primary),
          ],
        ],
      ),
    );
  }
}
