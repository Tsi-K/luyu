import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_purpose.dart';
import '../../content/content_scope.dart';
import '../../content/scene_photo.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../core/tab_scroll_registry.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/content_audience_tag.dart';
import '../../design/widgets/fizz_decor.dart';
import '../../design/widgets/purpose_note.dart';
import '../../design/widgets/section_header.dart';
import '../guide/tour_targets.dart';
import '../home/learning_route.dart';

/// 课程总览：只放四条同构学习路线与「推荐情景课」直达卡。
///
/// 四个板块各有独立完整页面；点击任一步都会 push 对应模块页，返回后
/// 回到这里并保留滚动位置。「情景对话」不再在课程页内展开，也不再出现
/// 「全部情景课」或「岗位场景」等第二个目录入口。
class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key, this.embedded = false});

  /// 作为主导航一级页时为 true（不显示返回键）。
  final bool embedded;

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  final ScrollController _scrollController = ScrollController();

  bool get embedded => widget.embedded;

  @override
  void initState() {
    super.initState();
    if (embedded) {
      TabScrollRegistry.register(1, _scrollController);
    }
  }

  @override
  void didUpdateWidget(covariant CoursesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (embedded != oldWidget.embedded) {
      if (embedded) {
        TabScrollRegistry.register(1, _scrollController);
      } else {
        TabScrollRegistry.unregister(1, _scrollController);
      }
    }
  }

  @override
  void dispose() {
    if (embedded) {
      TabScrollRegistry.unregister(1, _scrollController);
    }
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final List<DialogueScene> recommended = _recommended(context, bundle);
    final AppDensity density = AppDensity.of(context);
    final double textScale = MediaQuery.textScalerOf(context).scale(1);
    final double recommendHeight =
        (density.compact ? 204 : 224) + (textScale - 1).clamp(0.0, 1.0) * 128;
    return AppCompactScope(
      child: Scaffold(
      backgroundColor: context.palette.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('course.title'),
              subtitle: context.t('course.subtitle'),
              back: !embedded,
              border: false,
            ),
            Expanded(
              child: ContentFrame(
                padding: EdgeInsets.zero,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (context.palette.isFizz) const FizzBackdrop(),
                    ListView(
                      key: const ValueKey<String>('courses.scroll'),
                      controller: _scrollController,
                      padding: EdgeInsets.fromLTRB(
                        density.pagePadding,
                        AppSpace.xs,
                        density.pagePadding,
                        AppLayout.assistantDockClearance,
                      ),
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
                          '四个板块各有一页完整目录，点开任一板块继续学习；情景对话页可按主题、人群、等级或岗位找场景。',
                          'Each of the four tracks has its own full page. Open any track to continue; the Situational Dialogues page filters scenes by topic, audience, level or role.',
                          'Setiap satu daripada empat laluan mempunyai halaman penuh sendiri. Buka mana-mana laluan untuk meneruskan; halaman Dialog Situasi boleh ditapis mengikut topik, khalayak, tahap atau peranan.',
                        )),
                        const SizedBox(height: AppSpace.xs),
                        LearningRoute(attachTourAnchor: embedded),
                        SizedBox(
                          height: density.compact ? AppSpace.lg : AppSpace.x2l,
                        ),
                        SectionHeader(
                          kicker: context.t('course.recommendKicker'),
                          title: context.t('course.recommendTitle'),
                        ),
                        const SizedBox(height: AppSpace.xs),
                        PurposeNote(_coursesText(
                          context,
                          '推荐按你的档案岗位和常练话题排序；点击卡片直接进入该情景对话。',
                          'Recommendations follow your profile role and familiar topics. Tap a card to open that dialogue directly.',
                          'Cadangan mengikut peranan profil dan topik yang biasa anda latih. Ketik kad untuk terus membuka dialog itu.',
                        )),
                        const SizedBox(height: AppSpace.sm),
                        tourAnchorIf(
                          embedded,
                          TourTargets.coursesRecommend,
                          SizedBox(
                            // 基础高度容纳中英文两行标题；字号放大时按比例增高，
                            // 上下各 4px 是悬停放大时的视口内缓冲。
                            height: recommendHeight,
                            child: ListView.separated(
                              key: const ValueKey<String>(
                                  'courses.recommendList'),
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.hardEdge,
                              padding: const EdgeInsets.all(AppSpace.xs),
                              itemCount: recommended.length,
                              separatorBuilder:
                                  (BuildContext context, int index) =>
                                      const SizedBox(width: AppSpace.md),
                              itemBuilder: (BuildContext context, int index) =>
                                  _RecommendedSceneCard(
                                      scene: recommended[index]),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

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

List<DialogueScene> _recommended(BuildContext context, ContentBundle bundle) {
  final String roleId = currentContentRole(context);
  final List<String> preferred = _preferredTopicsForRole(roleId);
  final List<DialogueScene> ordered =
      bundle.dialogue.scenes.toList(growable: false)
        ..sort((DialogueScene a, DialogueScene b) {
          final int arank = contentAudienceRank(a.audience, a.roleId, roleId);
          final int brank = contentAudienceRank(b.audience, b.roleId, roleId);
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

/// 岗位优先的横向推荐情景卡：单个情景的直达快捷方式，不是第二个目录。
class _RecommendedSceneCard extends StatelessWidget {
  const _RecommendedSceneCard({required this.scene});

  final DialogueScene scene;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox(
      key: ValueKey<String>('course.recommend.${scene.id}'),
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
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.md,
                  AppSpace.sm + 2,
                  AppSpace.md,
                  AppSpace.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      localizedSceneTitle(scene, context.language),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${scene.exchanges.length} ${context.t('common.rounds')} · ${scene.level}',
                      style:
                          context.tt.bodySmall?.copyWith(color: p.inkSecondary),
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
