import 'package:flutter/material.dart';

import 'tokens.dart';

/// 配色所属的系列，用于设置页分组展示与设计系统归档。
///
/// - [heritage]「手帖经典」：既有的四套大地 / 旅行纸感配色，色值保持不变。
/// - [fizz]「南洋汽水」：v0.9.10 新增的四套年轻高饱和配色，从南洋街头
///   汽水与水果取意，用彩色纸底与霓虹暗夜营造明快气氛，不复制任何外部角色。
enum AppThemeCollection { heritage, fizz }

/// 应用内置的配色预设：每套同时提供亮色与暗景色板。
///
/// 设计原则（[AppThemeCollection.heritage]）：明暗的纸面 / 墨色骨架保持不变，
/// 只替换「品牌主色 + 暖砂辅助 + 赤陶强调」三颗色，再按同一套推导规则生成
/// 浅底、按压态与描边，保证任何一套预设的可读性与对比度都和默认绿松石一致。
///
/// 设计原则（[AppThemeCollection.fizz]）：直接给出经过实测的整套语义色板。
/// 高饱和只放在大面积底色、表面与点睛色上；所有预设都遵守同一条可读性契约：
/// [AppPalette.primary] 既能做实心按钮底色（配 [AppPalette.onPrimary]），
/// 也能直接做文字 / 图标色（对标 [AppPalette.canvas]、[AppPalette.surface]
/// 与 [AppPalette.primarySoft]）。因此汽水系列的亮色模式用深而饱和的主色，
/// 暗色模式用深饱和的彩色底 + 霓虹亮主色，避免亮黄、亮绿小字发虚。
@immutable
class AppThemePreset {
  const AppThemePreset({
    required this.id,
    required this.light,
    required this.dark,
    required this.swatches,
    this.collection = AppThemeCollection.heritage,
  });

  final String id;
  final AppPalette light;
  final AppPalette dark;

  /// 选择器里的三颗预览色，按「主氛围 / 对比 / 点睛」排列（取自亮色氛围）。
  /// 只用于预览色点，不参与任何界面着色；实际取色一律走 [light] / [dark]。
  final List<Color> swatches;

  /// 所属系列，决定在选择器里的分组；缺省为经典「手帖」系列。
  final AppThemeCollection collection;

  AppPalette palette(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

class AppThemePresets {
  AppThemePresets._();

  static const String defaultId = 'santai';

  static final List<AppThemePreset> all = <AppThemePreset>[
    // ---- 手帖经典 · Journal classics（既有四套，色值与推导规则保持不变）----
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

    // ---- 南洋汽水 · Nanyang Fizz（v0.9.10 新增：明黄 / 紫蓝 / 薄荷 / 粉紫）----
    const AppThemePreset(
      id: 'mango',
      collection: AppThemeCollection.fizz,
      light: _mangoLight,
      dark: _mangoDark,
      swatches: <Color>[
        Color(0xFFFFC83D),
        Color(0xFF5B21B6),
        Color(0xFFF2644A),
      ],
    ),
    const AppThemePreset(
      id: 'telang',
      collection: AppThemeCollection.fizz,
      light: _telangLight,
      dark: _telangDark,
      swatches: <Color>[
        Color(0xFF4C2BD6),
        Color(0xFFFFC83D),
        Color(0xFFE23D9A),
      ],
    ),
    const AppThemePreset(
      id: 'pandan',
      collection: AppThemeCollection.fizz,
      light: _pandanLight,
      dark: _pandanDark,
      swatches: <Color>[
        Color(0xFF2ED6A1),
        Color(0xFFFFD43B),
        Color(0xFFD63384),
      ],
    ),
    const AppThemePreset(
      id: 'naga',
      collection: AppThemeCollection.fizz,
      light: _nagaLight,
      dark: _nagaDark,
      swatches: <Color>[
        Color(0xFFFF78C8),
        Color(0xFFFFD447),
        Color(0xFF5B2ED6),
      ],
    ),
  ];

  /// 按系列取预设（经典四套在前，汽水四套在后）。
  static List<AppThemePreset> inCollection(AppThemeCollection collection) => all
      .where((AppThemePreset preset) => preset.collection == collection)
      .toList(growable: false);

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

  // -------------------------------------------------------------------------
  // 南洋汽水 · Nanyang Fizz 色板（显式语义色，不套用 _derive）。
  //
  // 命名沿用 [AppPalette] 的字段；亮 / 暗两套互相独立。调色时请同步更新
  // test/design/fizz_theme_test.dart 的对比度断言，确保每套主题的正文、
  // 次级 / 弱文本、主色按钮、强调色标签在亮暗两种模式下都达到 WCAG AA。
  // -------------------------------------------------------------------------

  // 四款汽水主题的多色扩展色板（主色 + 对比色块 + 渐变 + 4 枚汽水色）。
  // 亮色用深饱和汽水色（可当文字/图标也可做实心块配奶白字），
  // 暗色用霓虹汽水色配深色字；washes 是浅彩纸 / 夜光色块底。
  static const AppFizzTheme _mangoFizzLight = AppFizzTheme(
    gradient: <Color>[Color(0xFF5B21B6), Color(0xFF8E2396), Color(0xFFB83A2B)],
    onGradient: Color(0xFFFFF8E7),
    pops: <Color>[
      Color(0xFF5B21B6),
      Color(0xFFC2412B),
      Color(0xFF066A60),
      Color(0xFFA21B68),
    ],
    onPops: <Color>[
      Color(0xFFFFFFFF),
      Color(0xFFFFF8EF),
      Color(0xFFFFFFFF),
      Color(0xFFFFF7FC),
    ],
    washes: <Color>[
      Color(0xFFFFE27A),
      Color(0xFFFFD0BD),
      Color(0xFFBDF2E2),
      Color(0xFFE4D4FF),
    ],
    onWashes: <Color>[
      Color(0xFF2B1B57),
      Color(0xFF3A110A),
      Color(0xFF062E26),
      Color(0xFF24104F),
    ],
  );

  static const AppFizzTheme _mangoFizzDark = AppFizzTheme(
    gradient: <Color>[Color(0xFF4A1D96), Color(0xFF8E1F78), Color(0xFFB63A4A)],
    onGradient: Color(0xFFFFF8E7),
    pops: <Color>[
      Color(0xFFFFD43B),
      Color(0xFFFF9678),
      Color(0xFF5CE6C2),
      Color(0xFFFF8FD0),
    ],
    onPops: <Color>[
      Color(0xFF2B1800),
      Color(0xFF3B0D05),
      Color(0xFF032B22),
      Color(0xFF3A0B2A),
    ],
    washes: <Color>[
      Color(0xFF5A3A12),
      Color(0xFF5C2B3A),
      Color(0xFF124A46),
      Color(0xFF53205A),
    ],
    onWashes: <Color>[
      Color(0xFFFFF3D6),
      Color(0xFFFFE7DD),
      Color(0xFFD9FFF5),
      Color(0xFFFFE3F5),
    ],
  );

  static const AppFizzTheme _telangFizzLight = AppFizzTheme(
    gradient: <Color>[Color(0xFF4C2BD6), Color(0xFF7B2FBE), Color(0xFFB4246F)],
    onGradient: Color(0xFFFFFFFF),
    pops: <Color>[
      Color(0xFF4C2BD6),
      Color(0xFFB01878),
      Color(0xFF00707F),
      Color(0xFF8A5A00),
    ],
    onPops: <Color>[
      Color(0xFFFFFFFF),
      Color(0xFFFFF7FC),
      Color(0xFFFFFFFF),
      Color(0xFFFFF9E0),
    ],
    washes: <Color>[
      Color(0xFFDDD3FF),
      Color(0xFFFFE98A),
      Color(0xFFB8F1F1),
      Color(0xFFFFD1E8),
    ],
    onWashes: <Color>[
      Color(0xFF1B124D),
      Color(0xFF2A1B00),
      Color(0xFF08343A),
      Color(0xFF3E0F2C),
    ],
  );

  static const AppFizzTheme _telangFizzDark = AppFizzTheme(
    gradient: <Color>[Color(0xFF22137A), Color(0xFF4A2BC2), Color(0xFF8C2A8F)],
    onGradient: Color(0xFFF8F5FF),
    pops: <Color>[
      Color(0xFFFFE04D),
      Color(0xFF66F2D2),
      Color(0xFFFF86D0),
      Color(0xFF9AD7FF),
    ],
    onPops: <Color>[
      Color(0xFF1E134D),
      Color(0xFF05332D),
      Color(0xFF3D0B2F),
      Color(0xFF06203F),
    ],
    washes: <Color>[
      Color(0xFF33287F),
      Color(0xFF5C4A12),
      Color(0xFF124A52),
      Color(0xFF57205C),
    ],
    onWashes: <Color>[
      Color(0xFFF3EDFF),
      Color(0xFFFFF3C4),
      Color(0xFFD6FBFF),
      Color(0xFFFFE3F6),
    ],
  );

  static const AppFizzTheme _pandanFizzLight = AppFizzTheme(
    gradient: <Color>[Color(0xFF056C5A), Color(0xFF0B6F7C), Color(0xFFB01E6A)],
    onGradient: Color(0xFFFFFFFF),
    pops: <Color>[
      Color(0xFF056C5A),
      Color(0xFFB31960),
      Color(0xFF006C8C),
      Color(0xFF8A5A00),
    ],
    onPops: <Color>[
      Color(0xFFFFFFFF),
      Color(0xFFFFF7FB),
      Color(0xFFFFFFFF),
      Color(0xFFFFF9E0),
    ],
    washes: <Color>[
      Color(0xFFB4F1D2),
      Color(0xFFFFF0B8),
      Color(0xFFFFD0DB),
      Color(0xFFC7EEFF),
    ],
    onWashes: <Color>[
      Color(0xFF052E24),
      Color(0xFF332400),
      Color(0xFF470D22),
      Color(0xFF042F44),
    ],
  );

  static const AppFizzTheme _pandanFizzDark = AppFizzTheme(
    gradient: <Color>[Color(0xFF063B36), Color(0xFF0B6E64), Color(0xFF7A1F58)],
    onGradient: Color(0xFFF2FFF9),
    pops: <Color>[
      Color(0xFF5CF2C6),
      Color(0xFFFFE066),
      Color(0xFFFFB0CE),
      Color(0xFF7CCBFF),
    ],
    onPops: <Color>[
      Color(0xFF032B20),
      Color(0xFF332400),
      Color(0xFF3D0A1F),
      Color(0xFF062A44),
    ],
    washes: <Color>[
      Color(0xFF0F4F44),
      Color(0xFF4D4216),
      Color(0xFF54263A),
      Color(0xFF123F59),
    ],
    onWashes: <Color>[
      Color(0xFFE3FFF5),
      Color(0xFFFFF3C4),
      Color(0xFFFFE3EC),
      Color(0xFFD9F3FF),
    ],
  );

  static const AppFizzTheme _nagaFizzLight = AppFizzTheme(
    gradient: <Color>[Color(0xFFA81B79), Color(0xFF7B2FD6), Color(0xFFC4394E)],
    onGradient: Color(0xFFFFF5FB),
    pops: <Color>[
      Color(0xFFA81B79),
      Color(0xFF5B2ED6),
      Color(0xFF8A5A00),
      Color(0xFF00717F),
    ],
    onPops: <Color>[
      Color(0xFFFFFFFF),
      Color(0xFFFFFFFF),
      Color(0xFFFFF9E0),
      Color(0xFFFFFFFF),
    ],
    washes: <Color>[
      Color(0xFFFFC2E0),
      Color(0xFFFFE98A),
      Color(0xFFDED4FF),
      Color(0xFFBFF3F2),
    ],
    onWashes: <Color>[
      Color(0xFF3A0D2B),
      Color(0xFF3A2400),
      Color(0xFF21104F),
      Color(0xFF07343A),
    ],
  );

  static const AppFizzTheme _nagaFizzDark = AppFizzTheme(
    gradient: <Color>[Color(0xFF4A155F), Color(0xFF84208A), Color(0xFFB02C62)],
    onGradient: Color(0xFFFFF2FC),
    pops: <Color>[
      Color(0xFFFF7AD9),
      Color(0xFFFFE066),
      Color(0xFF7DE8FF),
      Color(0xFFBDA8FF),
    ],
    onPops: <Color>[
      Color(0xFF380027),
      Color(0xFF332400),
      Color(0xFF062C3A),
      Color(0xFF26105C),
    ],
    washes: <Color>[
      Color(0xFF59205A),
      Color(0xFF514015),
      Color(0xFF173F5C),
      Color(0xFF3C2A7A),
    ],
    onWashes: <Color>[
      Color(0xFFFFE3F7),
      Color(0xFFFFF3C4),
      Color(0xFFD9F4FF),
      Color(0xFFEDE6FF),
    ],
  );

  /// 芒果汽水 · 亮：明黄纸底 + 皇家紫主行动 + 珊瑚汽水橙。
  static const AppPalette _mangoLight = AppPalette(
    name: 'mango-fizz-light',
    brightness: Brightness.light,
    canvas: Color(0xFFFFF1B8),
    surface: Color(0xFFFFFCF0),
    surfaceMuted: Color(0xFFFFE99B),
    surfaceRaised: Color(0xFFFFFFFA),
    line: Color(0xFFEBCB6D),
    lineSoft: Color(0xFFF7E0A0),
    ink: Color(0xFF2B1B57),
    inkSecondary: Color(0xFF573C82),
    inkMuted: Color(0xFF6B4C8F),
    inkInverse: Color(0xFFFFF9E6),
    primary: Color(0xFF5B21B6),
    primaryPressed: Color(0xFF44178F),
    primarySoft: Color(0xFFFFE79B),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFF2644A),
    accentSoft: Color(0xFFFFE6DB),
    onAccent: Color(0xFF3A110A),
    clay: Color(0xFF066A60),
    success: Color(0xFF0A6A4E),
    warning: Color(0xFF865400),
    danger: Color(0xFFB12838),
    shadow: Color(0xFF3B1E7A),
    fizz: _mangoFizzLight,
  );

  /// 芒果汽水 · 暗：茄紫夜色 + 霓虹芒果黄 + 蜜桃珊瑚。
  static const AppPalette _mangoDark = AppPalette(
    name: 'mango-fizz-dark',
    brightness: Brightness.dark,
    canvas: Color(0xFF26123D),
    surface: Color(0xFF351B52),
    surfaceMuted: Color(0xFF422263),
    surfaceRaised: Color(0xFF48276C),
    line: Color(0xFF704B99),
    lineSoft: Color(0xFF57367A),
    ink: Color(0xFFFFF8E7),
    inkSecondary: Color(0xFFF0DDFB),
    inkMuted: Color(0xFFD2B9E6),
    inkInverse: Color(0xFF2B1245),
    primary: Color(0xFFFFD43B),
    primaryPressed: Color(0xFFFFE578),
    primarySoft: Color(0xFF4E2B70),
    onPrimary: Color(0xFF2B1800),
    accent: Color(0xFFFF9678),
    accentSoft: Color(0xFF5C2B3A),
    onAccent: Color(0xFF3B0D05),
    clay: Color(0xFF5CE6C2),
    success: Color(0xFF7DEBAB),
    warning: Color(0xFFFFD166),
    danger: Color(0xFFFF99A7),
    shadow: Color(0xFF080217),
    fizz: _mangoFizzDark,
  );

  /// 蝶豆紫蓝 · 亮：蝶豆花淡紫色底 + 电光靛紫 + 柠檬黄。
  static const AppPalette _telangLight = AppPalette(
    name: 'telang-fizz-light',
    brightness: Brightness.light,
    canvas: Color(0xFFEDE8FF),
    surface: Color(0xFFFCFBFF),
    surfaceMuted: Color(0xFFDED5FF),
    surfaceRaised: Color(0xFFFFFFFF),
    line: Color(0xFFC1B3FA),
    lineSoft: Color(0xFFD8CEFF),
    ink: Color(0xFF1B124D),
    inkSecondary: Color(0xFF443780),
    inkMuted: Color(0xFF574A95),
    inkInverse: Color(0xFFF8F5FF),
    primary: Color(0xFF4C2BD6),
    primaryPressed: Color(0xFF3A1EB0),
    primarySoft: Color(0xFFDED4FF),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFFFC83D),
    accentSoft: Color(0xFFFFF0BF),
    onAccent: Color(0xFF2A1B00),
    clay: Color(0xFFAB1474),
    success: Color(0xFF076B54),
    warning: Color(0xFF7A4F00),
    danger: Color(0xFFAA2144),
    shadow: Color(0xFF25135F),
    fizz: _telangFizzLight,
  );

  /// 蝶豆紫蓝 · 暗：午夜靛蓝底 + 柠檬黄霓虹 + 薄荷青。
  static const AppPalette _telangDark = AppPalette(
    name: 'telang-fizz-dark',
    brightness: Brightness.dark,
    canvas: Color(0xFF130D40),
    surface: Color(0xFF1D1560),
    surfaceMuted: Color(0xFF281E78),
    surfaceRaised: Color(0xFF2D2285),
    line: Color(0xFF493CB0),
    lineSoft: Color(0xFF342886),
    ink: Color(0xFFF8F4FF),
    inkSecondary: Color(0xFFD9D0FF),
    inkMuted: Color(0xFFB1A6F2),
    inkInverse: Color(0xFF1B124D),
    primary: Color(0xFFFFE04D),
    primaryPressed: Color(0xFFFFF08A),
    primarySoft: Color(0xFF3A2A96),
    onPrimary: Color(0xFF1E134D),
    accent: Color(0xFF66F2D2),
    accentSoft: Color(0xFF124A46),
    onAccent: Color(0xFF05332D),
    clay: Color(0xFFFF86D0),
    success: Color(0xFF7BF0B0),
    warning: Color(0xFFFFD166),
    danger: Color(0xFFFF92A8),
    shadow: Color(0xFF06021C),
    fizz: _telangFizzDark,
  );

  /// 斑兰薄荷 · 亮：薄荷奶绿色底 + 深松绿 + 柠檬黄与莓粉。
  static const AppPalette _pandanLight = AppPalette(
    name: 'pandan-fizz-light',
    brightness: Brightness.light,
    canvas: Color(0xFFDAFAEA),
    surface: Color(0xFFF7FFFB),
    surfaceMuted: Color(0xFFC2F3DD),
    surfaceRaised: Color(0xFFFDFFFE),
    line: Color(0xFF91DDBF),
    lineSoft: Color(0xFFB5ECCF),
    ink: Color(0xFF072E28),
    inkSecondary: Color(0xFF1F5249),
    inkMuted: Color(0xFF2F6C5D),
    inkInverse: Color(0xFFF0FFF8),
    primary: Color(0xFF056C5A),
    primaryPressed: Color(0xFF045244),
    primarySoft: Color(0xFFB4F1D2),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFFFD43B),
    accentSoft: Color(0xFFFFF2BD),
    onAccent: Color(0xFF332200),
    clay: Color(0xFFB31960),
    success: Color(0xFF086E50),
    warning: Color(0xFF855600),
    danger: Color(0xFFAE2537),
    shadow: Color(0xFF063B32),
    fizz: _pandanFizzLight,
  );

  /// 斑兰薄荷 · 暗：深林翡翠底 + 霓虹薄荷 + 柠檬黄与西瓜粉。
  static const AppPalette _pandanDark = AppPalette(
    name: 'pandan-fizz-dark',
    brightness: Brightness.dark,
    canvas: Color(0xFF062A25),
    surface: Color(0xFF0D3A32),
    surfaceMuted: Color(0xFF124A3F),
    surfaceRaised: Color(0xFF175448),
    line: Color(0xFF2A7263),
    lineSoft: Color(0xFF1C564B),
    ink: Color(0xFFF2FFF9),
    inkSecondary: Color(0xFFC4F1DF),
    inkMuted: Color(0xFF9ADCC6),
    inkInverse: Color(0xFF052A23),
    primary: Color(0xFF5CF2C6),
    primaryPressed: Color(0xFF86FFD9),
    primarySoft: Color(0xFF145245),
    onPrimary: Color(0xFF032B20),
    accent: Color(0xFFFFE066),
    accentSoft: Color(0xFF3D4A22),
    onAccent: Color(0xFF332400),
    clay: Color(0xFFFFC2DA),
    success: Color(0xFF86F0A8),
    warning: Color(0xFFFFD166),
    danger: Color(0xFFFFC4CC),
    shadow: Color(0xFF021713),
    fizz: _pandanFizzDark,
  );

  /// 火龙粉紫 · 亮：火龙果粉底 + 玫紫主行动 + 明黄与电光紫。
  static const AppPalette _nagaLight = AppPalette(
    name: 'naga-fizz-light',
    brightness: Brightness.light,
    canvas: Color(0xFFFFE4F1),
    surface: Color(0xFFFFF9FC),
    surfaceMuted: Color(0xFFFFD0E8),
    surfaceRaised: Color(0xFFFFFCFE),
    line: Color(0xFFF2A0CC),
    lineSoft: Color(0xFFFBC4DE),
    ink: Color(0xFF34113D),
    inkSecondary: Color(0xFF65305F),
    inkMuted: Color(0xFF7C3F73),
    inkInverse: Color(0xFFFFF5FB),
    primary: Color(0xFFA81B79),
    primaryPressed: Color(0xFF871060),
    primarySoft: Color(0xFFFFC2E0),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFFFD447),
    accentSoft: Color(0xFFFFF2BE),
    onAccent: Color(0xFF3A2400),
    clay: Color(0xFF5B2ED6),
    success: Color(0xFF076B52),
    warning: Color(0xFF804F00),
    danger: Color(0xFFB0223A),
    shadow: Color(0xFF4A103A),
    fizz: _nagaFizzLight,
  );

  /// 火龙粉紫 · 暗：茄紫酒夜色底 + 霓虹玫粉 + 明黄与长春花紫。
  static const AppPalette _nagaDark = AppPalette(
    name: 'naga-fizz-dark',
    brightness: Brightness.dark,
    canvas: Color(0xFF241033),
    surface: Color(0xFF341848),
    surfaceMuted: Color(0xFF421F5E),
    surfaceRaised: Color(0xFF49246A),
    line: Color(0xFF6E3C95),
    lineSoft: Color(0xFF563178),
    ink: Color(0xFFFFF2FC),
    inkSecondary: Color(0xFFF1CDEA),
    inkMuted: Color(0xFFD4A9D5),
    inkInverse: Color(0xFF2D0D3C),
    primary: Color(0xFFFF7AD9),
    primaryPressed: Color(0xFFFFA0E3),
    primarySoft: Color(0xFF5A2068),
    onPrimary: Color(0xFF380027),
    accent: Color(0xFFFFE066),
    accentSoft: Color(0xFF4D2B3A),
    onAccent: Color(0xFF332400),
    clay: Color(0xFFBDA8FF),
    success: Color(0xFF7BF0B0),
    warning: Color(0xFFFFD166),
    danger: Color(0xFFFF92A8),
    shadow: Color(0xFF080214),
    fizz: _nagaFizzDark,
  );
}
