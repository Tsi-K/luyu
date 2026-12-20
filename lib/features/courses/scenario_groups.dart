import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_purpose.dart';
import '../../content/scene_photo.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/content_audience_tag.dart';

/// 岗位分组：把课程里的情景对话按真实工作岗位重新归拢，便于按现场挑选。
///
/// 同一课在内容包里只有一份，这里只做映射与展示；课程页的「按岗位」视图
/// 和旧的独立岗位场景页共用这一份实现，避免两个入口展示出两套行为。
class ScenarioRoleGroup {
  const ScenarioRoleGroup({
    required this.key,
    required this.titleZh,
    required this.titleEn,
    required this.titleMs,
    required this.subtitleZh,
    required this.subtitleEn,
    required this.subtitleMs,
    required this.icon,
    required this.topics,
  });

  final String key;
  final String titleZh;
  final String titleEn;
  final String titleMs;
  final String subtitleZh;
  final String subtitleEn;
  final String subtitleMs;
  final IconData icon;
  final List<String> topics;

  String titleFor(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return titleZh;
      case AppLanguage.en:
        return titleEn;
      case AppLanguage.ms:
        return titleMs;
    }
  }

  String subtitleFor(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return subtitleZh;
      case AppLanguage.en:
        return subtitleEn;
      case AppLanguage.ms:
        return subtitleMs;
    }
  }
}

const List<ScenarioRoleGroup> kScenarioRoleGroups = <ScenarioRoleGroup>[
  ScenarioRoleGroup(
    key: 'guide',
    titleZh: '导游 / 领队',
    titleEn: 'Guide / Tour leader',
    titleMs: 'Pemandu / Ketua pelancong',
    subtitleZh: '接机、带路、行程时间',
    subtitleEn: 'Airport pickup, directions and timing',
    subtitleMs: 'Jemputan lapangan terbang, arah dan masa',
    icon: Icons.flag_outlined,
    topics: <String>[
      'pickup',
      'directions',
      'time',
      'ticket',
      'tour',
      'weather',
    ],
  ),
  ScenarioRoleGroup(
    key: 'stay',
    titleZh: '酒店 / 民宿',
    titleEn: 'Hotel / Homestay',
    titleMs: 'Hotel / Homestay',
    subtitleZh: '前台入住、客房服务、结账',
    subtitleEn: 'Check-in, housekeeping and billing',
    subtitleMs: 'Daftar masuk, khidmat bilik dan bil',
    icon: Icons.hotel_outlined,
    topics: <String>[
      'checkin',
      'room',
      'payment',
      'facilities',
      'luggage',
      'laundry',
      'maintenance',
      'lost',
    ],
  ),
  ScenarioRoleGroup(
    key: 'dining',
    titleZh: '餐厅 / 零售',
    titleEn: 'Restaurant / Retail',
    titleMs: 'Restoran / Runcit',
    subtitleZh: '点单、推荐菜品、免税结账',
    subtitleEn: 'Orders, dish recommendations and duty-free checkout',
    subtitleMs: 'Pesanan, cadangan hidangan dan pembayaran bebas cukai',
    icon: Icons.restaurant_outlined,
    topics: <String>[
      'dining',
      'food',
      'shopping',
      'recommend',
      'allergy',
      'bargain',
      'refund',
    ],
  ),
  ScenarioRoleGroup(
    key: 'service',
    titleZh: '应急与生活',
    titleEn: 'Emergencies & daily needs',
    titleMs: 'Kecemasan & keperluan harian',
    subtitleZh: '打车、就医买药、银行换汇',
    subtitleEn: 'Taxis, clinic and pharmacy, money exchange',
    subtitleMs: 'Teksi, klinik dan farmasi, tukar wang',
    icon: Icons.medical_services_outlined,
    topics: <String>['taxi', 'clinic', 'bank'],
  ),
];

class ScenarioGroupedList extends StatelessWidget {
  const ScenarioGroupedList({super.key, required this.scenes});

  final List<DialogueScene> scenes;

  @override
  Widget build(BuildContext context) {
    final List<Widget> blocks = <Widget>[];
    for (final ScenarioRoleGroup group in kScenarioRoleGroups) {
      final List<DialogueScene> grouped = <DialogueScene>[
        for (final String topic in group.topics)
          ...scenes.where((DialogueScene scene) => scene.topic == topic),
      ];
      if (grouped.isEmpty) {
        continue;
      }
      blocks.add(_RoleGroupBlock(group: group, scenes: grouped));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }
}

class _RoleGroupBlock extends StatelessWidget {
  const _RoleGroupBlock({required this.group, required this.scenes});

  final ScenarioRoleGroup group;
  final List<DialogueScene> scenes;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(group.icon, size: 20, color: p.primary),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      group.titleFor(context.language),
                      style: context.tt.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      group.subtitleFor(context.language),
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
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => Routes.openDialogue(context, scene),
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
                      localizedSceneTitle(scene, context.language),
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
