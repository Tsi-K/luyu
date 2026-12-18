import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/section_header.dart';
import 'academy_controller.dart';
import 'academy_models.dart';
import 'academy_widgets.dart';

/// 一关的详情：看这一关练什么，再逐个阶段闯。
class JourneyNodePage extends StatelessWidget {
  const JourneyNodePage({super.key, required this.node});

  final JourneyNode node;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AcademyController c = context.academy;
    final Color accent = academyAccent(p, node.accentIndex);
    final int stars = c.starsInNode(node);
    final int maxStars = c.maxStarsInNode(node);
    return AcademyPageScaffold(
      title: node.title,
      eyebrow: '${node.track.label} · ${node.place}',
      subtitle: '${node.role} · ${node.subtitle}',
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                fade(accent, p.isDark ? 0.26 : 0.16),
                p.surface,
              ],
            ),
            border: Border.all(color: fade(accent, 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AcademyIconBadge(
                    icon: journeyIcon(node.iconKey),
                    color: accent,
                    size: 56,
                  ),
                  const SizedBox(width: AppSpace.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(node.title,
                            style: context.tt.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text('${node.place} · ${node.role}',
                            style: context.tt.bodySmall
                                ?.copyWith(color: p.inkSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              if (node.hook.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpace.lg),
                Text(node.hook,
                    style: context.tt.bodyLarge?.copyWith(height: 1.7)),
              ],
              const SizedBox(height: AppSpace.lg),
              Row(
                children: <Widget>[
                  StarRow(stars: (stars / 3).ceil().clamp(0, 3), size: 18),
                  const SizedBox(width: AppSpace.sm),
                  Text('$stars / $maxStars 颗星',
                      style: context.tt.labelMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  if (c.isNodeCleared(node))
                    const AcademyTag('已通关', tone: AppTagTone.success, icon: Icons.verified_rounded)
                  else
                    const AcademyTag('进行中', tone: AppTagTone.primary),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.x2l),
        SectionHeader(
          title: node.track == JourneyTrack.job ? '六步闯关' : '五步走读',
          subtitle: node.track == JourneyTrack.job
              ? '听辨 → 词汇 → 拼句 → 对话 → 开口 → 突发 Boss'
              : '听一听、认认词、拼成句，再在真实情境里说出来',
        ),
        const SizedBox(height: AppSpace.sm),
        for (int i = 0; i < node.stages.length; i++)
          _StageRow(
            node: node,
            stage: node.stages[i],
            index: i + 1,
            stars: c.starsFor(node.stages[i].id),
            accent: accent,
          ),
        const SizedBox(height: AppSpace.lg),
        InfoNote(
          text: '星级规则：一次答对/说清得 3 星；试过一两次得 2 星；完成即至少 1 星。'
              '答错不会扣星，会自动收进「错题回炉」，1 天后再提醒你复习。',
          icon: Icons.stars_rounded,
          color: accent,
        ),
        if (c.weakestNode?.id == node.id) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          const InfoNote(
            text: '阿游发现你在这里的错题最多，建议先到「错题回炉」练熟，再回来重拿三星。',
            icon: Icons.replay_circle_filled_rounded,
          ),
        ],
      ],
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.node,
    required this.stage,
    required this.index,
    required this.stars,
    required this.accent,
  });

  final JourneyNode node;
  final JourneyStage stage;
  final int index;
  final int stars;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool cleared = stars > 0;
    final bool boss = stage.kind == JourneyStageKind.boss;
    return AcademyPanel(
      keyValue: 'journey.stage.${stage.id}',
      onTap: () => Routes.openStage(context, node, stage),
      padding: const EdgeInsets.all(AppSpace.md),
      margin: const EdgeInsets.only(bottom: AppSpace.sm),
      tone: boss ? AppCardTone.primary : AppCardTone.surface,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 24,
            child: Text('$index',
                style: context.tt.labelMedium
                    ?.copyWith(color: p.inkMuted, fontWeight: FontWeight.w700)),
          ),
          AcademyIconBadge(
            icon: stageKindIcon(stage.kind),
            color: boss ? p.clay : accent,
            size: 44,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(stage.kind.label,
                        style: context.tt.labelSmall?.copyWith(
                          color: boss ? p.clay : p.primary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        )),
                    if (cleared)
                      const AcademyTag('已过', tone: AppTagTone.success, dense: true)
                    else
                      const AcademyTag('待挑战', tone: AppTagTone.neutral, dense: true),
                  ],
                ),
                const SizedBox(height: 2),
                Text(stage.title,
                    style: context.tt.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(stage.kind.hint,
                    style: context.tt.labelSmall
                        ?.copyWith(color: p.inkMuted, height: 1.45)),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Column(
            children: <Widget>[
              StarRow(stars: stars, size: 15),
              const SizedBox(height: 4),
              Icon(Icons.play_circle_fill_rounded, color: accent, size: 26),
            ],
          ),
        ],
      ),
    );
  }
}
