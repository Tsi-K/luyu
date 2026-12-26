import 'package:flutter/material.dart';

/// ============================================================================
/// 旅语 · Design Tokens
/// ============================================================================
/// 全应用唯一的视觉常量来源。任何页面 / 组件都不得硬编码颜色、间距、圆角、
/// 字号或时长，一律从这里取值，保证「一处修改，全局生效」。
///
/// 设计意图（详见 docs/DESIGN.md）：
/// - 色彩取自马来西亚海岸与蜡染：绿松石（Straits Teal）+ 暖砂（Warm Sand）
///   + 赤陶（Terracotta），底色是带一点暖调的纸白，而非纯白或冷灰。
/// - 所有颜色以「色板实例」的形式成对提供（light / dark），组件只引用语义名
///   （canvas / surface / ink / primary…），不直接引用十六进制。
/// - 间距为 4pt 基线栅格；字号偏大、行高 1.6~1.8，照顾非母语读者。
/// ============================================================================

/// 以 alpha 0~1 覆盖颜色。用 [Color.withAlpha] 而不是 `withOpacity`，
/// 后者在新版 Flutter 已被弃用；`withAlpha` 在所有 3.x 版本都可用。
Color fade(Color color, double opacity) =>
    color.withAlpha((opacity * 255).round().clamp(0, 255).toInt());

/// 「南洋汽水」主题的多色扩展色板。
///
/// 与只替换主色的经典色板不同，汽水主题在同一套界面里同时使用：
/// - [gradient] / [onGradient]：焦点卡、头图的多色渐变与高对比前景；
/// - [pops] / [onPops]：四种饱和「汽水色」，可作实心色块、图标底、徽章与
///   导航强调色，同时也能直接当文字 / 图标色放在 [AppPalette.surface] 上；
/// - [washes] / [onWashes]：四种浅色 / 夜光色块底与配套的正文色。
///
/// 所有配对都由 `test/design/fizz_theme_test.dart` 与
/// `design/tools/validate_fizz_tokens.py` 按 WCAG 2.1 AA 实测。
@immutable
class AppFizzTheme {
  const AppFizzTheme({
    required this.gradient,
    required this.onGradient,
    required this.pops,
    required this.onPops,
    required this.washes,
    required this.onWashes,
  });

  final List<Color> gradient;
  final Color onGradient;
  final List<Color> pops;
  final List<Color> onPops;
  final List<Color> washes;
  final List<Color> onWashes;

  Color pop(int index) => pops[index % pops.length];
  Color onPop(int index) => onPops[index % onPops.length];
  Color wash(int index) => washes[index % washes.length];
  Color onWash(int index) => onWashes[index % onWashes.length];
}

// ---------------------------------------------------------------------------
// 1. 色板
// ---------------------------------------------------------------------------

/// 一套完整的语义色板。应用只提供 [light] 与 [dark] 两个实例。
@immutable
class AppPalette {
  const AppPalette({
    required this.name,
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceRaised,
    required this.line,
    required this.lineSoft,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.inkInverse,
    required this.primary,
    required this.primaryPressed,
    required this.primarySoft,
    required this.onPrimary,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.clay,
    required this.success,
    required this.warning,
    required this.danger,
    required this.shadow,
    this.fizz,
  });

  final String name;
  final Brightness brightness;

  /// 页面底色（暖纸白 / 深墨绿黑）
  final Color canvas;

  /// 卡片、面板底色
  final Color surface;

  /// 次级面板、输入框、未选中底
  final Color surfaceMuted;

  /// 浮起层（弹层、底部导航）底色
  final Color surfaceRaised;

  /// 分隔线 / 描边
  final Color line;
  final Color lineSoft;

  /// 主文本
  final Color ink;

  /// 次级文本（说明、副标题）
  final Color inkSecondary;

  /// 弱文本（拼音、计数、占位）
  final Color inkMuted;

  /// 深色块上的反白文本
  final Color inkInverse;

  /// 品牌主色：绿松石
  final Color primary;
  final Color primaryPressed;

  /// 主色浅底（标签、选中态背景）
  final Color primarySoft;
  final Color onPrimary;

  /// 辅助色：暖砂金
  final Color accent;
  final Color accentSoft;
  final Color onAccent;

  /// 强调色：赤陶（蜡染里的赭红）
  final Color clay;

  final Color success;
  final Color warning;
  final Color danger;

  /// 阴影基色
  final Color shadow;

  /// 汽水主题的多色扩展；手帖经典 / 默认 santai 为 null（保持原视觉不变）。
  final AppFizzTheme? fizz;

  bool get isFizz => fizz != null;

  static const AppPalette light = AppPalette(
    name: 'jalan-jalan-light',
    brightness: Brightness.light,
    canvas: Color(0xFFF7F1E6),
    surface: Color(0xFFFFFCF6),
    surfaceMuted: Color(0xFFEFE6D6),
    surfaceRaised: Color(0xFFFFFDF8),
    line: Color(0xFFDFD2BE),
    lineSoft: Color(0xFFECE2D1),
    ink: Color(0xFF1B2422),
    inkSecondary: Color(0xFF455350),
    inkMuted: Color(0xFF5E6D69),
    inkInverse: Color(0xFFF7F2E7),
    primary: Color(0xFF0C6B64),
    primaryPressed: Color(0xFF084E49),
    primarySoft: Color(0xFFD9EBE3),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFC08A3E),
    accentSoft: Color(0xFFF6E5C6),
    onAccent: Color(0xFF2A1B08),
    clay: Color(0xFFB8553A),
    success: Color(0xFF2C7858),
    warning: Color(0xFF8E5F14),
    danger: Color(0xFFB23F2C),
    shadow: Color(0xFF142A26),
  );

  static const AppPalette dark = AppPalette(
    name: 'malam-jalan-dark',
    brightness: Brightness.dark,
    canvas: Color(0xFF0C1514),
    surface: Color(0xFF14201E),
    surfaceMuted: Color(0xFF1B2A27),
    surfaceRaised: Color(0xFF1F2E2B),
    line: Color(0xFF2F433E),
    lineSoft: Color(0xFF223531),
    ink: Color(0xFFF4EFE4),
    inkSecondary: Color(0xFFBECBC5),
    inkMuted: Color(0xFF92A39D),
    inkInverse: Color(0xFF0E2421),
    primary: Color(0xFF5AC9B9),
    primaryPressed: Color(0xFF7BDCCB),
    primarySoft: Color(0xFF163632),
    onPrimary: Color(0xFF04231F),
    accent: Color(0xFFE6B86D),
    accentSoft: Color(0xFF2E2518),
    onAccent: Color(0xFF231607),
    clay: Color(0xFFF0906D),
    success: Color(0xFF6ECF9E),
    warning: Color(0xFFE5B55B),
    danger: Color(0xFFEE937B),
    shadow: Color(0xFF000000),
  );

  /// 只在实际 build 中调用（依赖 [Theme]）。
  ///
  /// 主题由 [AppTheme] 构建时会把当前色板挂进 `ThemeData.extensions`，
  /// 这里优先读它，从而支持多套配色预设；直接构造 ThemeData 的场景
  /// （测试等）回退到默认的明 / 暗两套。
  static AppPalette of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPaletteTheme? ext = theme.extension<AppPaletteTheme>();
    if (ext != null) {
      return ext.palette;
    }
    return theme.brightness == Brightness.dark ? dark : light;
  }

  bool get isDark => brightness == Brightness.dark;
}

/// 把当前 [AppPalette] 挂到 ThemeData 上，供 [AppPalette.of] 读取。
///
/// 切换主题时色板直接落位、不做渐变插值，避免颜色经过发灰的中间态。
@immutable
class AppPaletteTheme extends ThemeExtension<AppPaletteTheme> {
  const AppPaletteTheme({required this.palette});

  final AppPalette palette;

  @override
  AppPaletteTheme copyWith({AppPalette? palette}) =>
      AppPaletteTheme(palette: palette ?? this.palette);

  @override
  AppPaletteTheme lerp(ThemeExtension<AppPaletteTheme>? other, double t) {
    if (other is! AppPaletteTheme) {
      return this;
    }
    return t < 0.5 ? this : other;
  }
}

// ---------------------------------------------------------------------------
// 2. 场景插画色阶（代码绘制占位图时使用，不参与语义配色）
// ---------------------------------------------------------------------------

/// 一组用于生成「占位封面 / 插画」的成对色。每门课程从中取一组，
/// 让列表像一本印刷考究的地方志，而不是一堆彩色卡片。
@immutable
class CoverTone {
  const CoverTone({
    required this.base,
    required this.deep,
    required this.wash,
  });

  final Color base;
  final Color deep;
  final Color wash;
}

/// 固定顺序，索引稳定（mock 数据里用 [CoverPalette.indexOf] 取色）。
class CoverPalette {
  CoverPalette._();

  static const CoverTone teal = CoverTone(
    base: Color(0xFF12786F),
    deep: Color(0xFF07514C),
    wash: Color(0xFFD9E9E4),
  );
  static const CoverTone sand = CoverTone(
    base: Color(0xFFC08A45),
    deep: Color(0xFF8A5C24),
    wash: Color(0xFFF3E4CC),
  );
  static const CoverTone clay = CoverTone(
    base: Color(0xFFB25B3E),
    deep: Color(0xFF7E3A25),
    wash: Color(0xFFF2DBD1),
  );
  static const CoverTone indigo = CoverTone(
    base: Color(0xFF3F5B8A),
    deep: Color(0xFF26385C),
    wash: Color(0xFFDEE4F0),
  );
  static const CoverTone moss = CoverTone(
    base: Color(0xFF5A7550),
    deep: Color(0xFF37492F),
    wash: Color(0xFFE2EADB),
  );
  static const CoverTone dusk = CoverTone(
    base: Color(0xFF6C5B7B),
    deep: Color(0xFF453852),
    wash: Color(0xFFE7E0EC),
  );

  static const List<CoverTone> all = <CoverTone>[
    teal,
    sand,
    clay,
    indigo,
    moss,
    dusk,
  ];

  static CoverTone byIndex(int index) => all[index % all.length];
}

// ---------------------------------------------------------------------------
// 3. 间距 / 圆角 / 描边
// ---------------------------------------------------------------------------

/// 4pt 基线栅格。命名用 t 恤码更贴近设计沟通习惯。
class AppSpace {
  AppSpace._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double x2l = 24;
  static const double x3l = 32;
  static const double x4l = 40;
  static const double x5l = 56;
  static const double x6l = 72;

  /// 页面左右安全边距（手机 20，宽屏由 ContentFrame 再收敛）
  static const double page = 20;

  /// 相邻区块之间的呼吸距离
  static const double section = 28;
}

/// 响应式布局尺寸。
///
/// 手机（< 600）和窄平板保留底部导航；桌面与横屏平板（≥ 900）改用左侧
/// 固定导航栏，内容区最大宽度收敛在 [contentMaxWidth]，既不会把长文拉成
/// 一整条，也不会出现「页头贴边、正文居中」的错位。
class AppLayout {
  AppLayout._();

  /// 出现左侧导航栏的视口宽度断点。
  static const double sidebarBreakpoint = 900;

  /// 左侧导航栏宽度（逻辑像素）。
  static const double sideRailWidth = 232;

  /// 左侧导航栏收起为仅图标时的宽度（逻辑像素）。
  static const double sideRailCollapsedWidth = 76;

  /// 手机底部伸缩标签托盘的总高（含上下留白，不含系统手势安全区）。
  /// 全局阿游浮标用同一常量避让导航，不在助手层另写一份易失配的数字。
  static const double bottomNavHeight = 79;

  /// 正文最大宽度：宽屏内容居中在这个范围里，手机 / 平板则自然铺满。
  static const double contentMaxWidth = 1000;

  /// 首页这类双栏页面的最大宽度。
  static const double homeMaxWidth = 1080;

  /// 引导页在宽屏上的最大宽度，避免四张卡片被拉成整屏宽。
  static const double onboardingMaxWidth = 760;

  /// 页面左右内边距——页头、列表、底栏、弹层统一用它。
  static const double pagePadding = AppSpace.page;

  /// 阿游浮标最大缩放 1.5× 时，为窄屏页面底部保留的可滚动净空：
  /// 74 × 1.5 = 111 + 底部间距 12 + 呼吸间隔 16，确保滚到末尾时
  /// 页脚/末项不被放大的浮标盖住（v0.9.16 起 100% 标准体量已比旧版
  /// 整体放大 20%，125% 档的 96×111 仍需这段净空）。
  static const double assistantDockClearance = 139;
}

class AppRadius {
  AppRadius._();

  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius rXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius rSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius rMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius rLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius rXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius rPill = BorderRadius.all(Radius.circular(pill));

  static BorderRadius topLg = const BorderRadius.only(
    topLeft: Radius.circular(xl),
    topRight: Radius.circular(xl),
  );
}

class AppStroke {
  AppStroke._();

  static const double hair = 1;
  static const double thick = 1.5;
  static const double ring = 2;
}

// ---------------------------------------------------------------------------
// 4. 阴影
// ---------------------------------------------------------------------------

class AppShadow {
  AppShadow._();

  /// 浅色主题的阴影刻意低对比、大扩散：靠「环境光」而不是「黑边」塑造层次。
  /// 深色主题几乎不用投影，改用描边区分层级（更接近原生深色界面）。
  static List<BoxShadow> of(BuildContext context, {int level = 1}) {
    final AppPalette p = AppPalette.of(context);
    if (p.isDark) {
      return level == 0
          ? const <BoxShadow>[]
          : <BoxShadow>[
              BoxShadow(
                color: fade(Colors.black, 0.45),
                blurRadius: 24.0 * level,
                offset: Offset(0, 8.0 * level),
              ),
            ];
    }
    switch (level) {
      case 0:
        return const <BoxShadow>[];
      case 2:
        return <BoxShadow>[
          BoxShadow(
            color: fade(p.shadow, 0.10),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: fade(p.shadow, 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ];
      default:
        return <BoxShadow>[
          BoxShadow(
            color: fade(p.shadow, 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: fade(p.shadow, 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ];
    }
  }
}

// ---------------------------------------------------------------------------
// 5. 动效
// ---------------------------------------------------------------------------

class AppMotion {
  AppMotion._();

  static const Duration instant = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 340);
  static const Duration page = Duration(milliseconds: 380);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve emphasized = Curves.easeInOutCubic;
  static const Curve spring = Curves.easeOutBack;

  /// 遵循系统「减弱动态效果」：需要动画时长时用它替代写死的 Duration。
  static Duration resolve(BuildContext context, Duration duration) {
    final MediaQueryData? data = MediaQuery.maybeOf(context);
    return data?.disableAnimations == true ? Duration.zero : duration;
  }
}

// ---------------------------------------------------------------------------
// 6. 字阶
// ---------------------------------------------------------------------------

class AppType {
  AppType._();

  /// 品牌字体族。留空 = 跟随系统（iOS 用苹方，Android 用思源黑体，Web 用
  /// 系统无衬线），这是当前最稳的中英马三语混排方案。
  /// 引入自托管字体后，把这里改成 'LvyuSans' 并在 pubspec 声明即可。
  static const String? family = null;

  /// 展示型标题可选衬线族（例如思源宋体 / Noto Serif SC），默认关闭。
  static const String? displayFamily = null;

  static TextStyle _style({
    required double size,
    required FontWeight weight,
    required Color color,
    required double height,
    double letterSpacing = 0.2,
    String? fontFamily,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFamily: fontFamily,
    );
  }

  /// 完整字阶。字号比常见中文 App 大一档，正文行高 1.75。
  ///
  /// [compact] 为 true 时用于手机端（宽度 < 600）：把展示 / 标题 / 正文
  /// 各收小约 8–12%、行高略收紧，解决「字大框大内容少」的不平衡；
  /// 桌面宽屏保持原字阶不变。用户选择的字号倍率仍会在其上叠加。
  static TextTheme textTheme(AppPalette p, {bool compact = false}) {
    double s(double regular, double mobile) => compact ? mobile : regular;
    return TextTheme(
      displayLarge: _style(
        size: s(34, 30),
        weight: FontWeight.w600,
        color: p.ink,
        height: compact ? 1.2 : 1.24,
        letterSpacing: 0.4,
        fontFamily: displayFamily,
      ),
      displayMedium: _style(
        size: s(28, 25),
        weight: FontWeight.w600,
        color: p.ink,
        height: compact ? 1.24 : 1.28,
        letterSpacing: 0.4,
        fontFamily: displayFamily,
      ),
      displaySmall: _style(
        size: s(24, 22),
        weight: FontWeight.w600,
        color: p.ink,
        height: compact ? 1.28 : 1.32,
        letterSpacing: 0.3,
        fontFamily: displayFamily,
      ),
      headlineLarge: _style(
        size: s(22, 20),
        weight: FontWeight.w600,
        color: p.ink,
        height: compact ? 1.3 : 1.36,
      ),
      headlineMedium: _style(
        size: s(20, 18),
        weight: FontWeight.w600,
        color: p.ink,
        height: compact ? 1.32 : 1.4,
      ),
      headlineSmall: _style(
        size: s(18, 16.5),
        weight: FontWeight.w600,
        color: p.ink,
        height: compact ? 1.38 : 1.44,
      ),
      titleLarge: _style(
        size: s(17, 16),
        weight: FontWeight.w600,
        color: p.ink,
        height: compact ? 1.4 : 1.5,
      ),
      titleMedium: _style(
        size: s(16, 15),
        weight: FontWeight.w600,
        color: p.ink,
        height: compact ? 1.4 : 1.5,
      ),
      titleSmall: _style(
        size: s(14.5, 14),
        weight: FontWeight.w600,
        color: p.ink,
        height: compact ? 1.42 : 1.5,
      ),
      bodyLarge: _style(
        size: s(17, 15.5),
        weight: FontWeight.w400,
        color: p.ink,
        height: compact ? 1.62 : 1.78,
        letterSpacing: 0.3,
      ),
      bodyMedium: _style(
        size: s(15.5, 14.5),
        weight: FontWeight.w400,
        color: p.inkSecondary,
        height: compact ? 1.62 : 1.75,
        letterSpacing: 0.3,
      ),
      bodySmall: _style(
        size: s(13.5, 12.5),
        weight: FontWeight.w400,
        color: p.inkMuted,
        height: compact ? 1.56 : 1.66,
        letterSpacing: 0.25,
      ),
      labelLarge: _style(
        size: s(15, 14),
        weight: FontWeight.w600,
        color: p.ink,
        height: 1.4,
        letterSpacing: 0.4,
      ),
      labelMedium: _style(
        size: s(13, 12.5),
        weight: FontWeight.w500,
        color: p.inkSecondary,
        height: 1.4,
        letterSpacing: 0.6,
      ),
      labelSmall: _style(
        size: s(11.5, 11),
        weight: FontWeight.w500,
        color: p.inkMuted,
        height: 1.4,
        letterSpacing: 0.8,
      ),
    );
  }

  /// 拼音样式：字距略宽、颜色更弱，和汉字形成「注音」的视觉从属关系。
  static TextStyle pinyin(AppPalette p, {double size = 13}) {
    return _style(
      size: size,
      weight: FontWeight.w400,
      color: p.inkMuted,
      height: 1.45,
      letterSpacing: 0.7,
    );
  }

  /// 汉字大字（生词卡 / 对话主句）
  static TextStyle hanzi(
    AppPalette p, {
    double size = 26,
    FontWeight weight = FontWeight.w500,
  }) {
    return _style(
      size: size,
      weight: weight,
      color: p.ink,
      height: 1.45,
      letterSpacing: 1.2,
    );
  }

  /// 全大写小标签（英文/马来文 eyebrow）
  static TextStyle eyebrow(AppPalette p) {
    return _style(
      size: 11,
      weight: FontWeight.w600,
      color: p.inkMuted,
      height: 1.3,
      letterSpacing: 1.6,
    ).copyWith(decoration: TextDecoration.none);
  }
}

// ---------------------------------------------------------------------------
// 7. 便捷扩展
// ---------------------------------------------------------------------------

extension AppBuildContextX on BuildContext {
  /// 当前语义色板
  AppPalette get palette => AppPalette.of(this);

  /// 当前字阶
  TextTheme get tt => Theme.of(this).textTheme;

  bool get isDark => palette.isDark;

  /// 宽度断点：是否宽屏（Web / 平板）
  bool get isWide => MediaQuery.of(this).size.width >= 760;

  /// 底部安全区（配合自定义底栏使用）
  double get safeBottom => MediaQuery.of(this).padding.bottom;
}
