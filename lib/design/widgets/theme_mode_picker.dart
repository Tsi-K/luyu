import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../app_density.dart';
import 'app_segmented_select.dart';

/// 明暗模式分段选择：跟随系统 / 浅色 / 深色。
///
/// 只有 3 个短选项，属于「一眼扫完」的偏好，直接平铺成紧凑分段控件，
/// 选中立即写入 [SettingsController.setThemeMode]；窄屏、长英文 / 马来文
/// 或特大字号下一行放不下时自动换成可换行的胶囊平铺，不会截断文案。
/// 设置页与「我的 → 外观与主题」底部面板共用。
class ThemeModePicker extends StatelessWidget {
  const ThemeModePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final SettingsController settings = context.settings;
    final bool compact = AppDensity.isCompact(context);
    return AppSegmentedSelect<ThemeMode>(
      key: const Key('profile.appearance.modeSelect'),
      compact: compact,
      semanticLabel: context.t('profile.quick.appearanceMode'),
      value: settings.themeMode,
      options: <AppSegmentedOption<ThemeMode>>[
        AppSegmentedOption<ThemeMode>(
          value: ThemeMode.system,
          label: context.t('profile.themeSystem'),
          optionKey: const ValueKey<String>('profile.appearance.mode.system'),
        ),
        AppSegmentedOption<ThemeMode>(
          value: ThemeMode.light,
          label: context.t('profile.themeLight'),
          optionKey: const ValueKey<String>('profile.appearance.mode.light'),
        ),
        AppSegmentedOption<ThemeMode>(
          value: ThemeMode.dark,
          label: context.t('profile.themeDark'),
          optionKey: const ValueKey<String>('profile.appearance.mode.dark'),
        ),
      ],
      onChanged: settings.setThemeMode,
    );
  }
}
