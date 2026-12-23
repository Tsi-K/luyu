import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens.dart';

/// 一个紧凑分段 / 平铺选项。
///
/// 与 `AppSelectOption` 不同，这里的选项**始终可见**（直接铺在页面上），
/// 适用于只有 2–4 个、一轮就能扫完的偏好；选项很多（5 个以上）或每项
/// 需要较长说明时才使用下拉 `AppSelect`。
@immutable
class AppSegmentedOption<T> {
  const AppSegmentedOption({
    required this.value,
    required this.label,
    this.subLabel,
    this.labelStyle,
    this.optionKey,
  });

  final T value;

  /// 主文案，同时作为读屏与宽度测量的依据。
  final String label;

  /// 可选的第二行短说明（例如语速的「慢速 / 标准 / 自然」）。
  final String? subLabel;

  /// 合并到主文案上的字体等样式（例如字体名称用各自字体渲染）。
  final TextStyle? labelStyle;

  /// 挂在可点按的选项上，供测试与自动化定位；选中与未选中时都在树里。
  final Key? optionKey;
}

/// 自适应分段选择控件（v0.9.15）。
///
/// 设计规则按设置性质区分：
/// - 只有 2–4 个选项、且一行放得下 → 融合式分段控件，选中项以主色浅底
///   与加粗描边高亮，全部选项一眼可见，一次点按即可切换；
/// - 窄屏、长英文 / 马来文或特大字号导致一行放不下 → 自动换成可换行的
///   胶囊平铺，不截断文字、不横向滚动，每一项仍有 ≥44px 的可点热区；
/// - 选项很多（例如 8 套主题、6 档每日目标）不属于这里，继续用下拉。
///
/// 宽度按当前真实字体、字号与系统 / 应用文字缩放用 [TextPainter] 实测，
/// 不依赖写死的语言或屏幕断点。键盘聚焦、回车 / 空格触发与读屏
/// （button + selected）由 [InkWell] 与 [Semantics] 提供。
class AppSegmentedSelect<T> extends StatelessWidget {
  const AppSegmentedSelect({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.semanticLabel,
    this.compact = false,
  });

  final T value;
  final List<AppSegmentedOption<T>> options;
  final ValueChanged<T> onChanged;

  /// 读屏用分组名称（例如「明暗模式」「界面语言」）。
  final String? semanticLabel;

  /// 是否使用紧凑密度（移动端为 true）；只影响内边距与字重观感，
  /// 不影响最小可点高度（44–48px）。
  final bool compact;

  AppSegmentedOption<T> get _selected {
    for (final AppSegmentedOption<T> option in options) {
      if (option.value == value) {
        return option;
      }
    }
    return options.first;
  }

  double _measure(
    BuildContext context,
    String text,
    TextStyle style,
  ) {
    if (text.isEmpty) {
      return 0;
    }
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  TextStyle _baseStyle(BuildContext context) {
    final TextStyle? base = context.tt.labelLarge;
    return (base ??
            const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))
        .copyWith(
      fontSize: compact ? 14 : 15,
      fontWeight: FontWeight.w600,
      height: 1.2,
      letterSpacing: 0.2,
    );
  }

  TextStyle _subStyle(BuildContext context) {
    return (context.tt.labelSmall ??
            const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500))
        .copyWith(
      fontSize: compact ? 10.5 : 11,
      height: 1.2,
      letterSpacing: 0.2,
      fontWeight: FontWeight.w500,
    );
  }

  double _minWidth(
    BuildContext context,
    AppSegmentedOption<T> option,
    TextStyle base,
    TextStyle sub,
  ) {
    final TextStyle labelStyle = base.merge(option.labelStyle);
    double textWidth = _measure(context, option.label, labelStyle);
    if (option.subLabel != null) {
      textWidth = math.max(textWidth, _measure(context, option.subLabel!, sub));
    }
    // 左右内边距 10×2，额外留 2px 防止字重 / 舍入误差造成省略。
    return textWidth.ceilToDouble() + 22;
  }

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) {
      return const SizedBox.shrink();
    }
    final AppPalette p = context.palette;
    final TextStyle base = _baseStyle(context);
    final TextStyle sub = _subStyle(context);
    final AppSegmentedOption<T> selected = _selected;
    final bool hasSubLabel =
        options.any((AppSegmentedOption<T> o) => o.subLabel != null);
    final double height = hasSubLabel ? 50 : (compact ? 44 : 46);

    final Widget content = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final List<double> minWidths = <double>[
          for (final AppSegmentedOption<T> option in options)
            _minWidth(context, option, base, sub),
        ];
        final double maxWidth =
            constraints.hasBoundedWidth ? constraints.maxWidth : 460.0;
        // 融合轨道：外层左右 3px 内边距 + 相邻项之间 2px 间隙。
        final double rowNeeded = minWidths.fold<double>(0.0, (a, b) => a + b) +
            6 +
            (options.length - 1) * 2;
        final bool singleRow = rowNeeded <= maxWidth + 0.5;

        if (singleRow) {
          return DecoratedBox(
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: p.lineSoft, width: AppStroke.hair),
            ),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int i = 0; i < options.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(
                      // 按实测最小宽度比例分配剩余空间：每一项都不会小于
                      // 自身文字所需宽度，因此不会截断或省略选项文案。
                      flex: math.max(1, (minWidths[i] * 10).round()),
                      child: _Segment(
                        option: options[i],
                        selected: options[i].value == selected.value,
                        height: height,
                        baseStyle: base,
                        subStyle: sub,
                        compact: compact,
                        onTap: () => onChanged(options[i].value),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        // 一行放不下：换成可换行的胶囊平铺，不隐藏任何选项、不横向滚动。
        return Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final AppSegmentedOption<T> option in options)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: maxWidth,
                  minHeight: compact ? 44 : 46,
                ),
                child: _WrappedTile(
                  option: option,
                  selected: option.value == selected.value,
                  baseStyle: base,
                  subStyle: sub,
                  compact: compact,
                  onTap: () => onChanged(option.value),
                ),
              ),
          ],
        );
      },
    );

    if (semanticLabel == null) {
      return content;
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: content,
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.option,
    required this.selected,
    required this.height,
    required this.baseStyle,
    required this.subStyle,
    required this.compact,
    required this.onTap,
  });

  final AppSegmentedOption<T> option;
  final bool selected;
  final double height;
  final TextStyle baseStyle;
  final TextStyle subStyle;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Duration motion = AppMotion.resolve(context, AppMotion.fast);
    final TextStyle labelStyle = baseStyle.merge(option.labelStyle).copyWith(
          color: selected ? p.primary : p.inkSecondary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        );
    final Widget text = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          option.label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.clip,
          textAlign: TextAlign.center,
          style: labelStyle,
        ),
        if (option.subLabel != null) ...<Widget>[
          const SizedBox(height: 1),
          Text(
            option.subLabel!,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            textAlign: TextAlign.center,
            style: subStyle.copyWith(
              color: selected ? p.primary : p.inkMuted,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      label: option.subLabel == null
          ? option.label
          : '${option.label} ${option.subLabel}',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: option.optionKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.sm + 1),
          focusColor: Colors.transparent,
          hoverColor: fade(p.primary, 0.05),
          splashColor: fade(p.primary, 0.12),
          highlightColor: fade(p.primary, 0.06),
          child: AnimatedContainer(
            duration: motion,
            curve: AppMotion.enter,
            height: height,
            padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8),
            decoration: BoxDecoration(
              color: selected ? p.surfaceRaised : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.sm + 1),
              border: Border.all(
                color: selected ? fade(p.primary, 0.62) : Colors.transparent,
                width: AppStroke.hair,
              ),
              boxShadow: selected
                  ? <BoxShadow>[
                      BoxShadow(
                        color: fade(p.shadow, p.isDark ? 0.30 : 0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Center(widthFactor: 1, child: text),
          ),
        ),
      ),
    );
  }
}

class _WrappedTile<T> extends StatelessWidget {
  const _WrappedTile({
    required this.option,
    required this.selected,
    required this.baseStyle,
    required this.subStyle,
    required this.compact,
    required this.onTap,
  });

  final AppSegmentedOption<T> option;
  final bool selected;
  final TextStyle baseStyle;
  final TextStyle subStyle;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Duration motion = AppMotion.resolve(context, AppMotion.fast);
    final TextStyle labelStyle = baseStyle.merge(option.labelStyle).copyWith(
          color: selected ? p.primary : p.ink,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      label: option.subLabel == null
          ? option.label
          : '${option.label} ${option.subLabel}',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: option.optionKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          focusColor: Colors.transparent,
          hoverColor: fade(p.primary, 0.05),
          splashColor: fade(p.primary, 0.12),
          highlightColor: fade(p.primary, 0.06),
          child: AnimatedContainer(
            duration: motion,
            curve: AppMotion.enter,
            constraints: const BoxConstraints(minHeight: 44),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: selected ? p.primarySoft : p.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? fade(p.primary, 0.66) : p.line,
                width: selected ? AppStroke.thick : AppStroke.hair,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        option.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: labelStyle,
                      ),
                      if (option.subLabel != null) ...<Widget>[
                        const SizedBox(height: 1),
                        Text(
                          option.subLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: subStyle.copyWith(
                            color: selected ? p.primary : p.inkMuted,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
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
