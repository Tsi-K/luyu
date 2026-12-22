import 'package:flutter/material.dart';

import 'tokens.dart';

/// 应用内置的配色预设：每套同时提供亮色与暗景色板。
///
/// 设计原则：明暗的纸面 / 墨色骨架保持不变，只替换「品牌主色 + 暖砂辅助 +
/// 赤陶强调」三颗色，再按同一套推导规则生成浅底、按压态与描边，
/// 保证任何一套预设的可读性与对比度都和默认绿松石一致。
@immutable
class AppThemePreset {
  const AppThemePreset({
    required this.id,
    required this.light,
    required this.dark,
    required this.swatches,
  });

  final String id;
  final AppPalette light;
  final AppPalette dark;

  /// 选择器里的三颗预览色：主色 / 辅助色 / 强调色（亮色版）。
  final List<Color> swatches;

  AppPalette palette(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

class AppThemePresets {
  AppThemePresets._();

  static const String defaultId = 'santai';

  static final List<AppThemePreset> all = <AppThemePreset>[
    const AppThemePreset(
      id: defaultId,
      light: AppPalette.light,
      dark: AppPalette.dark,
      swatches: <Color>[
        Color(0xFF0C6B64),
        Color(0xFFC08A3E),
        Color(0xFFB8553A),
      ],
    ),
    _preset(
      id: 'terracotta',
      lightPrimary: const Color(0xFF9F4C30),
      darkPrimary: const Color(0xFFE9A182),
      lightAccent: const Color(0xFFC08A45),
      darkAccent: const Color(0xFFE6C58A),
      lightClay: const Color(0xFF7C3E52),
      darkClay: const Color(0xFFC992A4),
    ),
    _preset(
      id: 'indigo',
      lightPrimary: const Color(0xFF2D4E7C),
      darkPrimary: const Color(0xFF93B6EC),
      lightAccent: const Color(0xFFBE8F44),
      darkAccent: const Color(0xFFE6C58A),
      lightClay: const Color(0xFFA5563E),
      darkClay: const Color(0xFFE09A7A),
    ),
    _preset(
      id: 'rose',
      lightPrimary: const Color(0xFF98405C),
      darkPrimary: const Color(0xFFF0A0B8),
      lightAccent: const Color(0xFFB98A49),
      darkAccent: const Color(0xFFE6C58A),
      lightClay: const Color(0xFF6E4A78),
      darkClay: const Color(0xFFC7A3D1),
    ),
  ];

  /// 按 id 取预设；不认识或为空时回退到默认绿松石。
  static AppThemePreset byId(String? id) {
    for (final AppThemePreset preset in all) {
      if (preset.id == id) {
        return preset;
      }
    }
    return all.first;
  }

  static AppPalette paletteFor(String? id, Brightness brightness) =>
      byId(id).palette(brightness);

  static AppThemePreset _preset({
    required String id,
    required Color lightPrimary,
    required Color darkPrimary,
    required Color lightAccent,
    required Color darkAccent,
    required Color lightClay,
    required Color darkClay,
  }) {
    return AppThemePreset(
      id: id,
      light: _derive(
        base: AppPalette.light,
        primary: lightPrimary,
        accent: lightAccent,
        clay: lightClay,
      ),
      dark: _derive(
        base: AppPalette.dark,
        primary: darkPrimary,
        accent: darkAccent,
        clay: darkClay,
      ),
      swatches: <Color>[lightPrimary, lightAccent, lightClay],
    );
  }

  static AppPalette _derive({
    required AppPalette base,
    required Color primary,
    required Color accent,
    required Color clay,
  }) {
    final bool dark = base.brightness == Brightness.dark;
    final double up = dark ? 0.18 : 0.22;
    final Color onPrimary = primary.computeLuminance() > 0.38
        ? const Color(0xFF06201D)
        : const Color(0xFFFFFFFF);

    return AppPalette(
      name: '${base.name.split('-').first}-preset-${dark ? 'dark' : 'light'}',
      brightness: base.brightness,
      canvas: Color.alphaBlend(fade(primary, dark ? 0.06 : 0.05), base.canvas),
      surface:
          Color.alphaBlend(fade(primary, dark ? 0.05 : 0.035), base.surface),
      surfaceMuted: Color.alphaBlend(
        fade(primary, dark ? 0.08 : 0.07),
        base.surfaceMuted,
      ),
      surfaceRaised: Color.alphaBlend(
        fade(primary, dark ? 0.07 : 0.03),
        base.surfaceRaised,
      ),
      line: Color.alphaBlend(fade(primary, dark ? 0.30 : 0.22), base.line),
      lineSoft:
          Color.alphaBlend(fade(primary, dark ? 0.22 : 0.14), base.lineSoft),
      ink: base.ink,
      inkSecondary: base.inkSecondary,
      inkMuted: base.inkMuted,
      inkInverse: base.inkInverse,
      primary: primary,
      primaryPressed:
          Color.lerp(primary, dark ? Colors.white : Colors.black, up)!,
      primarySoft:
          Color.alphaBlend(fade(primary, dark ? 0.26 : 0.15), base.surface),
      onPrimary: onPrimary,
      accent: accent,
      accentSoft:
          Color.alphaBlend(fade(accent, dark ? 0.24 : 0.18), base.surface),
      onAccent: dark ? const Color(0xFF20180C) : const Color(0xFF2A1F10),
      clay: clay,
      success: base.success,
      warning: base.warning,
      danger: base.danger,
      shadow: base.shadow,
    );
  }
}
