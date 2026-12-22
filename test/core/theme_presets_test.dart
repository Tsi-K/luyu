import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/json_store.dart';
import 'package:lvyu/core/strings.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/theme_presets.dart';
import 'package:lvyu/design/tokens.dart';

const List<String> _classicIds = <String>[
  'santai',
  'terracotta',
  'indigo',
  'rose',
];
const List<String> _fizzIds = <String>['mango', 'telang', 'pandan', 'naga'];

void main() {
  test('八套配色：经典四套留在前面，南洋汽水四套新增在后，id 与主色唯一', () {
    final Set<String> ids =
        AppThemePresets.all.map((AppThemePreset p) => p.id).toSet();
    expect(AppThemePresets.all.length, 8);
    expect(ids.length, AppThemePresets.all.length);
    expect(
      AppThemePresets.all.map((AppThemePreset p) => p.id).toList(),
      <String>[..._classicIds, ..._fizzIds],
    );
    expect(
      AppThemePresets.inCollection(AppThemeCollection.heritage)
          .map((AppThemePreset p) => p.id)
          .toList(),
      _classicIds,
    );
    expect(
      AppThemePresets.inCollection(AppThemeCollection.fizz)
          .map((AppThemePreset p) => p.id)
          .toList(),
      _fizzIds,
    );

    expect(AppThemePresets.defaultId, 'santai');
    expect(AppThemePresets.byId('not-a-theme').id, AppThemePresets.defaultId);
    expect(AppThemePresets.byId(null).id, AppThemePresets.defaultId);
    for (final String id in _classicIds) {
      final AppThemePreset preset = AppThemePresets.byId(id);
      expect(preset.id, id);
      expect(preset.collection, AppThemeCollection.heritage);
    }
    for (final String id in _fizzIds) {
      final AppThemePreset preset = AppThemePresets.byId(id);
      expect(preset.id, id);
      expect(preset.collection, AppThemeCollection.fizz);
    }

    // 每套主题在亮 / 暗模式下的主色都彼此不同，避免「换了名字没换皮肤」。
    final Set<int> lightPrimaries = AppThemePresets.all
        .map((AppThemePreset p) => p.light.primary.toARGB32())
        .toSet();
    expect(lightPrimaries.length, AppThemePresets.all.length);
    final Set<int> darkPrimaries = AppThemePresets.all
        .map((AppThemePreset p) => p.dark.primary.toARGB32())
        .toSet();
    expect(darkPrimaries.length, AppThemePresets.all.length);

    for (final AppThemePreset preset in AppThemePresets.all) {
      expect(preset.light.brightness, Brightness.light, reason: preset.id);
      expect(preset.dark.brightness, Brightness.dark, reason: preset.id);
      expect(preset.light.isDark, isFalse, reason: preset.id);
      expect(preset.dark.isDark, isTrue, reason: preset.id);
      expect(preset.swatches, hasLength(3), reason: preset.id);
    }
  });

  test('经典四套色值保持原样，仅新增汽水系列显式色板', () {
    expect(AppThemePresets.byId('terracotta').light.primary,
        const Color(0xFF9F4C30));
    expect(
        AppThemePresets.byId('indigo').light.primary, const Color(0xFF2D4E7C));
    expect(AppThemePresets.byId('rose').light.primary, const Color(0xFF98405C));
    expect(AppThemePresets.byId('rose').light.ink, AppPalette.light.ink);
    // 新主题使用独立色板：亮色不是暖砂纸，暗色也不是默认夜玉。
    for (final String id in _fizzIds) {
      final AppThemePreset preset = AppThemePresets.byId(id);
      expect(preset.light.canvas, isNot(AppPalette.light.canvas), reason: id);
      expect(preset.dark.canvas, isNot(AppPalette.dark.canvas), reason: id);
      expect(preset.light.name, '$id-fizz-light');
      expect(preset.dark.name, '$id-fizz-dark');
    }
    expect(AppThemePresets.paletteFor('mango', Brightness.light).canvas,
        const Color(0xFFFFF1B8));
    expect(AppThemePresets.paletteFor('mango', Brightness.dark).primary,
        const Color(0xFFFFD43B));
    expect(AppThemePresets.paletteFor('telang', Brightness.light).primary,
        const Color(0xFF4C2BD6));
    expect(AppThemePresets.paletteFor('pandan', Brightness.light).canvas,
        const Color(0xFFDAFAEA));
    expect(AppThemePresets.paletteFor('naga', Brightness.dark).canvas,
        const Color(0xFF241033));
  });

  test('ThemeData 携带所选配色的调色板（亮 / 暗与 ColorScheme）', () {
    for (final AppThemePreset preset in AppThemePresets.all) {
      for (final Brightness brightness in Brightness.values) {
        final AppPalette expected = preset.palette(brightness);
        final ThemeData theme = AppTheme.forPreset(preset.id, brightness);
        final AppPaletteTheme? ext = theme.extension<AppPaletteTheme>();
        expect(ext, isNotNull, reason: '${preset.id}-$brightness');
        expect(ext!.palette.primary, expected.primary,
            reason: '${preset.id}-$brightness');
        expect(ext.palette.canvas, expected.canvas,
            reason: '${preset.id}-$brightness');
        expect(theme.brightness, brightness);
        expect(theme.colorScheme.primary, expected.primary);
        expect(theme.colorScheme.onPrimary, expected.onPrimary);
        expect(theme.colorScheme.surface, expected.surface);
        expect(theme.scaffoldBackgroundColor, expected.canvas);
      }
    }
    // 未知 id 仍回退到默认「南洋手帖」。
    expect(
      AppTheme.forPreset('not-a-theme', Brightness.dark)
          .extension<AppPaletteTheme>()!
          .palette
          .primary,
      AppPalette.dark.primary,
    );
  });

  test('主题选择写入设置并能在新控制器里读回（含四套汽水主题）', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final SettingsController first = SettingsController(store: store);
    addTearDown(first.dispose);
    expect(first.themePreset, AppThemePresets.defaultId);

    first.setThemePreset('rose');
    await Future<void>.delayed(Duration.zero);
    final SettingsController second = SettingsController(store: store);
    addTearDown(second.dispose);
    await second.load();
    expect(second.themePreset, 'rose');

    // v0.9.10 新增的四个 id 沿用同一份 lvyu.settings.v1 持久化契约。
    for (final String id in _fizzIds) {
      first.setThemePreset(id);
      await Future<void>.delayed(Duration.zero);
      expect(await store.read(), contains('"themePreset":"$id"'));
      final SettingsController reloaded = SettingsController(store: store);
      addTearDown(reloaded.dispose);
      await reloaded.load();
      expect(reloaded.themePreset, id);
      expect(AppThemePresets.paletteFor(reloaded.themePreset, Brightness.light),
          AppThemePresets.byId(id).light);
    }

    second.setThemePreset('not-a-theme');
    await Future<void>.delayed(Duration.zero);
    final SettingsController third = SettingsController(store: store);
    addTearDown(third.dispose);
    await third.load();
    expect(third.themePreset, AppThemePresets.defaultId);
  });

  test('汽水主题的三种语言名称齐全、唯一，分组标题也有三语', () {
    const Map<String, List<String>> expectedNames = <String, List<String>>{
      'mango': <String>['芒果汽水', 'Mango fizz', 'Soda mangga'],
      'telang': <String>['蝶豆紫蓝', 'Blue pea violet', 'Ungu bunga telang'],
      'pandan': <String>['斑兰薄荷', 'Pandan mint', 'Pudina pandan'],
      'naga': <String>['火龙粉紫', 'Dragonfruit punch', 'Soda buah naga'],
    };
    for (final MapEntry<String, List<String>> entry in expectedNames.entries) {
      expect(kStrings['theme.preset.${entry.key}'], entry.value);
    }
    // 每套主题在三种界面语言下都有非空名称，且同一语言里八套名称互不重复。
    for (final AppThemePreset preset in AppThemePresets.all) {
      final List<String>? labels = kStrings['theme.preset.${preset.id}'];
      expect(labels, isNotNull, reason: preset.id);
      expect(labels, hasLength(3), reason: preset.id);
      for (final String label in labels!) {
        expect(label.trim(), isNotEmpty, reason: preset.id);
      }
    }
    for (int lang = 0; lang < 3; lang++) {
      final Set<String> names = AppThemePresets.all
          .map((AppThemePreset p) => kStrings['theme.preset.${p.id}']![lang])
          .toSet();
      expect(names.length, AppThemePresets.all.length, reason: 'lang=$lang');
    }
    for (final String group in <String>['heritage', 'fizz']) {
      final List<String>? labels = kStrings['theme.group.$group'];
      expect(labels, hasLength(3), reason: group);
      for (final String label in labels!) {
        expect(label.trim(), isNotEmpty, reason: group);
      }
    }
  });
}
