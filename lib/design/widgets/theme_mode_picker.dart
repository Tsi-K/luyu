import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../tokens.dart';
import 'app_select.dart';

/// 明暗模式下拉：跟随系统 / 浅色 / 深色，选中立即写入
/// [SettingsController.setThemeMode]，设置页与「我的 → 外观」面板共用。
///
/// 说明文字放在展开菜单的选项副标题里，收起时字段只占一行。
class ThemeModePicker extends StatelessWidget {
  const ThemeModePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final SettingsController settings = context.settings;
    final List<AppSelectOption<ThemeMode>> options =
        <AppSelectOption<ThemeMode>>[
      AppSelectOption<ThemeMode>(
        value: ThemeMode.system,
        label: context.t('profile.themeSystem'),
        caption: context.localized(
          '跟随系统明暗',
          'Follow system light/dark',
          'Ikut mod terang/gelap sistem',
        ),
        leading: Icon(
          Icons.brightness_auto_outlined,
          size: 19,
          color: p.inkSecondary,
        ),
        optionKey: const ValueKey<String>('profile.appearance.mode.system'),
      ),
      AppSelectOption<ThemeMode>(
        value: ThemeMode.light,
        label: context.t('profile.themeLight'),
        caption: context.localized(
          '暖砂底色 · 适合白天与户外',
          'Warm sand base · suits daytime and outdoor use',
          'Latar pasir hangat · sesuai siang dan luar',
        ),
        leading: Icon(
          Icons.light_mode_outlined,
          size: 19,
          color: p.inkSecondary,
        ),
        optionKey: const ValueKey<String>('profile.appearance.mode.light'),
      ),
      AppSelectOption<ThemeMode>(
        value: ThemeMode.dark,
        label: context.t('profile.themeDark'),
        caption: context.localized(
          '低照度 · 夜班与前厅夜间值班',
          'Low light · for night shifts and evening front desk',
          'Cahaya rendah · untuk syif malam dan kaunter hadapan pada malam',
        ),
        leading: Icon(
          Icons.dark_mode_outlined,
          size: 19,
          color: p.inkSecondary,
        ),
        optionKey: const ValueKey<String>('profile.appearance.mode.dark'),
      ),
    ];
    return AppSelect<ThemeMode>(
      fieldKey: const Key('profile.appearance.modeSelect'),
      semanticLabel: context.t('profile.quick.appearanceMode'),
      value: settings.themeMode,
      options: options,
      onChanged: settings.setThemeMode,
    );
  }
}
