import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/background_update_manager.dart';
import '../../core/update_availability.dart';
import '../../core/update_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/theme_preset_picker.dart';
import '../../design/widgets/typography_settings_panel.dart';
import '../shell/app_shell_navigation.dart';
import 'update_status_pill.dart';

/// 「我的」顶栏快捷工具条的三种密度。
///
/// - [full]：桌面宽屏（与侧栏同一断点），外观 / 语言 / 学习目标 / 更新 + 分隔线 + 齿轮；
/// - [compact]：普通手机窄屏，常驻外观 / 语言 / 更新 + 齿轮，学习目标留在宽屏；
/// - [overflow]：极窄屏或大字号，降级为外观 + 更多 + 齿轮，更多面板收纳语言 / 学习目标 / 更新。
enum ProfileQuickBarMode { full, compact, overflow }

/// 按当前视口与系统字号决定工具条密度。
ProfileQuickBarMode profileQuickBarModeOf(BuildContext context) {
  final double width = MediaQuery.sizeOf(context).width;
  if (width >= AppLayout.sidebarBreakpoint) {
    return ProfileQuickBarMode.full;
  }
  final double scale = MediaQuery.textScalerOf(context).scale(1);
  if (width < 360 || scale > 1.001) {
    return ProfileQuickBarMode.overflow;
  }
  return ProfileQuickBarMode.compact;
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

  Future<void> _openMore() async {
    final _MoreAction? action = await showMoreShortcutsSheet(
      context,
      updateSubtitle: _updateSubtitle(context),
    );
    if (!mounted || action == null) {
      return;
    }
    switch (action) {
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
    final ProfileQuickBarMode mode = profileQuickBarModeOf(context);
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
    final Widget more = _QuickStamp(
      key: const ValueKey<String>('profile.quick.more'),
      slot: _QuickSlot.more,
      icon: Icons.more_horiz_rounded,
      label: context.t('profile.quick.more'),
      tooltip: context.t('profile.quick.more'),
      hint: context.t('profile.quick.moreHint'),
      onTap: _openMore,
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

    final List<Widget> children;
    switch (mode) {
      case ProfileQuickBarMode.full:
        children = <Widget>[appearance, language, goal, update, divider, gear];
      case ProfileQuickBarMode.compact:
        children = <Widget>[appearance, language, update, divider, gear];
      case ProfileQuickBarMode.overflow:
        children = <Widget>[appearance, more, divider, gear];
    }
    return Row(
      key: const ValueKey<String>('profile.quick.bar'),
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(width: AppSpace.xs),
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
    builder: (BuildContext sheetContext) => Material(
      color: sheetContext.palette.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: const _AppearanceSheet(),
    ),
  );
  return action == _AppearanceAction.typography;
}

enum _AppearanceAction { typography }

class _AppearanceSheet extends StatelessWidget {
  const _AppearanceSheet();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final SettingsController settings = context.settings;
    const List<(ThemeMode, IconData, String)> modes =
        <(ThemeMode, IconData, String)>[
      (ThemeMode.light, Icons.light_mode_outlined, 'profile.themeLight'),
      (ThemeMode.dark, Icons.dark_mode_outlined, 'profile.themeDark'),
      (ThemeMode.system, Icons.brightness_auto_outlined, 'profile.themeSystem'),
    ];
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const Key('profile.appearanceScroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpace.xl,
          AppSpace.lg,
          AppSpace.xl,
          AppSpace.lg,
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
            const SizedBox(height: AppSpace.lg),
            Text(
              context.t('profile.quick.appearanceMode'),
              style: context.tt.titleSmall,
            ),
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: <Widget>[
                for (final (ThemeMode mode, IconData icon, String key) in modes)
                  ChoiceChip(
                    key: ValueKey<String>(
                      'profile.appearance.mode.${mode.name}',
                    ),
                    avatar: Icon(icon, size: 16),
                    label: Text(context.t(key)),
                    selected: settings.themeMode == mode,
                    onSelected: (_) => settings.setThemeMode(mode),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.xl),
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
            const SizedBox(height: AppSpace.md),
            Divider(height: 1, color: p.lineSoft),
            const SizedBox(height: AppSpace.xs),
            AppListTile(
              key: const Key('profile.appearance.typography'),
              leading: const TypographyGlyph(),
              title: context.t('profile.typography'),
              subtitle: context.t('profile.quick.appearanceTypographyHint'),
              trailing: const Icon(Icons.chevron_right_rounded, size: 20),
              padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
              onTap: () =>
                  Navigator.of(context).pop(_AppearanceAction.typography),
            ),
            const SizedBox(height: AppSpace.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('profile.appearance.done'),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.t('common.done')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 现有三语选择底部面板：点选即写入设置并关闭，界面即时切换。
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
      final AppLanguage current = sheetContext.language;
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const Key('profile.languageScroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                sheetContext.t('profile.quick.language'),
                style: sheetContext.tt.titleSmall,
              ),
              const SizedBox(height: AppSpace.xs),
              for (final AppLanguage lang in AppLanguage.values)
                AppListTile(
                  key: ValueKey<String>(
                    'profile.language.option.${lang.code}',
                  ),
                  title: lang.nativeLabel,
                  subtitle: lang == AppLanguage.zh ? null : lang.zhLabel,
                  trailing: lang == current
                      ? Icon(
                          Icons.check_circle_rounded,
                          size: 20,
                          color: sheetPalette.primary,
                        )
                      : null,
                  showDivider: lang != AppLanguage.values.last,
                  onTap: () {
                    sheetContext.settings.setLanguage(lang);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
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
      return SafeArea(
        child: SingleChildScrollView(
          key: const Key('profile.typographyScroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.md,
          ),
          child: TypographySettingsPanel(
            onDone: () => Navigator.of(ctx).pop(),
          ),
        ),
      );
    },
  );
}

enum _MoreAction { language, goal, update }

/// 极窄 / 大字号下的「更多」面板：收纳语言、学习目标与更新状态。
Future<_MoreAction?> showMoreShortcutsSheet(
  BuildContext context, {
  required String updateSubtitle,
}) {
  final AppPalette p = context.palette;
  return showModalBottomSheet<_MoreAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (BuildContext sheetContext) {
      final AppPalette sheetPalette = sheetContext.palette;
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const Key('profile.quick.moreScroll'),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                sheetContext.t('profile.quick.more'),
                style: sheetContext.tt.titleSmall,
              ),
              const SizedBox(height: AppSpace.xs),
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
                showDivider: true,
                onTap: () =>
                    Navigator.of(sheetContext).pop(_MoreAction.language),
              ),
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
                showDivider: true,
                onTap: () => Navigator.of(sheetContext).pop(_MoreAction.goal),
              ),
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
                onTap: () => Navigator.of(sheetContext).pop(_MoreAction.update),
              ),
            ],
          ),
        ),
      );
    },
  );
}
