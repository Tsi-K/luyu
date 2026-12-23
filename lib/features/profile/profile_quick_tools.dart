import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/background_update_manager.dart';
import '../../core/update_availability.dart';
import '../../core/update_scope.dart';
import '../../design/app_density.dart';
import '../../design/app_theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/language_select.dart';
import '../../design/widgets/theme_mode_picker.dart';
import '../../design/widgets/theme_preset_picker.dart';
import '../../design/widgets/typography_settings_panel.dart';
import '../shell/app_shell_navigation.dart';
import 'update_status_pill.dart';

/// 快捷邮票的固定边长（热区 46×46）。
const double _kQuickStampWidth = 46;

/// 分隔线（1px）加左右各 5px 留白。
const double _kQuickDividerWidth = 11;

/// 工具条内部最左侧与标题/上方的呼吸间距。
const double _kQuickLeadingGap = AppSpace.xs;

/// 可选快捷入口的固定优先级：空间不够时从末尾开始收进「更多」。
const List<_QuickSlot> _kQuickSlotsInOrder = <_QuickSlot>[
  _QuickSlot.appearance,
  _QuickSlot.language,
  _QuickSlot.goal,
  _QuickSlot.update,
];

/// 工具条根据可用宽度量出的布局：哪些入口直接露出、哪些收进更多。
@immutable
class _QuickBarLayout {
  const _QuickBarLayout({
    required this.visible,
    required this.overflow,
    required this.showDivider,
  });

  final List<_QuickSlot> visible;
  final Set<_QuickSlot> overflow;
  final bool showDivider;
}

/// 不按视口宽度写死断点：只认 AppTopBar 测出的「扣掉姓名后真正可用的
/// 宽度」。有多少空间就放多少枚入口；只有放不下全部四枚时才出现「更多」，
/// 把未露出的入口按原顺序收进面板。齿轮是设置入口，任何宽度下都保留。
_QuickBarLayout _resolveQuickBarLayout(double? availableWidth) {
  const double fullWidth = _kQuickLeadingGap +
      _kQuickStampWidth * 4 +
      _kQuickDividerWidth +
      _kQuickStampWidth;
  if (availableWidth == null || availableWidth >= fullWidth) {
    return const _QuickBarLayout(
      visible: _kQuickSlotsInOrder,
      overflow: <_QuickSlot>{},
      showDivider: true,
    );
  }
  // k 枚快捷入口直接显示 + 更多 + 分隔线 + 齿轮。
  for (int k = _kQuickSlotsInOrder.length - 1; k >= 0; k--) {
    final double needed = _kQuickLeadingGap +
        _kQuickStampWidth * k +
        _kQuickStampWidth +
        _kQuickDividerWidth +
        _kQuickStampWidth;
    if (availableWidth >= needed) {
      return _QuickBarLayout(
        visible: _kQuickSlotsInOrder.take(k).toList(growable: false),
        overflow: _kQuickSlotsInOrder.skip(k).toSet(),
        showDivider: true,
      );
    }
  }
  // 连「更多」也放不下：只保留齿轮锚点，不省略姓名。
  return const _QuickBarLayout(
    visible: <_QuickSlot>[],
    overflow: <_QuickSlot>{},
    showDivider: false,
  );
}

/// 「我的」顶栏个人快捷工具条。
///
/// 只占顶栏右侧一小簇（不铺满）：每个入口是 46×46 热区的主题化小邮票，
/// 齿轮是实心主色方形锚点并沿用原 `profile.settingsAction` 键进入设置页。
class ProfileQuickBar extends StatefulWidget {
  const ProfileQuickBar({
    super.key,
    required this.onSettings,
    required this.onStudyGoal,
    required this.onCheckUpdate,
    this.availableWidth,
    this.updateManager,
    this.availability,
    this.autoCheckUpdates = true,
  });

  /// 齿轮：保持现有设置页入口。
  final VoidCallback onSettings;

  /// 学习目标：滚到并短高亮「我的」页内学习偏好卡。
  final VoidCallback onStudyGoal;

  /// 无更新任务时打开现有检查更新弹窗。
  final VoidCallback onCheckUpdate;

  /// 顶栏扣掉返回键、姓名实际宽度与最小间距后，留给工具条的最大宽度。
  /// 为 null（例如独立预览）时视为空间充足，显示全部入口。
  final double? availableWidth;

  /// 测试可注入；省略时从 [UpdateScope] 读取应用级后台更新管理器。
  final BackgroundUpdateManager? updateManager;

  /// 测试可注入；省略时从 [UpdateAvailabilityScope] 读取版本检查状态。
  final UpdateAvailabilityController? availability;

  /// 测试可关闭自动预检，避免无关用例触网。
  final bool autoCheckUpdates;

  @override
  State<ProfileQuickBar> createState() => _ProfileQuickBarState();
}

class _ProfileQuickBarState extends State<ProfileQuickBar> {
  BackgroundUpdateManager? _manager;
  UpdateAvailabilityController? _availability;
  bool _autoCheckRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final BackgroundUpdateManager? manager =
        widget.updateManager ?? UpdateScope.maybeOf(context);
    if (!identical(manager, _manager)) {
      _manager?.removeListener(_onChanged);
      _manager = manager;
      _manager?.addListener(_onChanged);
    }
    final UpdateAvailabilityController? availability =
        widget.availability ?? UpdateAvailabilityScope.maybeOf(context);
    if (!identical(availability, _availability)) {
      _availability?.removeListener(_onChanged);
      _availability = availability;
      _availability?.addListener(_onChanged);
    }
    _maybeScheduleAutoCheck();
  }

  void _onChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  /// 打开「我的」时后台预检一次新版本（每个工具条只自动触发一次）。
  void _maybeScheduleAutoCheck() {
    if (_autoCheckRequested || !widget.autoCheckUpdates) {
      return;
    }
    final UpdateAvailabilityController? availability = _availability;
    if (availability == null) {
      return;
    }
    final ShellNavigationController? navigation =
        ShellNavigationScope.maybeOf(context);
    if (navigation != null && navigation.index != 4) {
      return;
    }
    _autoCheckRequested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _availability == availability) {
        unawaited(availability.ensureChecked());
      }
    });
  }

  @override
  void dispose() {
    _manager?.removeListener(_onChanged);
    _availability?.removeListener(_onChanged);
    super.dispose();
  }

  Future<void> _openAppearance() async {
    final bool openTypography = await showAppearanceSheet(context);
    if (openTypography && mounted) {
      await _afterSheetClosed();
      if (mounted) {
        await showTypographySettingsSheet(context);
      }
    }
  }

  Future<void> _openMore(Set<_QuickSlot> hidden) async {
    final _MoreAction? action = await showMoreShortcutsSheet(
      context,
      updateSubtitle: _updateSubtitle(context),
      hidden: hidden,
    );
    if (!mounted || action == null) {
      return;
    }
    switch (action) {
      case _MoreAction.appearance:
        await _afterSheetClosed();
        if (mounted) {
          await _openAppearance();
        }
      case _MoreAction.language:
        await _afterSheetClosed();
        if (mounted) {
          await showLanguageSheet(context);
        }
      case _MoreAction.goal:
        await _afterSheetClosed();
        if (mounted) {
          widget.onStudyGoal();
        }
      case _MoreAction.update:
        await _afterSheetClosed();
        if (mounted) {
          _handleUpdateTap();
        }
    }
  }

  void _handleUpdateTap() {
    final BackgroundUpdateManager? manager = _manager;
    if (manager != null && manager.state.isActive) {
      // 下载/校验/安装/暂停等后台任务进行中：不打开检查弹窗、不打断下载，
      // 只请更新浮窗回来（若被关闭则重新显示并展开，若已收起则展开）。
      UpdateOverlayController.restore();
      return;
    }
    widget.onCheckUpdate();
  }

  String _updateSubtitle(BuildContext context) {
    final BackgroundUpdateState? state = _manager?.state;
    if (state != null && state.isActive) {
      return backgroundUpdateSummary(context, state);
    }
    final UpdateAvailabilityController? availability = _availability;
    if (availability != null &&
        availability.status == UpdateAvailabilityStatus.available) {
      return _availableLabel(context, availability.latestVersion);
    }
    return context.t('profile.quick.updateIdle');
  }

  String _availableLabel(BuildContext context, String version) {
    return version.isEmpty
        ? context.t('profile.quick.updateAvailable')
        : context.tn(
            'profile.quick.updateAvailableVersion',
            <String, String>{'version': version},
          );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final BackgroundUpdateState? updateState = _manager?.state;
    final bool active = updateState?.isActive ?? false;
    final bool failedTask =
        active && updateState!.phase == BackgroundUpdatePhase.failed;
    final UpdateAvailabilityController? availability = _availability;
    final bool available = !active &&
        availability != null &&
        availability.status == UpdateAvailabilityStatus.available;
    final bool checking = !active &&
        availability != null &&
        availability.status == UpdateAvailabilityStatus.checking;

    final Widget appearance = _QuickStamp(
      key: const ValueKey<String>('profile.quick.appearance'),
      slot: _QuickSlot.appearance,
      icon: Icons.palette_outlined,
      label: context.t('profile.quick.appearance'),
      tooltip: context.t('profile.quick.appearance'),
      onTap: _openAppearance,
    );
    final Widget language = _QuickStamp(
      key: const ValueKey<String>('profile.quick.language'),
      slot: _QuickSlot.language,
      icon: Icons.language_rounded,
      label: context.t('profile.quick.language'),
      tooltip: context.t('profile.quick.language'),
      onTap: () => showLanguageSheet(context),
    );
    final Widget goal = _QuickStamp(
      key: const ValueKey<String>('profile.quick.goal'),
      slot: _QuickSlot.goal,
      icon: Icons.track_changes_rounded,
      label: context.t('profile.quick.goal'),
      tooltip: context.t('profile.quick.goal'),
      hint: context.t('profile.quick.goalHint'),
      onTap: widget.onStudyGoal,
    );
    final Widget update = _buildUpdateStamp(
      context,
      active: active,
      failedTask: failedTask,
      available: available,
      checking: checking,
      state: updateState,
      availability: availability,
    );
    final Widget divider = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Container(
        key: const ValueKey<String>('profile.quick.divider'),
        width: 1,
        height: 24,
        color: p.line,
      ),
    );
    final Widget gear = _QuickStamp(
      key: const Key('profile.settingsAction'),
      slot: _QuickSlot.settings,
      icon: Icons.settings_rounded,
      label: context.t('settings.title'),
      tooltip: context.t('settings.title'),
      onTap: widget.onSettings,
    );

    final _QuickBarLayout layout =
        _resolveQuickBarLayout(widget.availableWidth);
    final Map<_QuickSlot, Widget> stamps = <_QuickSlot, Widget>{
      _QuickSlot.appearance: appearance,
      _QuickSlot.language: language,
      _QuickSlot.goal: goal,
      _QuickSlot.update: update,
    };
    final List<Widget> children = <Widget>[
      for (final _QuickSlot slot in layout.visible) stamps[slot]!,
    ];
    if (layout.overflow.isNotEmpty) {
      final String hiddenNames = layout.overflow
          .map((_QuickSlot slot) => switch (slot) {
                _QuickSlot.appearance => context.t('profile.quick.appearance'),
                _QuickSlot.language => context.t('profile.quick.language'),
                _QuickSlot.goal => context.t('profile.quick.goal'),
                _QuickSlot.update => context.t('profile.quick.update'),
                _ => '',
              })
          .where((String name) => name.isNotEmpty)
          .join(context.language == AppLanguage.zh ? '、' : ', ');
      children.add(
        _QuickStamp(
          key: const ValueKey<String>('profile.quick.more'),
          slot: _QuickSlot.more,
          icon: Icons.more_horiz_rounded,
          label: context.t('profile.quick.more'),
          tooltip: context.t('profile.quick.more'),
          hint: '${context.t('profile.quick.moreHint')} · $hiddenNames',
          onTap: () => _openMore(layout.overflow),
        ),
      );
    }
    if (layout.showDivider) {
      children.add(divider);
    }
    children.add(gear);
    return Row(
      key: const ValueKey<String>('profile.quick.bar'),
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(width: _kQuickLeadingGap),
        ...children,
      ],
    );
  }

  Widget _buildUpdateStamp(
    BuildContext context, {
    required bool active,
    required bool failedTask,
    required bool available,
    required bool checking,
    required BackgroundUpdateState? state,
    required UpdateAvailabilityController? availability,
  }) {
    final AppPalette p = context.palette;
    final _QuickTone tone = _quickTone(context, _QuickSlot.update);
    String label;
    String? hint;
    Widget? overlay;
    double iconSize = 19;
    if (active) {
      label = backgroundUpdateSummary(context, state!);
      hint = context.t('profile.quick.updateRestoreHint');
      if (!failedTask) {
        // 后台下载（含暂停 / 校验 / 安装）或浮窗被隐藏时，图标上直接显示
        // 进度环：总长度未知则呈不确定态，知道总长时按已收字节画弧。
        overlay = Positioned.fill(
          child: Center(
            child: SizedBox(
              width: 31,
              height: 31,
              child: CircularProgressIndicator(
                key: const ValueKey<String>('profile.quick.update.progress'),
                value: state.progress,
                strokeWidth: 2.4,
                strokeCap: StrokeCap.round,
                backgroundColor: fade(tone.foreground, 0.20),
                valueColor: AlwaysStoppedAnimation<Color>(tone.foreground),
              ),
            ),
          ),
        );
        iconSize = 15;
      } else {
        overlay = Positioned(
          right: -1,
          top: -1,
          child: _UpdateBadgeDot(color: p.danger, ring: p.surface),
        );
      }
    } else if (available) {
      final String version = availability!.latestVersion;
      label = _availableLabel(context, version);
      hint = context.t('profile.quick.updateAvailableHint');
      // 小圆点只是视觉提示；读屏与提示文案里已经写明「有可用更新」。
      overlay = Positioned(
        right: -1,
        top: -1,
        child: _UpdateBadgeDot(
          color: p.fizz?.pop(1) ?? p.clay,
          ring: p.surface,
        ),
      );
    } else if (checking) {
      label = context.t('profile.quick.updateChecking');
    } else {
      label = context.t('profile.quick.update');
    }
    return _QuickStamp(
      key: const ValueKey<String>('profile.quick.update'),
      slot: _QuickSlot.update,
      icon: Icons.system_update_alt_rounded,
      iconSize: iconSize,
      label: label,
      tooltip: label,
      hint: hint,
      overlay: overlay,
      onTap: _handleUpdateTap,
    );
  }
}

Future<void> _afterSheetClosed() =>
    Future<void>.delayed(const Duration(milliseconds: 180));

enum _QuickSlot { appearance, language, goal, update, more, settings }

@immutable
class _QuickTone {
  const _QuickTone({
    required this.background,
    required this.foreground,
    required this.border,
    required this.hoverBackground,
    required this.pressedBackground,
    required this.hoverShadow,
  });

  final Color background;
  final Color foreground;
  final Color border;
  final Color hoverBackground;
  final Color pressedBackground;
  final Color hoverShadow;
}

/// 主题化小邮票配色：
/// - 汽水（fizz）：底色用 `AppFizzTheme.wash(tone)`，图标用高对比 `onWash(tone)`，
///   细描边取同色系 `pop(tone)`；
/// - 手帖经典：克制语义色（外观暖金 / 语言主色绿松石 / 目标赤陶 / 更新成功绿），
///   以低比例混入表面色作浅底；
/// - 齿轮与「更多」保持中性 / 主色实心锚点，不参与彩色轮换。
_QuickTone _quickTone(BuildContext context, _QuickSlot slot) {
  final AppPalette p = context.palette;
  if (slot == _QuickSlot.settings) {
    return _QuickTone(
      background: p.primary,
      foreground: p.onPrimary,
      border: Colors.transparent,
      hoverBackground: p.primaryPressed,
      pressedBackground: p.primaryPressed,
      hoverShadow: fade(p.primary, 0.36),
    );
  }
  if (slot == _QuickSlot.more) {
    return _QuickTone(
      background: p.surfaceMuted,
      foreground: p.inkSecondary,
      border: p.line,
      hoverBackground: Color.alphaBlend(fade(p.ink, 0.05), p.surfaceMuted),
      pressedBackground: Color.alphaBlend(fade(p.ink, 0.11), p.surfaceMuted),
      hoverShadow: fade(p.shadow, 0.16),
    );
  }
  final AppFizzTheme? fizz = p.fizz;
  if (fizz != null) {
    final int tone = switch (slot) {
      _QuickSlot.appearance => 0,
      _QuickSlot.language => 1,
      _QuickSlot.goal => 2,
      _QuickSlot.update => 3,
      _ => 0,
    };
    final Color background = fizz.wash(tone);
    final Color foreground = fizz.onWash(tone);
    final Color pop = fizz.pop(tone);
    return _QuickTone(
      background: background,
      foreground: foreground,
      border: fade(pop, p.isDark ? 0.70 : 0.48),
      hoverBackground:
          Color.alphaBlend(fade(pop, p.isDark ? 0.16 : 0.10), background),
      pressedBackground: Color.alphaBlend(
          fade(foreground, p.isDark ? 0.18 : 0.14), background),
      hoverShadow: fade(pop, 0.34),
    );
  }
  final Color semantic = switch (slot) {
    _QuickSlot.appearance => p.warning,
    _QuickSlot.language => p.primary,
    _QuickSlot.goal => p.clay,
    _QuickSlot.update => p.success,
    _ => p.inkSecondary,
  };
  return _QuickTone(
    background:
        Color.alphaBlend(fade(semantic, p.isDark ? 0.16 : 0.10), p.surface),
    foreground: semantic,
    border: fade(semantic, p.isDark ? 0.40 : 0.26),
    hoverBackground:
        Color.alphaBlend(fade(semantic, p.isDark ? 0.24 : 0.16), p.surface),
    pressedBackground:
        Color.alphaBlend(fade(semantic, p.isDark ? 0.30 : 0.23), p.surface),
    hoverShadow: fade(semantic, 0.28),
  );
}

/// 46×46 可聚焦按钮里的 36×36 圆角小邮票。
class _QuickStamp extends StatefulWidget {
  const _QuickStamp({
    super.key,
    required this.slot,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.iconSize = 19,
    this.hint,
    this.overlay,
  });

  final _QuickSlot slot;
  final IconData icon;
  final double iconSize;
  final String label;
  final String tooltip;
  final String? hint;
  final VoidCallback onTap;

  /// 叠在邮票右上/内部的额外状态（进度环、更新小圆点），由调用方提供定位。
  final Widget? overlay;

  @override
  State<_QuickStamp> createState() => _QuickStampState();
}

class _QuickStampState extends State<_QuickStamp> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final _QuickTone tone = _quickTone(context, widget.slot);
    final Duration motion = AppMotion.resolve(context, AppMotion.fast);
    final Color background = _pressed
        ? tone.pressedBackground
        : _hovered
            ? tone.hoverBackground
            : tone.background;
    final double scale = _pressed ? 0.92 : (_hovered ? 1.03 : 1.0);

    return Semantics(
      button: true,
      enabled: true,
      label: widget.label,
      hint: widget.hint,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: widget.tooltip,
        waitDuration: const Duration(milliseconds: 450),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap,
            onHover: (bool hovering) {
              if (_hovered != hovering) {
                setState(() => _hovered = hovering);
              }
            },
            onFocusChange: (bool focused) {
              if (_focused != focused) {
                setState(() => _focused = focused);
              }
            },
            onHighlightChanged: (bool pressed) {
              if (_pressed != pressed) {
                setState(() => _pressed = pressed);
              }
            },
            customBorder: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
            splashFactory: NoSplash.splashFactory,
            hoverColor: Colors.transparent,
            highlightColor: Colors.transparent,
            focusColor: Colors.transparent,
            splashColor: Colors.transparent,
            child: AnimatedContainer(
              duration: motion,
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _focused ? fade(p.primary, 0.10) : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border:
                    _focused ? Border.all(color: p.primary, width: 2) : null,
              ),
              child: AnimatedScale(
                scale: scale,
                duration: motion,
                curve: Curves.easeOut,
                child: AnimatedContainer(
                  duration: motion,
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: _focused ? p.primary : tone.border,
                      width: 1.3,
                    ),
                    boxShadow: _hovered && !_pressed
                        ? <BoxShadow>[
                            BoxShadow(
                              color: tone.hoverShadow,
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : const <BoxShadow>[],
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: <Widget>[
                      Icon(
                        widget.icon,
                        size: widget.iconSize,
                        color: tone.foreground,
                      ),
                      if (widget.overlay != null) widget.overlay!,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UpdateBadgeDot extends StatelessWidget {
  const _UpdateBadgeDot({required this.color, required this.ring});

  final Color color;
  final Color ring;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        key: const ValueKey<String>('profile.quick.update.badge'),
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: ring, width: 1.5),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 底部面板：外观 / 语言 / 字号与字体 / 更多
// ---------------------------------------------------------------------------

/// 打开「外观与主题」底部面板；返回 true 表示用户点了「字号与字体」。
Future<bool> showAppearanceSheet(BuildContext context) async {
  final _AppearanceAction? action =
      await showModalBottomSheet<_AppearanceAction>(
    context: context,
    isScrollControlled: true,
    // 面板内的明暗/主题点选会即时重建整棵主题树；底部面板自己的背景必须
    // 跟着 sheetContext.palette 重绘，不能固定为打开瞬间的旧色，否则从深色
    // 切到浅色汽水主题后会出现「深色底 + 浅色新主题字」的错配。
    backgroundColor: Colors.transparent,
    elevation: 0,
    // 背景 Material 放进 _AppearanceSheet 内部，用其自身 context 的
    // palette 绘制：面板内切换明暗 / 配色时背景与文字在同一次重建里更新。
    builder: (BuildContext sheetContext) => const _AppearanceSheet(),
  );
  return action == _AppearanceAction.typography;
}

enum _AppearanceAction { typography }

class _AppearanceSheet extends StatelessWidget {
  const _AppearanceSheet();

  @override
  Widget build(BuildContext context) {
    // 底部面板由 showModalBottomSheet 捕获打开瞬间的 InheritedTheme；
    // 面板内切换明暗 / 配色时，需要按当前设置重新解析主题，背景、文字、
    // 分段选中态与下拉字段才会与整页一起即时换肤。
    return _LiveSheetTheme(
      builder: (BuildContext context) => _buildSheet(context),
    );
  }

  Widget _buildSheet(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    return Material(
      color: p.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: AppCompactScope(
      child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const Key('profile.appearanceScroll'),
        padding: EdgeInsets.fromLTRB(
          density.compact ? AppSpace.lg : AppSpace.xl,
          density.compact ? AppSpace.md : AppSpace.lg,
          density.compact ? AppSpace.lg : AppSpace.xl,
          density.compact ? AppSpace.md : AppSpace.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      fade(p.warning, p.isDark ? 0.16 : 0.10),
                      p.surface,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: fade(p.warning, 0.26)),
                  ),
                  child:
                      Icon(Icons.palette_outlined, size: 19, color: p.warning),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Text(
                    context.t('profile.quick.appearance'),
                    style: context.tt.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              context.t('profile.quick.appearanceHint'),
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.55,
              ),
            ),
            SizedBox(height: density.compact ? AppSpace.md : AppSpace.lg),
            Text(
              context.t('profile.quick.appearanceMode'),
              style: context.tt.titleSmall,
            ),
            const SizedBox(height: AppSpace.sm),
            const ThemeModePicker(),
            SizedBox(height: density.compact ? AppSpace.md : AppSpace.xl),
            Text(
              context.t('theme.presetTitle'),
              style: context.tt.titleSmall,
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              context.t('profile.quick.appearancePresetHint'),
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpace.md),
            const ThemePresetPicker(),
            const SizedBox(height: AppSpace.xs),
            Divider(height: 1, color: p.lineSoft),
            const SizedBox(height: AppSpace.xs),
            AppListTile(
              key: const Key('profile.appearance.typography'),
              leading: const TypographyGlyph(),
              title: context.t('profile.typography'),
              subtitle: context.t('profile.quick.appearanceTypographyHint'),
              trailing: const Icon(Icons.chevron_right_rounded, size: 20),
              padding: EdgeInsets.symmetric(
                vertical: density.compact ? AppSpace.sm : AppSpace.md,
              ),
              onTap: () =>
                  Navigator.of(context).pop(_AppearanceAction.typography),
            ),
            SizedBox(height: density.compact ? 6 : AppSpace.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('profile.appearance.done'),
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  minimumSize: Size(0, density.buttonHeight),
                  padding: EdgeInsets.symmetric(
                    horizontal: density.buttonPadding,
                  ),
                  textStyle: TextStyle(
                    fontSize: density.buttonFontSize,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(context.t('common.done')),
              ),
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}

/// 用当前设置（配色预设 / 明暗 / 字体）实时解析主题的面板外壳。
class _LiveSheetTheme extends StatelessWidget {
  const _LiveSheetTheme({required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final SettingsController settings = context.settings;
    final Brightness platform = MediaQuery.platformBrightnessOf(context);
    final Brightness brightness = switch (settings.themeMode) {
      ThemeMode.dark => Brightness.dark,
      ThemeMode.light => Brightness.light,
      ThemeMode.system => platform,
    };
    return Theme(
      data: AppTheme.forPreset(
        settings.themePreset,
        brightness,
        fontFamily: settings.activeFontFamily,
        fontFamilyFallback: settings.activeFontFallbacks,
      ),
      child: Builder(builder: builder),
    );
  }
}

/// 语言选择底部面板：面板里只放一个统一的语言下拉菜单，不把三种语言
/// 全部铺成列表；在菜单里选中即写入设置、收起面板并即时切换界面语言。
Future<void> showLanguageSheet(BuildContext context) {
  final AppPalette p = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (BuildContext sheetContext) {
      final AppPalette sheetPalette = sheetContext.palette;
      final AppDensity density = AppDensity.of(sheetContext);
      return AppCompactScope(
        child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const Key('profile.languageScroll'),
          padding: EdgeInsets.fromLTRB(
            density.sheetPadding,
            density.compact ? AppSpace.md : AppSpace.lg,
            density.sheetPadding,
            density.compact ? AppSpace.md : AppSpace.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(
                        fade(sheetPalette.primary, p.isDark ? 0.18 : 0.10),
                        sheetPalette.surface,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(
                        color: fade(sheetPalette.primary, 0.26),
                      ),
                    ),
                    child: Icon(
                      Icons.language_rounded,
                      size: 19,
                      color: sheetPalette.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Text(
                      sheetContext.t('profile.quick.language'),
                      style: sheetContext.tt.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              Builder(
                builder: (BuildContext currentContext) => Text(
                  currentContext.t('profile.languageHint'),
                  style: currentContext.tt.bodySmall?.copyWith(
                    color: sheetPalette.inkSecondary,
                    height: 1.55,
                  ),
                ),
              ),
              SizedBox(height: density.compact ? AppSpace.md : AppSpace.lg),
              LanguageSelect(
                onChanged: (AppLanguage lang) {
                  Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
        ),
      );
    },
  );
}

/// 「字号与字体」合并面板：与设置页共用 TextScalePicker / FontPicker 与同一份偏好。
Future<void> showTypographySettingsSheet(BuildContext context) {
  final AppPalette p = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (BuildContext ctx) {
      final AppDensity density = AppDensity.of(ctx);
      return AppCompactScope(
        child: SafeArea(
        child: SingleChildScrollView(
          key: const Key('profile.typographyScroll'),
          padding: EdgeInsets.fromLTRB(
            density.sheetPadding,
            density.compact ? AppSpace.md : AppSpace.lg,
            density.sheetPadding,
            density.compact ? AppSpace.md : AppSpace.md,
          ),
          child: TypographySettingsPanel(
            onDone: () => Navigator.of(ctx).pop(),
          ),
        ),
        ),
      );
    },
  );
}

enum _MoreAction { appearance, language, goal, update }

/// 「更多」面板：只收纳当前宽度下没露出的快捷入口（名称、顺序固定），
/// 不再固定为某一种窄屏模式。外观打开外观面板，语言打开语言下拉面板，
/// 学习目标与更新沿用原有流程。
Future<_MoreAction?> showMoreShortcutsSheet(
  BuildContext context, {
  required String updateSubtitle,
  required Set<_QuickSlot> hidden,
}) {
  final AppPalette p = context.palette;
  final List<_QuickSlot> slots = <_QuickSlot>[
    for (final _QuickSlot slot in _kQuickSlotsInOrder)
      if (hidden.contains(slot)) slot,
  ];
  return showModalBottomSheet<_MoreAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (BuildContext sheetContext) {
      final AppPalette sheetPalette = sheetContext.palette;
      final AppDensity density = AppDensity.of(sheetContext);
      return AppCompactScope(
        child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const Key('profile.quick.moreScroll'),
          padding: EdgeInsets.fromLTRB(
            density.sheetPadding,
            density.compact ? AppSpace.md : AppSpace.lg,
            density.sheetPadding,
            density.compact ? AppSpace.md : AppSpace.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                sheetContext.t('profile.quick.more'),
                style: sheetContext.tt.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpace.xs),
              for (int index = 0; index < slots.length; index++)
                if (slots[index] == _QuickSlot.appearance)
                  AppListTile(
                    key: const Key('profile.quick.more.appearance'),
                    leading: AppTileGlyph(
                      icon: Icons.palette_outlined,
                      size: 36,
                      color: sheetPalette.warning,
                    ),
                    title: sheetContext.t('profile.quick.appearance'),
                    subtitle: sheetContext.t(
                      'theme.preset.${sheetContext.settings.themePreset}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    showDivider: index < slots.length - 1,
                    onTap: () =>
                        Navigator.of(sheetContext).pop(_MoreAction.appearance),
                  )
                else if (slots[index] == _QuickSlot.language)
                  AppListTile(
                    key: const Key('profile.quick.more.language'),
                    leading: AppTileGlyph(
                      icon: Icons.language_rounded,
                      size: 36,
                      color: sheetPalette.primary,
                    ),
                    title: sheetContext.t('profile.quick.language'),
                    subtitle: sheetContext.language.nativeLabel,
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    showDivider: index < slots.length - 1,
                    onTap: () =>
                        Navigator.of(sheetContext).pop(_MoreAction.language),
                  )
                else if (slots[index] == _QuickSlot.goal)
                  AppListTile(
                    key: const Key('profile.quick.more.goal'),
                    leading: AppTileGlyph(
                      icon: Icons.track_changes_rounded,
                      size: 36,
                      color: sheetPalette.clay,
                    ),
                    title: sheetContext.t('profile.quick.goal'),
                    subtitle: sheetContext.tn(
                      'profile.dailyGoalValue',
                      <String, String>{
                        'n': '${sheetContext.settings.dailyGoalMinutes}',
                      },
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    showDivider: index < slots.length - 1,
                    onTap: () =>
                        Navigator.of(sheetContext).pop(_MoreAction.goal),
                  )
                else if (slots[index] == _QuickSlot.update)
                  AppListTile(
                    key: const Key('profile.quick.more.update'),
                    leading: AppTileGlyph(
                      icon: Icons.system_update_alt_rounded,
                      size: 36,
                      color: sheetPalette.success,
                    ),
                    title: sheetContext.t('profile.quick.update'),
                    subtitle: updateSubtitle,
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                    onTap: () =>
                        Navigator.of(sheetContext).pop(_MoreAction.update),
                  ),
            ],
          ),
        ),
        ),
      );
    },
  );
}
