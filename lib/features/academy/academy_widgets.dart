import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/tab_scroll_registry.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_hover_scale.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/fizz_decor.dart';
import 'academy_models.dart';

/// 新模块的轻量三语选择：学习内容保持中文，界面提示可按语言切换。
String academyText(BuildContext context, String zh, {String? en, String? ms}) {
  final AppLanguage lang = context.language;
  if (lang == AppLanguage.en) return en ?? zh;
  if (lang == AppLanguage.ms) return ms ?? en ?? zh;
  return zh;
}

Color academyAccent(AppPalette p, int index) {
  const List<int> order = <int>[0, 2, 1, 3, 4];
  final int pick = order[index % order.length];
  switch (pick) {
    case 0:
      return p.primary;
    case 1:
      return p.clay;
    case 2:
      return p.accent;
    case 3:
      return p.success;
    default:
      return p.warning;
  }
}

IconData journeyIcon(String key) {
  switch (key) {
    case 'flight':
      return Icons.flight_takeoff_rounded;
    case 'hotel':
      return Icons.hotel_rounded;
    case 'dining':
      return Icons.restaurant_rounded;
    case 'guide':
      return Icons.tour_rounded;
    case 'shopping':
      return Icons.shopping_bag_rounded;
    case 'transport':
      return Icons.directions_car_rounded;
    case 'complaint':
      return Icons.record_voice_over_rounded;
    case 'emergency':
      return Icons.health_and_safety_rounded;
    case 'city':
      return Icons.location_city_rounded;
    case 'art':
      return Icons.palette_rounded;
    case 'heritage':
      return Icons.account_balance_rounded;
    case 'island':
      return Icons.beach_access_rounded;
    case 'forest':
      return Icons.forest_rounded;
    case 'abc':
      return Icons.abc_rounded;
    case 'tone':
      return Icons.graphic_eq_rounded;
    case 'wave':
      return Icons.waving_hand_rounded;
    case 'number':
      return Icons.pin_rounded;
    case 'person':
      return Icons.emoji_people_rounded;
    case 'service':
      return Icons.support_agent_rounded;
    default:
      return Icons.explore_rounded;
  }
}

IconData stageKindIcon(JourneyStageKind kind) {
  switch (kind) {
    case JourneyStageKind.listening:
      return Icons.hearing_rounded;
    case JourneyStageKind.vocab:
      return Icons.hub_rounded;
    case JourneyStageKind.sentence:
      return Icons.extension_rounded;
    case JourneyStageKind.dialogue:
      return Icons.forum_rounded;
    case JourneyStageKind.speaking:
      return Icons.mic_rounded;
    case JourneyStageKind.boss:
      return Icons.emoji_events_rounded;
  }
}

/// 星星条：已获得的星星用实心，未获得用描边。
class StarRow extends StatelessWidget {
  const StarRow({
    super.key,
    required this.stars,
    this.max = 3,
    this.size = 16,
    this.color,
  });

  final int stars;
  final int max;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color c = color ?? context.palette.accent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < max; i++)
          Padding(
            padding: const EdgeInsets.only(right: 1),
            child: Icon(
              i < stars ? Icons.star_rounded : Icons.star_border_rounded,
              size: size,
              color: i < stars ? c : context.palette.inkMuted,
            ),
          ),
      ],
    );
  }
}

/// 带色块底的主图标。
class AcademyIconBadge extends StatelessWidget {
  const AcademyIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 48,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fade(color, context.palette.isDark ? 0.22 : 0.13),
        borderRadius: BorderRadius.circular(size * 0.30),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

class AcademyPanel extends StatelessWidget {
  const AcademyPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.tone = AppCardTone.surface,
    this.onTap,
    this.keyValue,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final AppCardTone tone;
  final VoidCallback? onTap;
  final String? keyValue;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final AppDensity density = AppDensity.of(context);
    final EdgeInsetsGeometry effectivePadding =
        padding == const EdgeInsets.all(AppSpace.lg)
            ? EdgeInsets.all(density.cardPaddingTight)
            : padding;
    final Widget card = AppCard(
      onTap: onTap,
      tone: tone,
      padding: effectivePadding,
      margin: margin,
      child: child,
    );
    if (keyValue == null) {
      return card;
    }
    return KeyedSubtree(key: ValueKey<String>(keyValue!), child: card);
  }
}

/// 选项卡片：支持选中/正确/错误状态。
class AcademyOptionCard extends StatelessWidget {
  const AcademyOptionCard({
    super.key,
    required this.label,
    this.state = _OptionState.idle,
    this.onTap,
    this.leading,
    this.trailing,
    this.dense = false,
  });

  final String label;
  final _OptionState state;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    Color bg = p.surface;
    Color border = p.line;
    Color fg = p.ink;
    IconData? icon;
    Color? iconColor;
    switch (state) {
      case _OptionState.idle:
        break;
      case _OptionState.selected:
        bg = p.primarySoft;
        border = p.primary;
        icon = Icons.radio_button_checked_rounded;
        iconColor = p.primary;
        break;
      case _OptionState.correct:
        bg = fade(p.success, p.isDark ? 0.18 : 0.10);
        border = p.success;
        icon = Icons.check_circle_rounded;
        iconColor = p.success;
        break;
      case _OptionState.wrong:
        bg = fade(p.danger, p.isDark ? 0.18 : 0.08);
        border = p.danger;
        icon = Icons.cancel_rounded;
        iconColor = p.danger;
        break;
      case _OptionState.dimmed:
        fg = p.inkMuted;
        bg = p.surfaceMuted;
        border = Colors.transparent;
        break;
    }
    return Padding(
      padding: EdgeInsets.only(bottom: dense ? AppSpace.sm : AppSpace.md),
      child: AppHoverScale(
        enabled: onTap != null,
        hoverScale: 1.008,
        pressedScale: 0.994,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            focusColor: Colors.transparent,
            hoverColor: fade(p.primary, 0.04),
            splashColor: fade(p.primary, 0.08),
            highlightColor: fade(p.primary, 0.05),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
                vertical: dense ? AppSpace.md : AppSpace.lg,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: border, width: AppStroke.thick),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  if (leading != null) ...<Widget>[
                    leading!,
                    const SizedBox(width: AppSpace.md),
                  ],
                  Expanded(
                    child: Text(
                      label,
                      style: context.tt.bodyMedium?.copyWith(
                        color: fg,
                        height: 1.55,
                        fontWeight: state == _OptionState.selected ||
                                state == _OptionState.correct
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (trailing != null) ...<Widget>[
                    const SizedBox(width: AppSpace.sm),
                    trailing!,
                  ],
                  if (icon != null) ...<Widget>[
                    const SizedBox(width: AppSpace.sm),
                    Icon(icon, color: iconColor, size: 22),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _OptionState { idle, selected, correct, wrong, dimmed }

/// 供其它文件引用（枚举本身不导出）。
OptionLook optionLook({bool? selected, bool? correct}) {
  if (correct == true) return OptionLook.correct;
  if (correct == false) return OptionLook.wrong;
  if (selected == true) return OptionLook.selected;
  return OptionLook.idle;
}

enum OptionLook { idle, selected, correct, wrong, dimmed }

AcademyOptionCard academyOption({
  Key? key,
  required String label,
  required OptionLook look,
  VoidCallback? onTap,
  Widget? leading,
  Widget? trailing,
  bool dense = false,
}) {
  _OptionState state;
  switch (look) {
    case OptionLook.selected:
      state = _OptionState.selected;
      break;
    case OptionLook.correct:
      state = _OptionState.correct;
      break;
    case OptionLook.wrong:
      state = _OptionState.wrong;
      break;
    case OptionLook.dimmed:
      state = _OptionState.dimmed;
      break;
    case OptionLook.idle:
      state = _OptionState.idle;
      break;
  }
  return AcademyOptionCard(
    key: key,
    label: label,
    state: state,
    onTap: onTap,
    leading: leading,
    trailing: trailing,
    dense: dense,
  );
}

class AcademyTag extends StatelessWidget {
  const AcademyTag(
    this.label, {
    super.key,
    this.tone = AppTagTone.primary,
    this.icon,
    this.dense = true,
  });
  final String label;
  final AppTagTone tone;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) =>
      AppTag(label: label, tone: tone, dense: dense, icon: icon);
}

/// 顶部返回栏 + 可滚动正文的页面壳。
class AcademyPageScaffold extends StatefulWidget {
  const AcademyPageScaffold({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.eyebrow,
    this.actions = const <Widget>[],
    this.maxWidth = AppLayout.contentMaxWidth,
    this.bottomBar,
    this.embedded = false,
    this.tourTab,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final List<Widget> actions;
  final List<Widget> children;
  final double maxWidth;
  final Widget? bottomBar;

  /// 作为主框架的一级页时为 true：不显示返回键，标题与正文左边界对齐。
  final bool embedded;

  /// 作为主导航一级页时传入标签序号，供新手导览在深滚动后找回目标。
  final int? tourTab;

  @override
  State<AcademyPageScaffold> createState() => _AcademyPageScaffoldState();
}

class _AcademyPageScaffoldState extends State<AcademyPageScaffold> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    final int? tab = widget.tourTab;
    if (tab != null) {
      TabScrollRegistry.register(tab, _scrollController);
    }
  }

  @override
  void didUpdateWidget(covariant AcademyPageScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tourTab != oldWidget.tourTab) {
      final int? oldTab = oldWidget.tourTab;
      if (oldTab != null) {
        TabScrollRegistry.unregister(oldTab, _scrollController);
      }
      final int? newTab = widget.tourTab;
      if (newTab != null) {
        TabScrollRegistry.register(newTab, _scrollController);
      }
    }
  }

  @override
  void dispose() {
    final int? tab = widget.tourTab;
    if (tab != null) {
      TabScrollRegistry.unregister(tab, _scrollController);
    }
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String title = widget.title;
    final String? subtitle = widget.subtitle;
    final String? eyebrow = widget.eyebrow;
    final List<Widget> actions = widget.actions;
    final List<Widget> children = widget.children;
    final double maxWidth = widget.maxWidth;
    final Widget? bottomBar = widget.bottomBar;
    final bool embedded = widget.embedded;
    final AppDensity density = AppDensity.of(context);
    return AppCompactScope(
      child: Scaffold(
      backgroundColor: p.canvas,
      bottomNavigationBar: bottomBar,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AppBarLite(
              title: title,
              subtitle: subtitle,
              eyebrow: eyebrow,
              actions: actions,
              maxWidth: maxWidth,
              showBack: !embedded,
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  if (p.isFizz) const FizzBackdrop(),
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: ListView(
                        controller: _scrollController,
                        padding: EdgeInsets.fromLTRB(
                          density.pagePadding,
                          density.compact ? AppSpace.sm : AppSpace.md,
                          density.pagePadding,
                          AppLayout.assistantDockClearance,
                        ),
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        children: children,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class AppBarLite extends StatelessWidget {
  const AppBarLite({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.actions = const <Widget>[],
    this.maxWidth = AppLayout.contentMaxWidth,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final List<Widget> actions;
  final double maxWidth;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.canvas,
        border: p.isFizz ? null : Border(bottom: BorderSide(color: p.lineSoft)),
      ),
      child: Stack(
        children: <Widget>[
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  showBack ? AppSpace.sm : density.pagePadding,
                  density.compact ? AppSpace.xs : AppSpace.sm,
                  density.pagePadding,
                  density.compact ? AppSpace.xs : AppSpace.sm,
                ),
                child: Row(
                  children: <Widget>[
                    if (showBack) ...<Widget>[
                      IconButton(
                        tooltip: context.t('common.backButton'),
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(Icons.arrow_back_rounded, color: p.ink),
                      ),
                      const SizedBox(width: 2),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (eyebrow != null)
                            Text(
                              eyebrow!.toUpperCase(),
                              style: AppType.eyebrow(p),
                            ),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.tt.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.tt.bodySmall
                                  ?.copyWith(color: p.inkMuted),
                            ),
                        ],
                      ),
                    ),
                    ...actions,
                  ],
                ),
              ),
            ),
          ),
          if (p.isFizz)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FizzGradientBar(),
            ),
        ],
      ),
    );
  }
}

class InfoNote extends StatelessWidget {
  const InfoNote({
    super.key,
    required this.text,
    this.icon = Icons.tips_and_updates_outlined,
    this.color,
  });

  final String text;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color c = color ?? p.primary;
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: fade(c, p.isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: fade(c, 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: c),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              text,
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 结果反馈卡（正确/需要再试）。
class FeedbackCard extends StatelessWidget {
  const FeedbackCard({
    super.key,
    required this.correct,
    required this.title,
    required this.message,
    this.explanation = '',
  });

  final bool correct;
  final String title;
  final String message;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color c = correct ? p.success : p.danger;
    return Container(
      key: ValueKey<String>(correct ? 'feedback.correct' : 'feedback.wrong'),
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: fade(c, p.isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: fade(c, 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                correct ? Icons.check_circle_rounded : Icons.refresh_rounded,
                color: c,
                size: 20,
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  title,
                  style: context.tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: c,
                  ),
                ),
              ),
            ],
          ),
          if (message.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.sm),
            Text(
              message,
              style: context.tt.bodyMedium?.copyWith(height: 1.65),
            ),
          ],
          if (explanation.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.sm),
            Text(
              explanation,
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.65,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
