import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../theme_presets.dart';
import '../tokens.dart';
import 'app_select.dart';

/// 配色预设选择器：八套可用主题收在一个下拉菜单里。
///
/// - 「手帖经典」四套与「南洋汽水」四套按原顺序排列，每项左侧用紧凑色点
///   预览，右侧辅助说明标明所属系列；
/// - 收起时字段只显示当前主题的色点与名称，展开后才列出全部选项；
/// - 选中即通过 [SettingsController.setThemePreset] 写入并即时换肤，
///   同时触发 [onSelected]；键盘、读屏与减弱动效由共用的 [AppSelect] 保证。
class ThemePresetPicker extends StatelessWidget {
  const ThemePresetPicker({super.key, this.onSelected});

  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final SettingsController settings = context.settings;
    final String selected = settings.themePreset;
    final List<AppSelectOption<String>> options = <AppSelectOption<String>>[
      for (final AppThemeCollection collection in AppThemeCollection.values)
        for (final AppThemePreset preset
            in AppThemePresets.inCollection(collection))
          AppSelectOption<String>(
            value: preset.id,
            label: context.t('theme.preset.${preset.id}'),
            caption: context.t('theme.group.${collection.name}'),
            leading: PresetSwatches(
              preset: preset,
              ringColor: p.surfaceRaised,
              compact: true,
            ),
            optionKey: ValueKey<String>('theme.preset.${preset.id}'),
          ),
    ];
    return AppSelect<String>(
      fieldKey: const Key('theme.preset.select'),
      semanticLabel: context.t('theme.presetTitle'),
      value: selected,
      options: options,
      onChanged: (String id) {
        settings.setThemePreset(id);
        onSelected?.call(id);
      },
    );
  }
}

/// 主题的三色/四色预览圆点；下拉字段里用紧凑尺寸，弹出菜单里稍大。
class PresetSwatches extends StatelessWidget {
  const PresetSwatches({
    super.key,
    required this.preset,
    required this.ringColor,
    this.compact = false,
  });

  final AppThemePreset preset;
  final Color ringColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final double dot = compact ? 13 : 20;
    final double step = compact ? 6 : 9;
    final int count = preset.light.fizz != null ? 4 : 3;
    final double width = dot + step * (count - 1);
    final List<Color> colors = switch (preset.light.fizz) {
      final AppFizzTheme fizz => <Color>[
          for (int i = 0; i < 4; i++) fizz.pop(i),
        ],
      _ => preset.swatches,
    };
    return SizedBox(
      width: width,
      height: dot,
      child: Stack(
        children: <Widget>[
          for (int i = count - 1; i >= 0; i--)
            Positioned(
              left: i * step,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: colors[i],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ringColor,
                    width: compact ? 1.4 : 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
