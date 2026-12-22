import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/section_header.dart';
import 'academy_catalog.dart';
import 'academy_controller.dart';
import 'academy_l10n.dart';
import 'academy_models.dart';
import 'academy_widgets.dart';
import 'ayou_companion.dart';

/// 徽章册：从「闯关」页移到「进度」页，和时长 / 完成度 / 口语统计一起
/// 构成完整的成长记录；闯关页专注每日任务、地图和练法入口。
class AcademyBadgeSection extends StatelessWidget {
  const AcademyBadgeSection({super.key, required this.controller});

  final AcademyController controller;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Set<String> earned = controller.earnedBadgeIds.toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          title: academyText(context, '徽章册',
              en: 'Badge collection', ms: 'Koleksi lencana'),
          kicker: academyText(context, '成长印记',
              en: 'Proof of growth', ms: 'Tanda perkembangan'),
          subtitle: academyText(
            context,
            '已获得 ${earned.length}/${kAcademyBadges.length} 枚 · 每一枚都对应一种真实能力',
            en: '${earned.length}/${kAcademyBadges.length} earned · each badge maps to a real skill',
            ms: '${earned.length}/${kAcademyBadges.length} diperoleh · setiap lencana mewakili kemahiran sebenar',
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final AcademyBadge b in kAcademyBadges)
              Container(
                key: ValueKey<String>('academy.badge.${b.id}'),
                width: 150,
                padding: const EdgeInsets.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: earned.contains(b.id) ? p.primarySoft : p.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: earned.contains(b.id)
                        ? fade(p.primary, 0.3)
                        : Colors.transparent,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      earned.contains(b.id)
                          ? Icons.military_tech_rounded
                          : Icons.lock_outline_rounded,
                      size: 22,
                      color: earned.contains(b.id) ? p.primary : p.inkMuted,
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(academyBadgeTitle(b, context.language),
                        style: context.tt.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: earned.contains(b.id) ? p.ink : p.inkMuted,
                        )),
                    const SizedBox(height: 2),
                    Text(academyBadgeDescription(b, context.language),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                          height: 1.45,
                        )),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// 阿游学习报告：汇总小关、语音挑战、角色扮演、文化桥与回炉数据。
class AyouLearningReportCard extends StatelessWidget {
  const AyouLearningReportCard({super.key, required this.report});

  final AyouReport report;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AcademyPanel(
      tone: AppCardTone.muted,
      keyValue: 'academy.reportCard',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.insights_rounded, size: 20, color: p.primary),
              const SizedBox(width: AppSpace.sm),
              Text(
                  academyText(context, '阿游的学习报告',
                      en: "Ayou's learning report",
                      ms: 'Laporan pembelajaran Ayou'),
                  style: context.tt.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.xl,
            runSpacing: AppSpace.md,
            children: <Widget>[
              _MiniMetric(
                  value: '${report.clearedStages}',
                  label: academyText(context, '已过小关',
                      en: 'Stages cleared', ms: 'Peringkat selesai')),
              _MiniMetric(
                  value: '${report.speakingStars}★',
                  label: academyText(context, '语音挑战星数',
                      en: 'Voice stars', ms: 'Bintang bertutur')),
              _MiniMetric(
                  value: '${report.rolePlayCleared}',
                  label: academyText(context, '角色扮演通关',
                      en: 'Role plays cleared', ms: 'Main peranan selesai')),
              _MiniMetric(
                  value: '${report.cultureCorrect}',
                  label: academyText(context, '文化桥答对',
                      en: 'Culture correct', ms: 'Budaya betul')),
              _MiniMetric(
                  value: '${report.reviewSessions}',
                  label: academyText(context, '回炉答对',
                      en: 'Reviews correct', ms: 'Ulang kaji betul')),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(report.suggestionFor(context.language),
              style: context.tt.bodySmall
                  ?.copyWith(height: 1.6, color: p.inkSecondary)),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(value,
            style:
                context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        Text(label,
            style: context.tt.labelSmall
                ?.copyWith(color: context.palette.inkMuted)),
      ],
    );
  }
}
