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
    final List<ExpressionGroup> groups =
        content.expressions.groups.toList(growable: false)
          ..sort((ExpressionGroup a, ExpressionGroup b) => a.order - b.order);
    final List<ExpressionGroup> ordered = <ExpressionGroup>[
      ...groups.where((ExpressionGroup g) => g.roleId == roleId),
      ...groups.where((ExpressionGroup g) =>
          g.roleId == null &&
          _preferredGroupsForRole(roleId).contains(_groupKey(g.id))),
      ...groups.where(
          (ExpressionGroup g) =>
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
  String _groupKey(String id) =>
      id.startsWith('exp.') ? id.substring(4) : id;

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
    final int roleDone = roleItems
        .where((ContentItem it) => learning.isItemDone(it.id))
        .length;
    final _TodayLine? todayLine =
        _pickTodayLine(content, learning, roleId);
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

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: AppScrollView(
          children: <Widget>[
            // --- 品牌刊头 -------------------------------------------------
            Row(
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
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                GestureDetector(
                  onTap: () => Routes.openProfile(context),
                  child: AvatarMark(
                    initials: context.account.account?.name.characters
                            .take(2)
                            .toString() ??
                        '旅',
                    size: 44,
                    toneIndex: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xl),

            // --- 问候 -----------------------------------------------------
            Text(
              dateLine,
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              _greeting(context),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.tt.headlineLarge?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.15,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Row(
              children: <Widget>[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: p.clay,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Text(
                  '${context.t('home.streak')} '
                  '${learning.streakDays} ${context.t('home.days')}',
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.lg),

            // --- 继续上次的课 ---------------------------------------------
            _ResumeCard(script: resumeScript),
            const SizedBox(height: AppSpace.xl + 4),

            // --- 今日开口一句 ---------------------------------------------
            if (todayLine != null) ...<Widget>[
              _TodayLineCard(
                item: todayLine.item,
                groupTitle: todayLine.groupTitle,
              ),
              const SizedBox(height: AppSpace.section),
            ],

            // --- 岗位短句 -------------------------------------------------
            _RolePhrasesCard(
              roleId: roleId,
              roleName: roleName,
              items: roleItems.take(2).toList(growable: false),
              total: roleItems.length,
              done: roleDone,
            ),
            const SizedBox(height: AppSpace.section),

            // --- 学习路线 -------------------------------------------------
            SectionHeader(
              kicker: context.t('home.route.kicker'),
              title: context.t('home.route.title'),
              subtitle: context.t('home.route.lead'),
            ),
            const LearningRoute(),
            const SizedBox(height: AppSpace.section),

            // --- 口语训练台 -----------------------------------------------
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
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpace.md,
                    ),
                    showDivider: true,
                    leading: GuideThumb(id: 'gd.merdeka', size: 44, radius: 12),
                    trailing: Text(
                      '${content.oral.byType('randomQa').length} 题',
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                    onTap: () => Routes.openRandomQa(context),
                  ),
                  AppListTile(
                    title: context.t('practice.guide'),
                    subtitle: context.t('practice.guideHint'),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpace.md,
                    ),
                    showDivider: true,
                    leading: GuideThumb(id: 'gd.klcc', size: 44, radius: 12),
                    trailing: Text(
                      '${content.oral.byType('guidePractice').length} 篇',
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                    onTap: () => Routes.openGuidePractice(context),
                  ),
                  AppListTile(
                    title: context.t('practice.itinerary'),
                    subtitle: context.t('practice.itineraryHint'),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpace.md,
                    ),
                    leading: GuideThumb(id: 'gd.tanjungaru', size: 44, radius: 12),
                    trailing: Text(
                      '${content.oral.byType('itinerary').length} 份',
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                    onTap: () => Routes.openItinerary(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.section),

            // --- 场景推荐 -------------------------------------------------
            SectionHeader(
              title: context.t('home.recommend'),
              subtitle: context.t('board.dialogue.kicker'),
              actionLabel: context.t('common.viewAll'),
              onAction: () => Routes.openCourses(context),
            ),
            SizedBox(
              height: 214,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: recommendedScenes.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(width: AppSpace.md),
                itemBuilder: (BuildContext context, int index) =>
                    _DialogueMiniCard(scene: recommendedScenes[index]),
              ),
            ),
            const SizedBox(height: AppSpace.section),

            // --- 今日学习 -------------------------------------------------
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
            const SizedBox(height: AppSpace.x2l),
            Center(
              child: Text(
                context.t('app.tagline'),
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            ),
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
                  Text(
                    context.tn(
                      'rolePhrases.levelDone',
                      <String, String>{'done': '$done', 'total': '$total'},
                    ),
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                  const Spacer(),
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

/// 今日开口一句：挑一句还没学过的表达，直接从「听」进入跟读。
class _TodayLineCard extends StatelessWidget {
  const _TodayLineCard({required this.item, required this.groupTitle});

  final ContentItem item;
  final String groupTitle;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String aux = switch (context.language) {
      AppLanguage.zh => item.text.en.isNotEmpty ? item.text.en : item.text.ms,
      AppLanguage.en => item.text.en.isNotEmpty ? item.text.en : item.text.ms,
      AppLanguage.ms => item.text.ms.isNotEmpty ? item.text.ms : item.text.en,
    };
    return AppCard(
      padding: EdgeInsets.zero,
      clip: true,
      onTap: () => Routes.openExpression(context, item),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: 6,
            top: -30,
            child: IgnorePointer(
              child: Text(
                '“',
                style: TextStyle(
                  fontSize: 132,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: p.accentSoft,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    AppTag(
                      label: context.t('home.todayLine'),
                      tone: AppTagTone.sand,
                      icon: Icons.wb_sunny_outlined,
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: p.primary,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                Text(
                  item.text.zh,
                  style: context.tt.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                if (item.text.pinyin.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    item.text.pinyin,
                    style: context.tt.bodyMedium?.copyWith(
                      color: p.inkMuted,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
                if (aux.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    aux,
                    style: context.tt.bodySmall?.copyWith(
                      color: p.inkSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.lg),
                Row(
                  children: <Widget>[
                    Icon(Icons.graphic_eq_rounded, size: 16, color: p.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        context.t('home.todayLineHint'),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    AppTag(label: groupTitle, dense: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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
      onTap: () => Routes.openGuide(context, script),
      child: SizedBox(
        height: 204,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (hasImage)
              GuidePhoto(id: script.id, height: 204, borderRadius: 0)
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
