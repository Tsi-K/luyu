import 'package:flutter/material.dart';

import 'tokens.dart';

/// 移动端紧凑密度（v0.9.15）。
///
/// 反馈集中在手机上「框大字少」：同样的卡片和按钮在 390 / 360 / 320 宽的
/// 屏幕里占掉太多纵向空间，一屏只能看两三条。这里把密度作为**按视口宽度
/// 生效**的运行时数据：
/// - 手机竖屏（宽 < 600）：紧凑密度——页面左右 16、卡片内边距 14、主按钮
///   高 46、列表行垂直 9、区块间距 18，并搭配 [AppCompactScope] 的字阶；
/// - 平板 / 桌面（≥ 600）：完全沿用 v0.9.14 的宽松尺寸，桌面观感不被压扁。
///
/// 紧凑不等于缩小可点区域：主按钮 46、次级按钮 44、分段选项 44–50、
/// 列表行 ≥ 44、底部导航项 62 高，均保持 ≥ 44–48px 热区；用户字号倍率
/// 仍由 MediaQuery.textScaler 叠加，特大字号下文字与控件继续放大并可滚动。
@immutable
class AppDensity {
  const AppDensity._(this.compact);

  final bool compact;

  static const AppDensity regular = AppDensity._(false);
  static const AppDensity compactDensity = AppDensity._(true);

  /// 手机宽度阈值：与 `AppLayout.sidebarBreakpoint`（900）及平板宽度区分。
  static const double mobileBreakpoint = 600;

  static bool isCompact(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    return size.width > 0 && size.width < mobileBreakpoint;
  }

  static AppDensity of(BuildContext context) =>
      isCompact(context) ? compactDensity : regular;

  /// 页面左右安全边距：手机 16（原 20），桌面 20。
  double get pagePadding => compact ? 16 : AppSpace.page;

  /// 相邻区块的间距：手机 18（原 28），桌面 28。
  double get sectionGap => compact ? 18 : AppSpace.section;

  /// 相邻区块之间的中等间距：手机 14（原 20）。
  double get blockGap => compact ? 14 : AppSpace.xl;

  /// 卡片内边距：手机 14（原 20）。
  double get cardPadding => compact ? 14 : AppSpace.xl;

  /// 紧凑卡片 / 内嵌面板内边距：手机 12（原 16）。
  double get cardPaddingTight => compact ? 12 : AppSpace.lg;

  /// 卡片圆角：手机 16（原 20），保留原有柔和感。
  double get cardRadius => compact ? 16 : AppRadius.lg;

  /// 主按钮高度：手机 46（原 52），仍高于 44px 最小热区。
  double get buttonHeight => compact ? 46 : 52;

  /// 主按钮左右内边距：手机 18（原 24），让短按钮不再「大框小字」。
  double get buttonPadding => compact ? 18 : AppSpace.x2l;

  /// 主按钮字号：手机 15（原 16）。
  double get buttonFontSize => compact ? 15 : 16;

  /// 小按钮高度：桌面 40，手机 44（保证可点热区）。
  double get smallButtonHeight => compact ? 44 : 40;

  /// 小按钮左右内边距：手机 14（原 16）。
  double get smallButtonPadding => compact ? 14 : AppSpace.lg;

  /// 列表行默认垂直内边距：手机 9（原 12）。
  double get listRowVertical => compact ? 9 : AppSpace.md;

  /// 列表行默认水平内边距：手机 14（原 16）。
  double get listRowHorizontal => compact ? 14 : AppSpace.lg;

  /// 底部面板 / 弹窗内边距：手机 16（原 16–20）。
  double get sheetPadding => compact ? 16 : AppSpace.xl;

  /// 顶栏垂直内边距：手机 6（原 8）。
  double get topBarVertical => compact ? 6 : AppSpace.sm;
}

/// 把当前页面（或底部面板 / 弹窗）切换为手机端紧凑字阶。
///
/// 只在 [AppDensity.isCompact] 为 true 时包一层 [Theme]；桌面直接原样返回，
/// 不产生任何额外层级或视觉变化。页面根 `Scaffold` 外的自定义字体族与
/// 回退链会原样保留。
class AppCompactScope extends StatelessWidget {
  const AppCompactScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!AppDensity.isCompact(context)) {
      return child;
    }
    final ThemeData theme = Theme.of(context);
    final TextTheme base = theme.textTheme;
    final TextTheme compactTheme = AppType.textTheme(
      context.palette,
      compact: true,
    ).apply(
      fontFamily: base.bodyMedium?.fontFamily,
      fontFamilyFallback: base.bodyMedium?.fontFamilyFallback,
    );
    return Theme(
      data: theme.copyWith(
        textTheme: compactTheme,
        primaryTextTheme: compactTheme,
      ),
      child: DefaultTextStyle.merge(
        style: compactTheme.bodyMedium,
        child: child,
      ),
    );
  }
}

// v0.9.15: mobile density tokens; desktop values remain unchanged.
