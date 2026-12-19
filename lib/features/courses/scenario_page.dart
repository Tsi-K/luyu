import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_repository.dart';
import '../../content/scene_photo.dart';
import '../../content/content_scope.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_hover_scale.dart';
import '../../design/widgets/content_audience_tag.dart';
import '../../design/widgets/purpose_note.dart';

/// 岗位场景：把情景对话按「真实工作岗位」重新分组。
///
/// 内容包里的对话是按话题组织的（问路/入住/点单…），带团、前台、餐厅这些
/// 岗位的人更关心「上班第一天会遇到的三个场景」，所以这里只做一层映射，
/// 不复制内容，点开的仍然是同一份对话与同一条音频。
class ScenarioPage extends StatelessWidget {
  const ScenarioPage({super.key});

  static const List<_Post> _posts = <_Post>[
    _Post(
      key: 'guide',
      title: '导游 / 领队',
      subtitle: '接机、带路、行程时间',
      icon: Icons.flag_outlined,
      topics: <String>[
        'pickup', 'directions', 'time', 'ticket', 'tour', 'weather',
      ],
    ),
    _Post(
      key: 'stay',
      title: '酒店 / 民宿',
      subtitle: '前台入住、客房服务、结账',
      icon: Icons.hotel_outlined,
      topics: <String>[
        'checkin', 'room', 'payment', 'facilities', 'luggage', 'laundry',
        'maintenance', 'lost',
      ],
    ),
    _Post(
      key: 'dining',
      title: '餐厅 / 零售',
      subtitle: '点单、推荐菜品、免税结账',
      icon: Icons.restaurant_outlined,
      topics: <String>[
        'dining', 'food', 'shopping', 'recommend', 'allergy', 'bargain',
        'refund',
      ],
    ),
    _Post(
      key: 'service',
      title: '应急与生活',
      subtitle: '打车、就医买药、银行换汇',
      icon: Icons.medical_services_outlined,
      topics: <String>['taxi', 'clinic', 'bank'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final ContentLoadResult content = ContentScope.of(context);
    final List<DialogueScene> all = content.bundle.dialogue.scenes;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('scenario.title'),
              subtitle: context.t('scenario.subtitle'),
              back: true,
              border: false,
            ),
            Expanded(
              child: ContentFrame(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.xs,
                  AppSpace.page,
                  AppSpace.x2l,
                ),
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: <Widget>[
                    const PurposeNote(
                      '这里把课程里的 24 个情景对话按岗位重新分组，方便你按实际工作挑选；同一课仍只有一份内容与学习记录。',
                      icon: Icons.work_outline_rounded,
                      margin: EdgeInsets.only(bottom: AppSpace.lg),
                    ),
                    for (final _Post post in _posts)
                      _PostBlock(
                        post: post,
                        scenes: <DialogueScene>[
                          for (final String topic in post.topics)
                            ...all.where((DialogueScene s) => s.topic == topic),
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

class _PostBlock extends StatelessWidget {
  const _PostBlock({required this.post, required this.scenes});

  final _Post post;
  final List<DialogueScene> scenes;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (scenes.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(post.icon, size: 20, color: p.primary),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(post.title, style: context.tt.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      post.subtitle,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm + 2),
          AppCard(
            padding: EdgeInsets.zero,
            clip: true,
            child: Column(
              children: <Widget>[
                for (int i = 0; i < scenes.length; i++)
                  _SceneRow(
                    scene: scenes[i],
                    last: i == scenes.length - 1,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SceneRow extends StatelessWidget {
  const _SceneRow({required this.scene, required this.last});

  final DialogueScene scene;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool done = context.learning.isItemDone(scene.id);
    return AppHoverScale(
      hoverScale: 1.008,
      pressedScale: 0.994,
      child: InkWell(
        onTap: () => Routes.openDialogue(context, scene),
        borderRadius: BorderRadius.circular(AppRadius.md),
        focusColor: Colors.transparent,
        hoverColor: fade(p.primary, 0.035),
        splashColor: fade(p.primary, 0.08),
        highlightColor: fade(p.primary, 0.05),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.md,
          ),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(
                    bottom: BorderSide(
                      color: p.lineSoft,
                      width: AppStroke.hair,
                    ),
                  ),
          ),
          child: Row(
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  SceneThumb(topic: scene.topic, size: 44, radius: 12),
                  if (done)
                    Positioned(
                      right: -3,
                      bottom: -3,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: p.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: p.line,
                            width: AppStroke.hair,
                          ),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 12,
                          color: p.success,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _pick(scene.title, context.language),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${scene.exchanges.length} ${context.t('common.rounds')} · ${scene.level}',
                      style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                    ),
                  ],
                ),
              ),
              ContentAudienceTag(
                audience: scene.audience,
                roleId: scene.roleId,
              ),
              const SizedBox(width: AppSpace.xs),
              Icon(Icons.chevron_right_rounded, color: p.inkMuted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _Post {
  const _Post({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.topics,
  });

  final String key;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> topics;
}

String _pick(L10n text, AppLanguage lang) {
  switch (lang) {
    case AppLanguage.ms:
      return text.ms.isNotEmpty
          ? text.ms
          : (text.en.isNotEmpty ? text.en : text.zh);
    case AppLanguage.en:
      return text.en.isNotEmpty
          ? text.en
          : (text.ms.isNotEmpty ? text.ms : text.zh);
    case AppLanguage.zh:
      return text.zh;
  }
}
