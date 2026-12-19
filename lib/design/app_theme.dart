// iOS 的横向推入转场 builder 定义在 Cupertino 库里，material.dart 不再转出它。
// 只按名引入这一个符号，避免整库引入带来的命名歧义。
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'theme_presets.dart';
import 'tokens.dart';

/// 应用主题。只做「把 tokens 翻译成 ThemeData」这一件事，
/// 组件的具体样式由 design/widgets 下的自绘组件负责。
class AppTheme {
  AppTheme._();

  static ThemeData get light => forPalette(AppPalette.light);
  static ThemeData get dark => forPalette(AppPalette.dark);

  /// 按配色预设 id 与明暗生成主题；未知 id 回退到默认绿松石。
  ///
  /// [fontFamily] 为当前语言选中的字体族（null = 系统默认），
  /// [fontFamilyFallback] 为其他语言已选字体，用于补足主字体缺失的字形。
  static ThemeData forPreset(
    String? presetId,
    Brightness brightness, {
    String? fontFamily,
    List<String> fontFamilyFallback = const <String>[],
  }) =>
      forPalette(
        AppThemePresets.paletteFor(presetId, brightness),
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
      );

  /// 用指定色板生成主题，并把色板挂到 extension 上供页面读取。
  static ThemeData forPalette(
    AppPalette p, {
    String? fontFamily,
    List<String> fontFamilyFallback = const <String>[],
  }) =>
      _build(
        p,
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
      );

  static ThemeData _build(
    AppPalette p, {
    String? fontFamily,
    List<String> fontFamilyFallback = const <String>[],
  }) {
    final List<String>? fallback =
        fontFamilyFallback.isEmpty ? null : fontFamilyFallback;
    final TextTheme tt = AppType.textTheme(p).apply(
      fontFamily: fontFamily,
      fontFamilyFallback: fallback,
    );

    final ColorScheme scheme = ColorScheme(
      brightness: p.brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primarySoft,
      onPrimaryContainer: p.ink,
      secondary: p.accent,
      onSecondary: p.onAccent,
      secondaryContainer: p.accentSoft,
      onSecondaryContainer: p.ink,
      tertiary: p.clay,
      onTertiary: const Color(0xFFFFFFFF),
      error: p.danger,
      onError: const Color(0xFFFFFFFF),
      surface: p.surface,
      onSurface: p.ink,
      outline: p.line,
      shadow: p.shadow,
      scrim: Colors.black,
      inverseSurface: p.ink,
      onInverseSurface: p.inkInverse,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      textTheme: tt,
      primaryTextTheme: AppType.textTheme(p).apply(
        fontFamily: fontFamily,
        fontFamilyFallback: fallback,
      ),
      fontFamily: fontFamily,
      fontFamilyFallback: fallback,
      primaryColor: p.primary,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.canvas,
      dividerColor: p.lineSoft,
      iconTheme: IconThemeData(color: p.inkSecondary, size: 22),
      // Flutter 的 InkWell / 默认按钮会在键盘高亮模式下叠加 12% 白色焦点块；
      // 在桌面上按住 Ctrl / Alt 就会让已聚焦的导航项闪出白框。焦点仍可
      // 通过读屏语义与键盘操作，但不绘制这层默认底色。
      focusColor: Colors.transparent,
      visualDensity: VisualDensity.standard,
      // 平台原生动效：iOS 用横向推入，Android 用 Material 缩放淡入。
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      extensions: <ThemeExtension<dynamic>>[
        AppPaletteTheme(palette: p),
      ],
    );
  }
}
