import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/scene_photo.dart';
import '../../content/content_scope.dart';
import '../../core/app_scope.dart';
import '../../core/level_guide.dart';
import '../../core/proficiency.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_empty_state.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/section_header.dart';
import '../home/learning_route.dart';

/// 场景课列表：直接读内容包里的情景对话（`dialogue.json`）。
///
/// 之前这里是模板期留下的 mock 课程，点进去的讲解页没有音频；现在列表与
/// 详情页共用同一份内容与同一条 `media.json` 音频，点开任意一组都能逐句听。
class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key, this.embedded = false});

  /// 作为底部导航的一级页时为 true（不显示返回键）。
  final bool embedded;

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  final TextEditingController _search = TextEditingController();
  String? _group;
  String? _level;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _hasFilter =>
      _search.text.trim().isNotEmpty || _group != null || _level != null;

  List<DialogueScene> _filter(List<DialogueScene> all) {
    final String q = _search.text.trim().toLowerCase();
    return all.where((DialogueScene s) {
      final bool byQuery = q.isEmpty ||
          s.title.zh.toLowerCase().contains(q) ||
          s.title.en.toLowerCase().contains(q) ||
          _topicLabel(s.topic).contains(q);
      final bool byGroup = _group == null || _groupOf(s.topic) == _group;
      final bool byLevel = _level == null || s.level == _level;
      return byQuery && byGroup && byLevel;
    }).toList(growable: false);
  }

  static const List<String> _groupOrder = <String>[
    'travel',
    'stay',
    'dining',
    'money',
    'other',
  ];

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

  List<DialogueScene> _recommended(ContentBundle bundle) {
    final String roleId =
        context.account.account?.roleId.trim().isNotEmpty == true
            ? context.account.account!.roleId.trim()
            : context.settings.onboardingRoleId;
    final List<String> preferred = _preferredTopicsForRole(roleId);
    final List<DialogueScene> ordered =
        bundle.dialogue.scenes.toList(growable: false)
          ..sort((DialogueScene a, DialogueScene b) {
            final int ai = preferred.indexOf(a.topic);
            final int bi = preferred.indexOf(b.topic);
            final int ar = ai < 0 ? preferred.length : ai;
            final int br = bi < 0 ? preferred.length : bi;
            return ar != br ? ar - br : a.order - b.order;
          });
    return ordered.take(6).toList(growable: false);
  }

  String _groupOf(String topic) {
    switch (topic) {
      case 'directions':
      case 'taxi':
      case 'pickup':
        return 'travel';
      case 'checkin':
      case 'room':
        return 'stay';
      case 'food':
      case 'dining':
        return 'dining';
      case 'shopping':
      case 'payment':
      case 'bank':
        return 'money';
      default:
        return 'other';
    }
  }

  void _clear() {
    setState(() {
      _search.clear();
      _group = null;
      _level = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final Set<String> present = <String>{
      for (final DialogueScene s in bundle.dialogue.scenes) _groupOf(s.topic),
    };
    final List<String> groups = <String>[
      for (final String g in _groupOrder)
        if (present.contains(g)) g,
    ];
    final List<DialogueScene> scenes = _filter(bundle.dialogue.scenes);
    final List<DialogueScene> recommended = _recommended(bundle);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('course.title'),
              subtitle: context.t('course.subtitle'),
              back: !widget.embedded,
              border: false,
            ),
            Expanded(
              child: ContentFrame(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.xs,
                  AppSpace.page,
                  AppSpace.x3l,
                ),
                child: ListView(
                  key: const ValueKey<String>('courses.scroll'),
                  padding: EdgeInsets.zero,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  children: <Widget>[
                    SectionHeader(
                      kicker: context.t('home.route.kicker'),
                      title: context.t('home.route.title'),
                      subtitle: context.t('home.route.lead'),
                    ),
                    const LearningRoute(),
                    const SizedBox(height: AppSpace.x2l),
                    SectionHeader(
                      kicker: context.t('course.recommendKicker'),
                      title: context.t('course.recommendTitle'),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    SizedBox(
                      height: 214,
                      child: ListView.separated(
                        key: const ValueKey<String>('courses.recommendList'),
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.hardEdge,
                        padding: const EdgeInsets.only(right: AppSpace.xs),
                        itemCount: recommended.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(width: AppSpace.md),
                        itemBuilder: (BuildContext context, int index) =>
                            _RecommendedSceneCard(scene: recommended[index]),
                      ),
                    ),
                    const SizedBox(height: AppSpace.x2l),
                    SectionHeader(
                      kicker: context.t('course.scenesKicker'),
                      title: context.t('course.scenesTitle'),
                      subtitle: context.t('course.scenesSubtitle'),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.lg,
                        vertical: AppSpace.md,
                      ),
                      onTap: () => Routes.openScenarios(context),
                      child: Row(
                        children: <Widget>[
                          SceneThumb(topic: 'directions', size: 42, radius: 10),
                          const SizedBox(width: AppSpace.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  context.t('scenario.title'),
                                  style: context.tt.bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  context.t('scenario.entry'),
                                  style: context.tt.labelSmall
                                      ?.copyWith(color: p.inkMuted),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: p.inkMuted,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    _SearchField(
                      controller: _search,
                      hint: context.t('course.searchHint'),
                      onChanged: (_) => setState(() {}),
                      onClear: () {
                        _search.clear();
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: AppSpace.md),
                    SizedBox(
                      height: 38,
                      child: _EdgeFade(
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.hardEdge,
                          children: <Widget>[
                            AppChoiceChip(
                              label: context.t('common.all'),
                              selected: _group == null,
                              onTap: () => setState(() => _group = null),
                            ),
                            for (final String group in groups)
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: AppSpace.sm),
                                child: AppChoiceChip(
                                  label: context.t('course.group.$group'),
                                  selected: _group == group,
                                  onTap: () => setState(
                                    () =>
                                        _group = _group == group ? null : group,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.hardEdge,
                        children: <Widget>[
                          for (final String level
                              in CefrLevel.ordered.map((CefrLevel l) => l.code))
                            Padding(
                              padding:
                                  const EdgeInsets.only(right: AppSpace.sm),
                              child: AppChoiceChip(
                                label: levelLabel(context, level),
                                selected: _level == level,
                                onTap: () => setState(
                                  () => _level = _level == level ? null : level,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => showLevelGuideSheet(context),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(44, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(context.t('courses.levelGuide')),
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    if (scenes.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpace.xl,
                        ),
                        child: AppEmptyState(
                          title: context.t('course.empty'),
                          message: context.t('course.emptyHint'),
                          actionLabel: _hasFilter
                              ? context.t('course.clearFilter')
                              : null,
                          onAction: _hasFilter ? _clear : null,
                        ),
                      )
                    else
                      for (final DialogueScene scene in scenes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.md),
                          child: _DialogueRow(scene: scene),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _topicLabel(String topic) {
  switch (topic) {
    case 'payment':
      return context_topic('付款');
    case 'time':
      return context_topic('时间');
    case 'food':
      return context_topic('点餐');
    case 'checkin':
      return context_topic('前台入住');
    case 'room':
      return context_topic('客房服务');
    case 'dining':
      return context_topic('餐厅点单');
    case 'shopping':
      return context_topic('免税购物');
    case 'pickup':
      return context_topic('导游接机');
    case 'taxi':
      return context_topic('打车');
    case 'clinic':
      return context_topic('就医买药');
    case 'bank':
      return context_topic('银行换汇');
    default:
      return context_topic('问路');
  }
}

/// 纯函数，避免在 const 上下文里依赖 BuildContext。
String context_topic(String zh) => zh;

IconData _topicIconData(String topic) {
  switch (topic) {
    case 'payment':
      return Icons.payments_outlined;
    case 'time':
      return Icons.schedule_rounded;
    case 'food':
      return Icons.restaurant_outlined;
    case 'checkin':
      return Icons.badge_outlined;
    case 'room':
      return Icons.cleaning_services_outlined;
    case 'dining':
      return Icons.menu_book_outlined;
    case 'shopping':
      return Icons.shopping_bag_outlined;
    case 'pickup':
      return Icons.airport_shuttle_outlined;
    case 'taxi':
      return Icons.local_taxi_outlined;
    case 'clinic':
      return Icons.local_hospital_outlined;
    case 'bank':
      return Icons.account_balance_outlined;
    default:
      return Icons.map_outlined;
  }
}

/// 岗位优先的横向推荐情景卡，只放在「课程」页内，不再重复占用首页。
class _RecommendedSceneCard extends StatelessWidget {
  const _RecommendedSceneCard({required this.scene});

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

class _DialogueRow extends StatelessWidget {
  const _DialogueRow({required this.scene});

  final DialogueScene scene;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool done = context.learning.isItemDone(scene.id);

    return AppCard(
      padding: EdgeInsets.zero,
      clip: true,
      onTap: () => Routes.openDialogue(context, scene),
      child: SizedBox(
        height: 124,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: 104,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ScenePhoto(
                    topic: scene.topic,
                    width: 104,
                    height: 124,
                    gradient: true,
                  ),
                  Positioned(
                    left: AppSpace.sm,
                    right: AppSpace.sm,
                    bottom: AppSpace.sm,
                    child: Text(
                      sceneTopicLabel(scene.topic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.md + 2,
                  AppSpace.md,
                  AppSpace.md,
                  AppSpace.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        AppTag(
                          label: _topicLabel(scene.topic),
                          dense: true,
                          icon: _topicIconData(scene.topic),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        AppTag(label: scene.level, dense: true),
                        const Spacer(),
                        if (done)
                          AppTag(
                            label: context.t('course.learned'),
                            tone: AppTagTone.success,
                            dense: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      scene.title.zh,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [scene.title.en, scene.title.ms]
                          .firstWhere((String s) => s.isNotEmpty,
                              orElse: () => scene.title.pinyin)
                          .ifEmpty(scene.title.pinyin),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: <Widget>[
                        Icon(Icons.volume_up_rounded,
                            size: 14, color: p.primary),
                        const SizedBox(width: 4),
                        Text(
                          context.t('course.audioReady'),
                          style:
                              context.tt.labelSmall?.copyWith(color: p.primary),
                        ),
                        const SizedBox(width: AppSpace.md),
                        Icon(Icons.chat_bubble_outline_rounded,
                            size: 13, color: p.inkMuted),
                        const SizedBox(width: 3),
                        Text(
                          '${scene.exchanges.length} ${context.t('board.unit.exchanges')}',
                          style: context.tt.labelSmall
                              ?.copyWith(color: p.inkMuted),
                        ),
                        const Spacer(),
                        Icon(Icons.chevron_right_rounded,
                            size: 18, color: p.inkMuted),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension _EmptyFallback on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: p.line, width: AppStroke.hair),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.search_rounded, size: 20, color: p.inkMuted),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: context.tt.bodyMedium,
              cursorColor: p.primary,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: context.tt.bodyMedium?.copyWith(color: p.inkMuted),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: onClear,
              child: Icon(Icons.close_rounded, size: 18, color: p.inkMuted),
            ),
        ],
      ),
    );
  }
}

/// 横向列表的右缘渐隐遮罩：内容超出一屏时给出「还能滑」的提示。
class _EdgeFade extends StatelessWidget {
  const _EdgeFade({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect bounds) => const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          Color(0xFFFFFFFF),
          Color(0xFFFFFFFF),
          Color(0x00FFFFFF)
        ],
        stops: <double>[0, 0.9, 1],
      ).createShader(bounds),
      child: child,
    );
  }
}
