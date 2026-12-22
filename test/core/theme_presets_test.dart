import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/json_store.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/theme_presets.dart';
import 'package:lvyu/design/tokens.dart';

void main() {
  test('四套配色 id 唯一，浅色主色互不相同', () {
    final Set<String> ids =
        AppThemePresets.all.map((AppThemePreset p) => p.id).toSet();
    expect(ids.length, AppThemePresets.all.length);
    expect(ids, contains(AppThemePresets.defaultId));
    expect(AppThemePresets.byId('not-a-theme').id, AppThemePresets.defaultId);
    final Set<int> primaries = AppThemePresets.all
        .map((AppThemePreset p) => p.light.primary.toARGB32())
        .toSet();
    expect(primaries.length, AppThemePresets.all.length);
  });

  test('ThemeData 携带所选配色的调色板', () {
    for (final AppThemePreset preset in AppThemePresets.all) {
      final ThemeData theme = AppTheme.forPreset(preset.id, Brightness.light);
      final AppPaletteTheme? ext = theme.extension<AppPaletteTheme>();
      expect(ext, isNotNull);
      expect(ext!.palette.primary, preset.light.primary);
      final ThemeData dark = AppTheme.forPreset(preset.id, Brightness.dark);
      expect(
        dark.extension<AppPaletteTheme>()!.palette.primary,
        preset.dark.primary,
      );
    }
  });

  test('主题选择写入设置并能在新控制器里读回', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final SettingsController first = SettingsController(store: store);
    expect(first.themePreset, AppThemePresets.defaultId);
    first.setThemePreset('rose');
    await Future<void>.delayed(Duration.zero);

    final SettingsController second = SettingsController(store: store);
    await second.load();
    expect(second.themePreset, 'rose');

    second.setThemePreset('not-a-theme');
    await Future<void>.delayed(Duration.zero);
    final SettingsController third = SettingsController(store: store);
    await third.load();
    expect(third.themePreset, AppThemePresets.defaultId);
  });
}
