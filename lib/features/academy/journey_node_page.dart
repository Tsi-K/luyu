import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/section_header.dart';
import 'academy_controller.dart';
import 'academy_l10n.dart';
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
      title: journeyNodeTitle(node, context.language),
      eyebrow:
          '${journeyTrackLabel(node.track, context.language)} · ${node.place}',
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
                        Text(journeyNodeTitle(node, context.language),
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
                  Text(
                      academyText(context, '$stars / $maxStars 颗星',
                          en: '$stars / $maxStars stars',
                          ms: '$stars / $maxStars bintang'),
                      style: context.tt.labelMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  if (c.isNodeCleared(node))
                    AcademyTag(
                        academyText(context, '已通关',
                            en: 'Cleared', ms: 'Selesai'),
                        tone: AppTagTone.success,
                        icon: Icons.verified_rounded)
                  else
                    AcademyTag(
                        academyText(context, '进行中',
                            en: 'In progress', ms: 'Sedang berjalan'),
                        tone: AppTagTone.primary),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.x2l),
        SectionHeader(
          title: academyText(
            context,
            node.track == JourneyTrack.job
                ? '${node.stages.length} 步闯关'
                : '${node.stages.length} 步走读',
            en: node.track == JourneyTrack.job
                ? '${node.stages.length}-step challenge'
                : '${node.stages.length}-step city walk',
            ms: node.track == JourneyTrack.job
                ? 'Cabaran ${node.stages.length} langkah'
                : 'Jalan-jalan ${node.stages.length} langkah',
          ),
          subtitle: node.track == JourneyTrack.job
              ? academyText(context, '听辨 → 词汇 → 拼句 → 对话 → 开口 → Boss → 进阶听辨 → 巩固开口',
                  en:
                      'Listening → Words → Sentences → Dialogue → Speaking → Boss → Extra listening → Consolidation speaking',
                  ms: 'Dengar → Perkataan → Ayat → Dialog → Bertutur → Boss → Dengar lanjutan → Bertutur pengukuhan')
              : academyText(context, '听、词、句、情境、开口，再加进阶听辨与巩固开口',
                  en: 'Listen, words, sentences, situations, speaking, plus extra listening and consolidation speaking',
                  ms: 'Dengar, perkataan, ayat, situasi, bertutur, serta dengar lanjutan dan bertutur pengukuhan'),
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
          text: academyText(
            context,
            '星级规则：一次答对/说清得 3 星；试过一两次得 2 星；完成即至少 1 星。'
            '答错不会扣星，会自动收进「错题回炉」，1 天后再提醒你复习。',
            en: 'Stars: 3 for a clear first try, 2 after one or two attempts, at least 1 for finishing. '
                'Mistakes never cost stars and are added to your review queue for tomorrow.',
            ms: 'Bintang: 3 untuk percubaan pertama yang betul, 2 selepas satu atau dua cubaan, sekurang-kurangnya 1 untuk menamatkan. '
                'Kesilapan tidak mengurangkan bintang dan masuk senarai ulang kaji esok.',
          ),
          icon: Icons.stars_rounded,
          color: accent,
        ),
        if (c.weakestNode?.id == node.id) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          InfoNote(
            text: academyText(
              context,
              '阿游发现你在这里的错题最多，建议先到「错题回炉」练熟，再回来重拿三星。',
              en: 'Ayou notices most of your mistakes are here. Review them first, then come back for three stars.',
              ms: 'Ayou melihat banyak kesilapan anda di sini. Ulang kaji dahulu, kemudian cuba lagi untuk tiga bintang.',
            ),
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
                    Text(journeyStageKindLabel(stage.kind, context.language),
                        style: context.tt.labelSmall?.copyWith(
                          color: boss ? p.clay : p.primary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        )),
                    if (cleared)
                      AcademyTag(
                        academyText(context, '已过',
                            en: 'Cleared', ms: 'Selesai'),
                        tone: AppTagTone.success,
                        dense: true,
                      )
                    else
                      AcademyTag(
                        academyText(context, '待挑战',
                            en: 'Try next', ms: 'Cuba seterusnya'),
                        tone: AppTagTone.neutral,
                        dense: true,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(journeyStageTitle(stage, context.language),
                    style: context.tt.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(journeyStageKindHint(stage.kind, context.language),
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
