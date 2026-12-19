import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/scene_photo.dart';
import '../../content/content_scope.dart';
import '../../content/content_purpose.dart';
import '../../content/content_taxonomy.dart';
import '../../core/app_language.dart';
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
import '../../design/widgets/content_audience_tag.dart';
import '../../design/widgets/purpose_note.dart';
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
  String? _audience;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _hasFilter =>
      _search.text.trim().isNotEmpty ||
      _group != null ||
      _level != null ||
      _audience != null;

  List<DialogueScene> _filter(List<DialogueScene> all, String currentRole) {
    final String q = _search.text.trim().toLowerCase();
    final List<DialogueScene> matched = all.where((DialogueScene s) {
      final bool byQuery = q.isEmpty ||
          s.title.zh.toLowerCase().contains(q) ||
          s.title.en.toLowerCase().contains(q) ||
          _topicLabel(s.topic).contains(q) ||
          sceneTopicName(s.topic, AppLanguage.en)
              .toLowerCase()
              .contains(q);
      final bool byGroup = _group == null || _groupOf(s.topic) == _group;
      final bool byLevel = _level == null || s.level == _level;
      final bool mine = s.audience == ContentAudience.role &&
          currentRole.isNotEmpty &&
          s.roleId == currentRole;
      final bool byAudience = switch (_audience) {
        'general' => s.audience == ContentAudience.general,
        'myRole' => mine,
        'other' => !mine && s.audience != ContentAudience.general,
        _ => true,
      };
      return byQuery && byGroup && byLevel && byAudience;
    }).toList(growable: false);
    return matched
        .toList(growable: false)
      ..sort((DialogueScene a, DialogueScene b) {
        final int ra = contentAudienceRank(a.audience, a.roleId, currentRole);
        final int rb = contentAudienceRank(b.audience, b.roleId, currentRole);
        return ra != rb ? ra - rb : a.order - b.order;
      });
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
        return <String>[
          'pickup',
          'ticket',
          'tour',
          'taxi',
          'directions',
          'weather',
          'dining',
          'shopping',
        ];
      case 'frontdesk':
      case 'homestay':
        return <String>[
          'checkin',
          'facilities',
          'luggage',
          'lost',
          'room',
          'payment',
          'time',
        ];
      case 'housekeeping':
        return <String>[
          'laundry',
          'maintenance',
          'room',
          'clinic',
          'time',
          'payment',
        ];
      case 'fnb':
        return <String>[
          'recommend',
          'allergy',
          'dining',
          'food',
          'shopping',
        ];
      case 'retail':
        return <String>[
          'bargain',
          'refund',
          'shopping',
          'payment',
          'time',
          'food',
        ];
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
            final int arank =
                contentAudienceRank(a.audience, a.roleId, roleId);
            final int brank =
                contentAudienceRank(b.audience, b.roleId, roleId);
            if (arank != brank) {
              return arank - brank;
            }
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
      case 'ticket':
      case 'tour':
      case 'weather':
      case 'taxi':
      case 'pickup':
        return 'travel';
      case 'checkin':
      case 'room':
      case 'luggage':
      case 'facilities':
      case 'laundry':
      case 'maintenance':
      case 'lost':
        return 'stay';
      case 'food':
      case 'dining':
      case 'recommend':
      case 'allergy':
        return 'dining';
      case 'shopping':
      case 'bargain':
      case 'refund':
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
      _audience = null;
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
    final String currentRole = currentContentRole(context);
    final List<DialogueScene> scenes =
        _filter(bundle.dialogue.scenes, currentRole);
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
                    const SizedBox(height: AppSpace.xs),
                    PurposeNote(_coursesText(
                      context,
                      '这里是课程的四个板块：先选一类想学的内容，再进入对应板块；不确定选哪一个，可以先看下面的推荐。',
                      'Courses has four study tracks. Pick what you want to learn first, or start with a recommendation below.',
                      'Kursus mempunyai empat laluan belajar. Pilih yang ingin anda pelajari dahulu, atau mulakan dengan cadangan di bawah.',
                    )),
                    const LearningRoute(),
                    const SizedBox(height: AppSpace.x2l),
                    SectionHeader(
                      kicker: context.t('course.recommendKicker'),
                      title: context.t('course.recommendTitle'),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    PurposeNote(_coursesText(
                      context,
                      '推荐按你的档案岗位和常练话题排序；点击卡片直接进入对话。',
                      'Recommendations follow your profile role and familiar topics. Tap a card to open the dialogue.',
                      'Cadangan mengikut peranan profil dan topik yang biasa anda latih. Ketik kad untuk membuka dialog.',
                    )),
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
                    PurposeNote(
                      currentRole.isEmpty
                          ? context.t('taxonomy.noRoleHint')
                          : context.t('taxonomy.matchedHint'),
                      icon: Icons.workspace_premium_outlined,
                    ),
                    const SizedBox(height: AppSpace.sm),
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
                        key: const ValueKey<String>('courses.audienceFilter'),
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.hardEdge,
                        children: <Widget>[
                          for (final (String? value, String key)
                              in <(String?, String)>[
                            (null, 'taxonomy.filterAll'),
                            ('general', 'taxonomy.filterGeneral'),
                            ('myRole', 'taxonomy.filterMyRole'),
                            ('other', 'taxonomy.filterOther'),
                          ])
                            Padding(
                              padding:
                                  const EdgeInsets.only(right: AppSpace.sm),
                              child: AppChoiceChip(
                                label: context.t(key),
                                selected: _audience == value,
                                onTap: () =>
                                    setState(() => _audience = value),
                              ),
                            ),
                        ],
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
  return sceneTopicName(topic, AppLanguage.zh);
}

String _coursesText(
  BuildContext context,
  String zh,
  String en,
  String ms,
) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

IconData _topicIconData(String topic) {
  switch (topic) {
    case 'luggage':
      return Icons.luggage_outlined;
    case 'ticket':
      return Icons.confirmation_num_outlined;
    case 'tour':
      return Icons.route_outlined;
    case 'facilities':
      return Icons.pool_outlined;
    case 'laundry':
      return Icons.local_laundry_service_outlined;
    case 'maintenance':
      return Icons.handyman_outlined;
    case 'recommend':
      return Icons.restaurant_menu_rounded;
    case 'allergy':
      return Icons.no_food_outlined;
    case 'bargain':
      return Icons.sell_outlined;
    case 'refund':
      return Icons.currency_exchange_rounded;
    case 'lost':
      return Icons.find_in_page_outlined;
    case 'weather':
      return Icons.thunderstorm_outlined;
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
                  Positioned(
                    right: AppSpace.sm,
                    top: AppSpace.sm,
                    child: ContentAudienceTag(
                      audience: scene.audience,
                      roleId: scene.roleId,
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
                    Row(
                      children: <Widget>[
                        ContentAudienceTag(
                          audience: scene.audience,
                          roleId: scene.roleId,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Expanded(
                          child: Text(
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
                        ),
                      ],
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
