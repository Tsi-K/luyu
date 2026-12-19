import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/app_language.dart';
import '../../core/level_guide.dart';
import '../../core/router.dart';
import '../../data/mock_data.dart';
import '../../content/content_models.dart';
import '../../content/guide_photo.dart';
import '../../content/scene_photo.dart';
import '../../content/content_scope.dart';
import '../academy/academy_controller.dart';
import '../academy/academy_models.dart';
import '../shell/app_shell_navigation.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/placeholders.dart';
import '../../design/widgets/section_header.dart';
import 'learning_route.dart';

/// 首页：先给一句能马上用的中文，再沿着「学 → 练 → 用」的路线往下走。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const List<String> _weekdays = <String>[
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
  ];

  String _greeting(BuildContext context) {
    final String? name = context.account.account?.name.trim();
    return name == null || name.isEmpty ? '你好' : '你好，$name';
  }

  _TodayLine? _pickTodayLine(
    ContentBundle content,
    LearningController learning,
    String roleId,
  ) {
    final List<ExpressionGroup> groups = content.expressions.groups
        .toList(growable: false)
      ..sort((ExpressionGroup a, ExpressionGroup b) => a.order - b.order);
    final List<ExpressionGroup> ordered = <ExpressionGroup>[
      ...groups.where((ExpressionGroup g) => g.roleId == roleId),
      ...groups.where((ExpressionGroup g) =>
          g.roleId == null &&
          _preferredGroupsForRole(roleId).contains(_groupKey(g.id))),
      ...groups.where((ExpressionGroup g) =>
          g.roleId != null && g.roleId != roleId ||
          g.roleId == null &&
              !_preferredGroupsForRole(roleId).contains(_groupKey(g.id))),
    ];
    _TodayLine? first;
    for (final ExpressionGroup group in ordered) {
      final List<ContentItem> items = group.items.toList(growable: false)
        ..sort((ContentItem a, ContentItem b) => a.order - b.order);
      for (final ContentItem item in items) {
        first ??= _TodayLine(item: item, groupTitle: group.title.zh);
        if (!learning.isItemDone(item.id)) {
          return _TodayLine(item: item, groupTitle: group.title.zh);
        }
      }
    }
    return first;
  }

  /// 内容里的组 id 带 `exp.` 前缀，偏好表里只写语义名。
  String _groupKey(String id) => id.startsWith('exp.') ? id.substring(4) : id;

  /// 岗位相关的表达组排在前面，但不是只给这几组——其余照常往后排。
  List<String> _preferredGroupsForRole(String roleId) {
    switch (roleId) {
      case 'guide':
      case 'interpreter':
        return <String>['tour', 'dining', 'shopping'];
      case 'frontdesk':
      case 'housekeeping':
      case 'homestay':
        return <String>['checkin', 'room', 'emergency'];
      case 'fnb':
        return <String>['dining', 'service'];
      case 'retail':
        return <String>['shopping', 'service'];
      default:
        return const <String>[];
    }
  }

  List<String> _preferredTopicsForRole(String roleId) {
    switch (roleId) {
      case 'guide':
      case 'interpreter':
        return <String>['pickup', 'taxi', 'directions', 'dining', 'shopping'];
      case 'frontdesk':
      case 'homestay':
        return <String>['checkin', 'room', 'payment', 'time'];
      case 'housekeeping':
        return <String>['room', 'clinic', 'time', 'payment'];
      case 'fnb':
        return <String>['dining', 'food', 'shopping'];
      case 'retail':
        return <String>['shopping', 'payment', 'time', 'food'];
      default:
        return const <String>[];
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final LearningController learning = context.learning;
    final ContentBundle content = ContentScope.of(context).bundle;

    final GuideScript resumeScript = content.guide.scripts.first;
    final String roleId =
        context.account.account?.roleId.trim().isNotEmpty == true
            ? context.account.account!.roleId.trim()
            : context.settings.onboardingRoleId;
    final String roleName =
        MockData.roleById(roleId)?.name.of(context.language) ?? roleId;
    final List<ExpressionGroup> roleGroups = content.expressions.groups
        .where((ExpressionGroup g) => g.roleId == roleId)
        .toList(growable: false)
      ..sort((ExpressionGroup a, ExpressionGroup b) => a.order - b.order);
    final List<ContentItem> roleItems = <ContentItem>[
      for (final ExpressionGroup g in roleGroups)
        ...g.items.toList(growable: false)
          ..sort((ContentItem a, ContentItem b) => a.order - b.order),
    ];
    final int roleDone =
        roleItems.where((ContentItem it) => learning.isItemDone(it.id)).length;
    final _TodayLine? todayLine = _pickTodayLine(content, learning, roleId);
    final List<DialogueScene> recommended =
        content.dialogue.scenes.toList(growable: false)
          ..sort((DialogueScene a, DialogueScene b) {
            final List<String> preferred = _preferredTopicsForRole(roleId);
            final int ai = preferred.indexOf(a.topic);
            final int bi = preferred.indexOf(b.topic);
            final int ar = ai < 0 ? preferred.length : ai;
            final int br = bi < 0 ? preferred.length : bi;
            return ar != br ? ar - br : a.order - b.order;
          });
    final List<DialogueScene> recommendedScenes =
        recommended.take(6).toList(growable: false);
    final int doneScenes = content.dialogue.scenes
        .where((DialogueScene s) => learning.isItemDone(s.id))
        .length;

    final DateTime now = DateTime.now();
    final String dateLine =
        '${_weekdays[now.weekday - 1]} · ${now.month} 月 ${now.day} 日';

    final Widget header = Row(
      children: <Widget>[
        const BrandMark(size: 34),
        const SizedBox(width: AppSpace.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                context.t('app.name'),
                style: context.tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.t('app.subtitle'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Tooltip(
          message: context.t('nav.profile'),
          child: _TapPulse(
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey<String>('home.avatar'),
                customBorder: const CircleBorder(),
                focusColor: Colors.transparent,
                hoverColor: fade(p.primary, 0.12),
                splashColor: fade(p.primary, 0.18),
                highlightColor: fade(p.primary, 0.10),
                onTap: () {
                  // 首页头像就是「我的」入口：直接切到主框架第 4 个标签，
                  // 由侧栏 / 底栏承载返回，不再额外推一层没有导航上下文的页面。
                  final ShellNavigationController? navigation =
                      ShellNavigationScope.maybeOf(context);
                  if (navigation != null) {
                    navigation.select(3);
                  } else {
                    Routes.openProfile(context);
                  }
                },
                child: AvatarMark(
                  initials: context.account.account?.name.characters
                          .take(2)
                          .toString() ??
                      '旅',
                  size: 44,
                  toneIndex: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    final Widget greetingBlock = _GreetingBlock(
      dateLine: dateLine,
      greeting: _greeting(context),
      streakDays: learning.streakDays,
    );
    final Widget? todayBlock = todayLine == null
        ? null
        : _TodayHeroCard(
            item: todayLine.item,
            groupTitle: todayLine.groupTitle,
          );
    final Widget resume = _ResumeCard(script: resumeScript);
    final Widget shiftSection = _AcademyHomeCard(roleName: roleName);
    final Widget roleSection = _RolePhrasesCard(
      roleId: roleId,
      roleName: roleName,
      items: roleItems.take(2).toList(growable: false),
      total: roleItems.length,
      done: roleDone,
    );
    final Widget routeSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          kicker: context.t('home.route.kicker'),
          title: context.t('home.route.title'),
          subtitle: context.t('home.route.lead'),
        ),
        const LearningRoute(),
      ],
    );
    final Widget practiceSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          title: context.t('practice.section'),
          subtitle: '${learning.practisedCount} 条练过',
        ),
        AppCard(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.xs,
            AppSpace.lg,
            AppSpace.xs,
          ),
          child: Column(
            children: <Widget>[
              AppListTile(
                title: context.t('practice.randomQa'),
                subtitle: context.t('practice.randomQaHint'),
                padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                showDivider: true,
                leading: GuideThumb(id: 'gd.merdeka', size: 44, radius: 12),
                trailing: Text(
                  '${content.oral.byType('randomQa').length} 题',
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
                onTap: () => Routes.openRandomQa(context),
              ),
              AppListTile(
                title: context.t('practice.guide'),
                subtitle: context.t('practice.guideHint'),
                padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                showDivider: true,
                leading: GuideThumb(id: 'gd.klcc', size: 44, radius: 12),
                trailing: Text(
                  '${content.oral.byType('guidePractice').length} 篇',
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
                onTap: () => Routes.openGuidePractice(context),
              ),
              AppListTile(
                title: context.t('practice.itinerary'),
                subtitle: context.t('practice.itineraryHint'),
                padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                leading: GuideThumb(id: 'gd.tanjungaru', size: 44, radius: 12),
                trailing: Text(
                  '${content.oral.byType('itinerary').length} 份',
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
                onTap: () => Routes.openItinerary(context),
              ),
            ],
          ),
        ),
      ],
    );
    final Widget recommendSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          title: context.t('home.recommend'),
          subtitle: context.t('board.dialogue.kicker'),
          actionLabel: context.t('home.sceneCourses'),
          onAction: () => Routes.openCourses(context),
        ),
        SizedBox(
          height: 214,
          child: ListView.separated(
            key: const ValueKey<String>('home.recommendList'),
            scrollDirection: Axis.horizontal,
            // 推荐卡是横向滚动条，只能在自己的视口内裁切；此前 Clip.none 会
            // 让卡片越过所在栏 / 页面边界，压到相邻内容上。
            clipBehavior: Clip.hardEdge,
            padding: const EdgeInsets.only(right: AppSpace.xs),
            itemCount: recommendedScenes.length,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: AppSpace.md),
            itemBuilder: (BuildContext context, int index) =>
                _DialogueMiniCard(scene: recommendedScenes[index]),
          ),
        ),
      ],
    );
    final Widget metricsSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          title: context.t('home.todayTask'),
          kicker: context.t('common.today'),
          subtitle: context.t('home.localOnly'),
        ),
        AppCard(
          tone: AppCardTone.muted,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.lg,
            AppSpace.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: MetricBlock(
                      value: '${learning.todayMinutes}',
                      unit: '/ ${context.settings.dailyGoalMinutes}',
                      label: context.t('home.todayMinutes'),
                      color: p.primary,
                    ),
                  ),
                  _MetricDivider(color: p.line),
                  Expanded(
                    child: MetricBlock(
                      value: '${learning.weeklyMinutes}',
                      unit: context.t('common.minutes'),
                      label: context.t('home.weekGoal'),
                      color: p.primary,
                    ),
                  ),
                  _MetricDivider(color: p.line),
                  Expanded(
                    child: MetricBlock(
                      value: '$doneScenes',
                      unit: '/ ${content.dialogue.scenes.length}',
                      label: context.t('progress.scenesDone'),
                      color: p.clay,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                context.t('home.recordHint'),
                style: context.tt.labelSmall?.copyWith(
                  color: p.inkMuted,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: AppScrollView(
          maxWidth: AppLayout.homeMaxWidth,
          children: <Widget>[
            header,
            const SizedBox(height: AppSpace.xl),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                if (constraints.maxWidth < 900) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      greetingBlock,
                      const SizedBox(height: AppSpace.lg),
                      if (todayBlock != null) ...<Widget>[
                        todayBlock,
                        const SizedBox(height: AppSpace.section),
                      ],
                      shiftSection,
                      const SizedBox(height: AppSpace.section),
                      resume,
                      const SizedBox(height: AppSpace.section),
                      roleSection,
                      const SizedBox(height: AppSpace.section),
                      routeSection,
                      const SizedBox(height: AppSpace.section),
                      practiceSection,
                      const SizedBox(height: AppSpace.section),
                      recommendSection,
                      const SizedBox(height: AppSpace.section),
                      metricsSection,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      flex: 58,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          greetingBlock,
                          const SizedBox(height: AppSpace.lg),
                          if (todayBlock != null) ...<Widget>[
                            todayBlock,
                            const SizedBox(height: AppSpace.section),
                          ],
                          shiftSection,
                          const SizedBox(height: AppSpace.section),
                          resume,
                          const SizedBox(height: AppSpace.section),
                          routeSection,
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.x3l),
                    Expanded(
                      flex: 42,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          roleSection,
                          const SizedBox(height: AppSpace.section),
                          metricsSection,
                          const SizedBox(height: AppSpace.section),
                          practiceSection,
                          const SizedBox(height: AppSpace.section),
                          recommendSection,
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpace.x2l),
            const _HomeFooter(),
          ],
        ),
      ),
    );
  }
}

class _TodayLine {
  const _TodayLine({required this.item, required this.groupTitle});

  final ContentItem item;
  final String groupTitle;
}

/// 岗位短句卡：只露出当前岗位最靠前的两句，点标题或句子分别进入列表/详情。
class _RolePhrasesCard extends StatelessWidget {
  const _RolePhrasesCard({
    required this.roleId,
    required this.roleName,
    required this.items,
    required this.total,
    required this.done,
  });

  final String roleId;
  final String roleName;
  final List<ContentItem> items;
  final int total;
  final int done;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          kicker: context.t('home.rolePhrases.kicker'),
          title: context.tn(
            'home.rolePhrases.title',
            <String, String>{'role': roleName},
          ),
          subtitle: context.t('home.rolePhrases.lead'),
          actionLabel: context.t('home.rolePhrases.action'),
          onAction: () => Routes.openRolePhrases(context, roleId: roleId),
        ),
        const SizedBox(height: AppSpace.sm),
        AppCard(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.md,
            AppSpace.lg,
            AppSpace.sm,
          ),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < items.length; i++)
                AppListTile(
                  leading: AppTileGlyph(
                    icon: i == 0
                        ? Icons.record_voice_over_outlined
                        : Icons.volume_up_outlined,
                    size: 40,
                  ),
                  title: items[i].text.zh,
                  subtitle: items[i].text.pinyin.isEmpty
                      ? null
                      : items[i].text.pinyin,
                  trailing: AppTag(
                    label: levelShort(context, items[i].level),
                    dense: true,
                  ),
                  showDivider: i < items.length - 1,
                  onTap: () => Routes.openExpression(context, items[i]),
                ),
              const SizedBox(height: AppSpace.xs),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      context.tn(
                        'rolePhrases.levelDone',
                        <String, String>{'done': '$done', 'total': '$total'},
                      ),
                      style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  TextButton(
                    onPressed: () =>
                        Routes.openRolePhrases(context, roleId: roleId),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(44, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(context.t('rolePhrases.title')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppStroke.hair,
      height: 34,
      margin: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      color: color,
    );
  }
}

class _GreetingBlock extends StatelessWidget {
  const _GreetingBlock({
    required this.dateLine,
    required this.greeting,
    required this.streakDays,
  });

  final String dateLine;
  final String greeting;
  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                dateLine,
                style: context.tt.labelSmall?.copyWith(
                  color: p.inkMuted,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                greeting,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.tt.displayMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: 7),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: p.lineSoft),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.local_fire_department_outlined,
                size: 15,
                color: p.clay,
              ),
              const SizedBox(width: AppSpace.xs),
              Text(
                '${context.t('home.streak')} $streakDays ${context.t('home.days')}',
                style: context.tt.labelSmall?.copyWith(
                  color: p.inkSecondary,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 今日开口一句：深色焦点卡，挑一句还没学过的表达，直接从「听」进入跟读。
class _TodayHeroCard extends StatefulWidget {
  const _TodayHeroCard({required this.item, required this.groupTitle});

  final ContentItem item;
  final String groupTitle;

  @override
  State<_TodayHeroCard> createState() => _TodayHeroCardState();
}

class _TodayHeroCardState extends State<_TodayHeroCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ContentItem item = widget.item;
    final String groupTitle = widget.groupTitle;
    final AppPalette p = context.palette;
    final Color fg = p.isDark ? p.ink : p.onPrimary;
    final Color top = p.isDark ? p.primarySoft : p.primary;
    final Color bottom = p.isDark ? p.surfaceMuted : p.primaryPressed;
    final String aux = switch (context.language) {
      AppLanguage.zh => item.text.en.isNotEmpty ? item.text.en : item.text.ms,
      AppLanguage.en => item.text.en.isNotEmpty ? item.text.en : item.text.ms,
      AppLanguage.ms => item.text.ms.isNotEmpty ? item.text.ms : item.text.en,
    };
    return Listener(
      onPointerDown: (_) {
        if (!_pressed) {
          setState(() => _pressed = true);
        }
      },
      onPointerUp: (_) {
        if (_pressed) {
          setState(() => _pressed = false);
        }
      },
      onPointerCancel: (_) {
        if (_pressed) {
          setState(() => _pressed = false);
        }
      },
      child: AnimatedScale(
        key: const ValueKey<String>('home.todayCard'),
        scale: _pressed ? 0.992 : (_hovered ? 1.004 : 1.0),
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[top, bottom],
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Routes.openExpression(context, item),
                onHover: (bool value) {
                  if (_hovered != value) {
                    setState(() => _hovered = value);
                  }
                },
                onHighlightChanged: (bool value) {
                  if (_pressed != value) {
                    setState(() => _pressed = value);
                  }
                },
                focusColor: Colors.transparent,
                hoverColor: fade(fg, 0.07),
                splashColor: fade(fg, 0.20),
                highlightColor: fade(fg, 0.10),
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      right: -54,
                      top: -70,
                      child: IgnorePointer(
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: fade(fg, 0.06),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: -36,
                      bottom: -78,
                      child: IgnorePointer(
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: fade(fg, 0.08), width: 1.2),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: -30,
                      child: IgnorePointer(
                        child: Text(
                          '“',
                          style: TextStyle(
                            fontSize: 132,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: fade(fg, 0.10),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.xl,
                        AppSpace.xl,
                        AppSpace.xl,
                        AppSpace.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: fade(fg, 0.14),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.wb_sunny_outlined,
                                      size: 14,
                                      color: p.accent,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      context.t('home.todayLine'),
                                      style: context.tt.labelSmall?.copyWith(
                                        color: fg,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: fade(fg, 0.12),
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 17,
                                  color: fg,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpace.xl),
                          Text(
                            item.text.zh,
                            style: context.tt.displaySmall?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                              letterSpacing: 0.4,
                            ),
                          ),
                          if (item.text.pinyin.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              item.text.pinyin,
                              style: context.tt.bodyMedium?.copyWith(
                                color: fade(fg, 0.72),
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                          if (aux.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              aux,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.tt.bodySmall?.copyWith(
                                color: fade(fg, 0.80),
                                height: 1.55,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpace.xl),
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.graphic_eq_rounded,
                                size: 16,
                                color: fade(fg, 0.72),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  context.t('home.todayLineHint'),
                                  style: context.tt.labelSmall?.copyWith(
                                    color: fade(fg, 0.68),
                                    height: 1.45,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpace.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: fade(fg, 0.12),
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                  border: Border.all(color: fade(fg, 0.16)),
                                ),
                                child: Text(
                                  groupTitle,
                                  style: context.tt.labelSmall?.copyWith(
                                    color: fg,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeFooter extends StatelessWidget {
  const _HomeFooter();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(height: AppStroke.hair, color: p.lineSoft),
        const SizedBox(height: AppSpace.lg),
        Row(
          children: <Widget>[
            const BrandMark(size: 30),
            const SizedBox(width: AppSpace.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.t('app.name'),
                    style: context.tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.t('app.tagline'),
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 继续学习卡片：真实讲解稿封面 + 标题。
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.script});

  final GuideScript script;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool hasImage = guideImagePath(script.id) != null;
    return AppCard(
      padding: EdgeInsets.zero,
      clip: true,
      elevated: true,
      onTap: () => Routes.openGuide(context, script),
      child: SizedBox(
        height: 216,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (hasImage)
              GuidePhoto(id: script.id, height: 216, borderRadius: 0)
            else
              ColoredBox(color: p.primary),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: <double>[0, 0.45, 1],
                  colors: <Color>[
                    Color(0x66000000),
                    Color(0x1A000000),
                    Color(0xCC000000),
                  ],
                ),
              ),
            ),
            Positioned(
              left: AppSpace.md,
              top: AppSpace.md,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.sm + 2,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  context.t('board.guide.kicker'),
                  style: context.tt.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.xl),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          context.t('home.resume'),
                          style: context.tt.labelSmall?.copyWith(
                            color: Colors.white70,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          script.title.zh,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${script.sentences.length} 句 · ${script.city}',
                          style: context.tt.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 横向推荐卡：真实对话场景。
class _DialogueMiniCard extends StatelessWidget {
  const _DialogueMiniCard({required this.scene});

  final DialogueScene scene;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox(
      width: 224,
      child: AppCard(
        padding: EdgeInsets.zero,
        clip: true,
        onTap: () => Routes.openDialogue(context, scene),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              height: 104,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ScenePhoto(
                    topic: scene.topic,
                    width: double.infinity,
                    height: 104,
                    gradient: true,
                  ),
                  Positioned(
                    left: AppSpace.sm,
                    top: AppSpace.sm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        scene.level,
                        style: context.tt.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.sm + 2,
                AppSpace.md,
                AppSpace.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    scene.title.zh,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${scene.exchanges.length} 回合 · ${scene.level}',
                    style:
                        context.tt.bodySmall?.copyWith(color: p.inkSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 首页的「南洋通关 · 阿游伴学」入口：深色票根卡。
/// 整张卡直接进入当前推荐关卡；下方小按钮进入双线通关图（交班台）。
class _AcademyHomeCard extends StatefulWidget {
  const _AcademyHomeCard({required this.roleName});

  final String roleName;

  @override
  State<_AcademyHomeCard> createState() => _AcademyHomeCardState();
}

class _AcademyHomeCardState extends State<_AcademyHomeCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final String roleName = widget.roleName;
    final AppPalette p = context.palette;
    return ListenableBuilder(
      listenable: context.academy,
      builder: (BuildContext context, Widget? child) {
        final AcademyController academy = context.academy;
        final JourneyNode? node = academy.recommendedNode;
        final JourneyStage? stage = academy.nextStage;
        final int due = academy.dueReviewCount();
        final bool light = !p.isDark;
        final Color bg1 = light ? p.ink : p.surfaceRaised;
        final Color bg2 = light
            ? Color.lerp(p.ink, p.primaryPressed, 0.55)!
            : Color.lerp(p.surfaceRaised, p.primary, 0.18)!;
        final Color fg = light ? p.inkInverse : p.ink;
        final String headline =
            node == null ? '把中文，练成现场的本事' : '下一站，${node.title}';
        final String hook = node?.hook.isNotEmpty == true
            ? node!.hook
            : '两条地图线、情景角色扮演、文化桥与错题回炉，阿游陪你一句一句练。';
        final String detail = node == null
            ? '岗位线八关 · 地点线五站 · 零基础也能开始'
            : '${node.subtitle} · ${node.place}';
        final String action = node == null
            ? '从第一关开始'
            : (stage == null
                ? '回访这一关'
                : '${stage.kind.label} · ${stage.title} · 约 2 分钟');
        return Listener(
          onPointerDown: (_) {
            if (!_pressed) {
              setState(() => _pressed = true);
            }
          },
          onPointerUp: (_) {
            if (_pressed) {
              setState(() => _pressed = false);
            }
          },
          onPointerCancel: (_) {
            if (_pressed) {
              setState(() => _pressed = false);
            }
          },
          child: AnimatedScale(
            key: const ValueKey<String>('home.shiftCardScale'),
            scale: _pressed ? 0.992 : (_hovered ? 1.003 : 1.0),
            duration: const Duration(milliseconds: 90),
            curve: Curves.easeOut,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                boxShadow: AppShadow.of(context, level: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                child: Material(
                  color: Colors.transparent,
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[bg1, bg2],
                      ),
                    ),
                    child: InkWell(
                      key: const ValueKey<String>('home.shiftCard'),
                      onTap: () {
                        if (node != null && stage != null) {
                          Routes.openStage(context, node, stage);
                        } else if (node != null) {
                          Routes.openJourneyNode(context, node);
                        } else {
                          Routes.openAcademy(context);
                        }
                      },
                      onHover: (bool value) {
                        if (_hovered != value) {
                          setState(() => _hovered = value);
                        }
                      },
                      onHighlightChanged: (bool value) {
                        if (_pressed != value) {
                          setState(() => _pressed = value);
                        }
                      },
                      focusColor: Colors.transparent,
                      hoverColor: fade(fg, 0.06),
                      splashColor: fade(fg, 0.18),
                      highlightColor: fade(fg, 0.09),
                      child: Stack(
                        children: <Widget>[
                          Positioned(
                            right: -34,
                            top: -44,
                            child: Container(
                              width: 170,
                              height: 170,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: fade(fg, 0.09),
                                  width: 24,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(AppSpace.xl),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Wrap(
                                  spacing: AppSpace.sm,
                                  runSpacing: AppSpace.xs,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: fade(p.accent, 0.22),
                                        borderRadius: BorderRadius.circular(
                                            AppRadius.pill),
                                        border: Border.all(
                                            color: fade(p.accent, 0.45)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(Icons.explore_rounded,
                                              size: 14, color: p.accent),
                                          const SizedBox(width: 4),
                                          Text(
                                            '南洋通关 · 阿游伴学',
                                            style:
                                                context.tt.labelSmall?.copyWith(
                                              color: p.accent,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '连续 ${academy.streakDays} 天 · ${academy.totalStars}★ · $roleName',
                                      style: context.tt.labelSmall?.copyWith(
                                        color: fade(fg, 0.78),
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpace.lg),
                                Text(
                                  headline,
                                  style: context.tt.displaySmall?.copyWith(
                                    color: fg,
                                    fontWeight: FontWeight.w600,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: AppSpace.sm),
                                Text(
                                  hook,
                                  style: context.tt.bodyLarge?.copyWith(
                                    color: fade(fg, 0.9),
                                    height: 1.6,
                                  ),
                                ),
                                const SizedBox(height: AppSpace.sm),
                                Text(
                                  detail,
                                  style: context.tt.bodySmall?.copyWith(
                                    color: fade(fg, 0.72),
                                    height: 1.6,
                                  ),
                                ),
                                const SizedBox(height: AppSpace.lg),
                                Row(
                                  children: <Widget>[
                                    Icon(
                                      stage == null
                                          ? Icons.auto_awesome_rounded
                                          : Icons.play_circle_outline_rounded,
                                      size: 18,
                                      color: fade(fg, 0.8),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        action,
                                        style: context.tt.labelMedium?.copyWith(
                                          color: fade(fg, 0.86),
                                          fontWeight: FontWeight.w500,
                                          height: 1.45,
                                        ),
                                      ),
                                    ),
                                    if (due > 0) ...<Widget>[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: fade(p.accent, 0.2),
                                          borderRadius: BorderRadius.circular(
                                              AppRadius.pill),
                                        ),
                                        child: Text(
                                          '到期回炉 $due 题',
                                          style:
                                              context.tt.labelSmall?.copyWith(
                                            color: p.accent,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpace.sm),
                                    ],
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: fade(p.accent, 0.95),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 19,
                                        color: p.onAccent,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpace.md),
                                Wrap(
                                  spacing: AppSpace.sm,
                                  runSpacing: AppSpace.sm,
                                  children: <Widget>[
                                    _homeChip(
                                      context,
                                      fg,
                                      Icons.grid_view_rounded,
                                      '打开双线通关图 · 八岗五站',
                                      key: const ValueKey<String>(
                                          'home.shiftDeskLink'),
                                      onTap: () =>
                                          Routes.openShiftDesk(context),
                                    ),
                                    _homeChip(
                                      context,
                                      fg,
                                      Icons.auto_graph_rounded,
                                      '学习总览与错题本',
                                      key: const ValueKey<String>(
                                          'home.academyOverview'),
                                      onTap: () => Routes.openAcademy(context),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _homeChip(
    BuildContext context,
    Color fg,
    IconData icon,
    String label, {
    required Key key,
    required VoidCallback onTap,
  }) {
    return _TapPulse(
      child: Semantics(
        button: true,
        label: label,
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              color: fade(fg, 0.08),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: fade(fg, 0.2)),
            ),
            child: InkWell(
              key: key,
              onTap: onTap,
              customBorder: const StadiumBorder(),
              focusColor: Colors.transparent,
              hoverColor: fade(fg, 0.10),
              splashColor: fade(fg, 0.20),
              highlightColor: fade(fg, 0.12),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(icon, size: 14, color: fade(fg, 0.9)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        style: context.tt.labelSmall?.copyWith(
                          color: fade(fg, 0.9),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded,
                        size: 16, color: fade(fg, 0.85)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 给按钮类点击区加一层即时的按压缩放：不依赖长按判定，鼠标 / 手指按下
/// 的同一帧就能看到反馈；内部仍由 InkWell 负责涟漪与动作。
class _TapPulse extends StatefulWidget {
  const _TapPulse({required this.child});

  final Widget child;

  @override
  State<_TapPulse> createState() => _TapPulseState();
}

class _TapPulseState extends State<_TapPulse> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
