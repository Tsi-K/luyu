import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/section_header.dart';
import '../handover/ayou_companion.dart' show AyouMascot;
import 'academy_catalog.dart';
import 'academy_controller.dart';
import 'academy_models.dart';
import 'academy_widgets.dart';
import 'ayou_companion.dart';
import 'culture_catalog.dart';
import 'foundation_catalog.dart';
import 'roleplay_catalog.dart';

/// 「南洋通关 · 阿游伴学」总入口：把原来单点的交班台升级成一条学习体系。
/// 两条地图线（岗位 / 地点）+ 情景角色扮演 + 文化桥 + 错题回炉 + 零基础启蒙。
class AcademyHomePage extends StatelessWidget {
  const AcademyHomePage({super.key, this.embedded = false});

  /// 作为主导航「通关」一级页时为 true（无返回键，保留滚动位置）。
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AcademyController c = context.academy;
    final AyouAdvice advice = ayouAdvice(c);
    final AyouReport report = ayouReport(c);
    return AcademyPageScaffold(
      title: '南洋通关',
      eyebrow: '阿游伴学',
      subtitle: '岗位线 × 地点线 · 每天一点点，现场更从容',
      maxWidth: 1040,
      embedded: embedded,
      actions: <Widget>[
        TextButton.icon(
          key: const ValueKey<String>('academy.mapLink'),
          onPressed: () => Routes.openShiftDesk(context),
          icon: const Icon(Icons.map_outlined, size: 18),
          label: Text(context.t('academy.map')),
        ),
      ],
      children: <Widget>[
        _HeroCard(controller: c, advice: advice),
        const SizedBox(height: AppSpace.xl),
        _DailyCard(controller: c),
        const SizedBox(height: AppSpace.x2l),
        _JourneySection(
          track: JourneyTrack.job,
          title: '岗位线 · 八个现场',
          subtitle: '从接机到应急，按真实服务流程闯关',
          controller: c,
        ),
        const SizedBox(height: AppSpace.x2l),
        _JourneySection(
          track: JourneyTrack.place,
          title: '地点线 · 五座目的地',
          subtitle: '把语言放回在地文化里，一站一站走',
          controller: c,
        ),
        const SizedBox(height: AppSpace.x2l),
        SectionHeader(
          title: '更多练法',
          kicker: '同一个目标，换一种方式练',
          subtitle: '角色扮演、文化桥、错题回炉与零基础启蒙',
        ),
        const SizedBox(height: AppSpace.md),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool wide = constraints.maxWidth >= 680;
            final double w = wide ? (constraints.maxWidth - AppSpace.md) / 2 : constraints.maxWidth;
            final List<Widget> cards = <Widget>[
              _FeatureCard(
                keyValue: 'academy.roleplayCard',
                icon: Icons.theater_comedy_rounded,
                color: p.clay,
                title: '游客来了 · 情景角色扮演',
                subtitle: '${kRolePlayMissions.length} 个剧本 · 5 种游客 · 7 类突发',
                detail: '已通关 ${c.rolePlayClearedCount}/${kRolePlayMissions.length} · 生成可复制话术卡',
                onTap: () => Routes.openRolePlay(context),
              ),
              _FeatureCard(
                keyValue: 'academy.cultureCard',
                icon: Icons.balance_rounded,
                color: p.primary,
                title: '文化桥 · 跨文化沟通',
                subtitle: '${kCultureCategories.length} 个主题 · ${kCultureCases.length} 道题',
                detail: '答对 ${c.cultureCorrect}/${kCultureCases.length} · 称呼、饮食、礼仪与常见误解',
                onTap: () => Routes.openCultureBridge(context),
              ),
              _FeatureCard(
                keyValue: 'academy.reviewCard',
                icon: Icons.replay_circle_filled_rounded,
                color: p.warning,
                title: '错题回炉 · 间隔复习',
                subtitle: '1 天 → 3 天 → 7 天 · 到期 ${c.dueReviewCount()} 题',
                detail: c.allReviewItems.isEmpty
                    ? '还没有错题。闯关时答错会自动收进来。'
                    : '待回炉 ${c.allReviewItems.length} 题 · 已掌握 ${c.masteredReviewCount} 题',
                onTap: () => Routes.openReview(context),
              ),
              _FeatureCard(
                keyValue: 'academy.foundationCard',
                icon: Icons.school_rounded,
                color: p.success,
                title: '零基础启蒙营 · A1 入门',
                subtitle: '拼音 · 四声 · 首批生存词句',
                detail: '已过关 ${c.foundationCleared}/${kFoundationLessons.length} 课 · 不认识汉字也能开始',
                onTap: () => Routes.openFoundation(context),
              ),
            ];
            if (!wide) {
              return Column(children: cards);
            }
            return Wrap(
              spacing: AppSpace.md,
              runSpacing: AppSpace.md,
              children: <Widget>[
                for (final Widget card in cards)
                  SizedBox(width: w, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpace.x2l),
        _BadgeSection(controller: c),
        const SizedBox(height: AppSpace.x2l),
        _ReportCard(report: report),
        const SizedBox(height: AppSpace.xl),
        _LegacyHandoverLink(),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.controller, required this.advice});

  final AcademyController controller;
  final AyouAdvice advice;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool light = !p.isDark;
    final Color fg = light ? p.inkInverse : p.ink;
    final Color bg1 = light ? p.ink : p.surfaceRaised;
    final Color bg2 = light
        ? Color.lerp(p.ink, p.primaryPressed, 0.6)!
        : Color.lerp(p.surfaceRaised, p.primary, 0.2)!;
    final JourneyNode? nextNode = controller.recommendedNode;
    final JourneyStage? nextStage = controller.nextStage;
    return Container(
      key: const ValueKey<String>('academy.hero'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[bg1, bg2],
        ),
        boxShadow: AppShadow.of(context, level: 2),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -40,
            top: -50,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: fade(fg, 0.08), width: 26),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Wrap(
                        spacing: AppSpace.sm,
                        runSpacing: AppSpace.xs,
                        children: <Widget>[
                          AcademyTag('阿游伴学', tone: AppTagTone.sand, icon: Icons.auto_awesome_rounded),
                          AcademyTag('连续学习 ${controller.streakDays} 天', tone: AppTagTone.success, icon: Icons.local_fire_department_rounded),
                          AcademyTag('${controller.xp} 成长值', tone: AppTagTone.primary, icon: Icons.bolt_rounded),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    const AyouMascot(size: 62),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                Text(
                  '把中文，练成现场的本事',
                  style: context.tt.displaySmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  advice.messageFor(context.language),
                  style: context.tt.bodyLarge?.copyWith(
                    color: fade(fg, 0.9),
                    height: 1.65,
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                Wrap(
                  spacing: AppSpace.md,
                  runSpacing: AppSpace.md,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (nextNode != null && nextStage != null)
                      FilledButton.icon(
                        key: const ValueKey<String>('academy.continue'),
                        onPressed: () =>
                            Routes.openStage(context, nextNode, nextStage),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.xl,
                            vertical: 14,
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: Text(
                          '继续闯关 · ${nextNode.title} · ${nextStage.kind.label}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    OutlinedButton(
                      onPressed: () => _followAdvice(context, advice.action),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: fg,
                        side: BorderSide(color: fade(fg, 0.35)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.lg,
                          vertical: 14,
                        ),
                      ),
                      child: Text(advice.actionLabelFor(context.language)),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                Wrap(
                  spacing: AppSpace.xl,
                  runSpacing: AppSpace.sm,
                  children: <Widget>[
                    _Stat(label: '星星', value: '${controller.totalStars} / ${kJourneyNodes.fold<int>(0, (int s, JourneyNode n) => s + n.stages.length * 3)}'),
                    _Stat(label: '岗位线', value: '${controller.clearedCountInTrack(JourneyTrack.job)} / ${kJobNodes.length}'),
                    _Stat(label: '地点线', value: '${controller.clearedCountInTrack(JourneyTrack.place)} / ${kPlaceNodes.length}'),
                    _Stat(label: '徽章', value: '${controller.earnedBadgeIds.length} / ${kAcademyBadges.length}'),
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

void _followAdvice(BuildContext context, AyouAction action) {
  switch (action) {
    case AyouAction.review:
      Routes.openReview(context);
    case AyouAction.culture:
      Routes.openCultureBridge(context);
    case AyouAction.foundation:
      Routes.openFoundation(context);
    case AyouAction.roleplay:
      Routes.openRolePlay(context);
    case AyouAction.journey:
      final AcademyController c = context.academy;
      final JourneyNode? node = c.recommendedNode;
      final JourneyStage? stage = c.nextStage;
      if (node != null && stage != null) {
        Routes.openStage(context, node, stage);
      }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final Color fg = context.palette.isDark
        ? context.palette.ink
        : context.palette.inkInverse;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          value,
          style: context.tt.titleMedium?.copyWith(
            color: fg,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: context.tt.labelSmall?.copyWith(color: fade(fg, 0.65)),
        ),
      ],
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.controller});

  final AcademyController controller;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String languageCode = context.language.code;
    final List<AyouDailyItem> items = ayouDailyItems(controller);
    final List<AyouDailyItem> remaining = items
        .where((AyouDailyItem item) => !item.done)
        .toList(growable: false);
    final bool allDone = controller.allDailyDone;
    final String remainingLabels = remaining
        .map((AyouDailyItem item) =>
            ayouDailyShortLabel(item, languageCode))
        .join(languageCode == 'zh' ? '、' : ', ');
    final String statusText = allDone
        ? context.t('academy.daily.allDone')
        : context.tn(
            remaining.length == 1
                ? 'academy.daily.remainingOne'
                : 'academy.daily.remainingMany',
            <String, String>{
              'count': '${remaining.length}',
              'tasks': remainingLabels,
            },
          );
    return AcademyPanel(
      keyValue: 'academy.dailyCard',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AcademyIconBadge(
                icon: Icons.auto_awesome_rounded,
                color: p.primary,
                size: 40,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(context.t('academy.daily.title'),
                        style: context.tt.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      context.tn(
                        'academy.daily.progress',
                        <String, String>{
                          'done': '${controller.dailyDoneCount}',
                        },
                      ),
                      style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          for (final AyouDailyItem item in items)
            _DailyRow(item: item, languageCode: languageCode),
          const SizedBox(height: AppSpace.sm),
          Semantics(
            liveRegion: true,
            child: Container(
              key: const ValueKey<String>('academy.daily.status'),
              padding: const EdgeInsets.all(AppSpace.md),
              decoration: BoxDecoration(
                color: p.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    allDone ? Icons.verified_rounded : Icons.checklist_rounded,
                    size: 18,
                    color: allDone ? p.success : p.primary,
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      statusText,
                      style: context.tt.bodySmall?.copyWith(height: 1.55),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyRow extends StatelessWidget {
  const _DailyRow({required this.item, required this.languageCode});

  final AyouDailyItem item;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            item.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 19,
            color: item.done ? p.success : p.inkMuted,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text(
              ayouDailyLabel(item, languageCode),
              style: context.tt.bodyMedium?.copyWith(
                height: 1.55,
                color: item.done ? p.inkMuted : p.ink,
                decoration: item.done ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JourneySection extends StatelessWidget {
  const _JourneySection({
    required this.track,
    required this.title,
    required this.subtitle,
    required this.controller,
  });

  final JourneyTrack track;
  final String title;
  final String subtitle;
  final AcademyController controller;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<JourneyNode> nodes = controller.nodesInTrack(track);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(title: title, subtitle: subtitle),
        const SizedBox(height: AppSpace.sm),
        for (int i = 0; i < nodes.length; i++) ...<Widget>[
          _NodeCard(
            node: nodes[i],
            index: i + 1,
            unlocked: controller.isNodeUnlocked(nodes[i]),
            stars: controller.starsInNode(nodes[i]),
            maxStars: controller.maxStarsInNode(nodes[i]),
            cleared: controller.isNodeCleared(nodes[i]),
          ),
          if (i < nodes.length - 1)
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Container(
                width: 2,
                height: 14,
                color: fade(p.line, 0.9),
              ),
            ),
        ],
      ],
    );
  }
}

class _NodeCard extends StatelessWidget {
  const _NodeCard({
    required this.node,
    required this.index,
    required this.unlocked,
    required this.stars,
    required this.maxStars,
    required this.cleared,
  });

  final JourneyNode node;
  final int index;
  final bool unlocked;
  final int stars;
  final int maxStars;
  final bool cleared;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = academyAccent(p, node.accentIndex);
    return Opacity(
      opacity: unlocked ? 1 : 0.58,
      child: AcademyPanel(
        keyValue: 'academy.node.${node.id}',
        padding: const EdgeInsets.all(AppSpace.md),
        tone: cleared ? AppCardTone.primary : AppCardTone.surface,
        onTap: () {
          if (unlocked) {
            Routes.openJourneyNode(context, node);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('先通过上一关，下一站就会为你打开。')),
            );
          }
        },
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 30,
              child: Text(
                index.toString().padLeft(2, '0'),
                style: context.tt.labelMedium?.copyWith(
                  color: p.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AcademyIconBadge(
              icon: unlocked ? journeyIcon(node.iconKey) : Icons.lock_rounded,
              color: accent,
              size: 46,
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(node.title,
                          style: context.tt.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      if (cleared)
                        AcademyTag('已通关', tone: AppTagTone.success, icon: Icons.verified_rounded)
                      else if (unlocked)
                        AcademyTag(node.stages.first.kind.label,
                            tone: AppTagTone.neutral),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${node.place} · ${node.role}',
                    style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    node.subtitle,
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                StarRow(stars: stars, max: maxStars > 3 ? 3 : maxStars, size: 15),
                const SizedBox(height: 2),
                Text(
                  '$stars/$maxStars',
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
                const SizedBox(height: 2),
                Icon(
                  unlocked ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
                  color: p.inkMuted,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.keyValue,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.onTap,
  });

  final String keyValue;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AcademyPanel(
      keyValue: keyValue,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AcademyIconBadge(icon: icon, color: color, size: 42),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title,
                        style: context.tt.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: context.tt.labelSmall
                            ?.copyWith(color: p.inkSecondary, height: 1.5)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, size: 18, color: p.inkMuted),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(detail,
              style: context.tt.bodySmall?.copyWith(color: p.inkSecondary, height: 1.55)),
        ],
      ),
    );
  }
}

class _BadgeSection extends StatelessWidget {
  const _BadgeSection({required this.controller});
  final AcademyController controller;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Set<String> earned = controller.earnedBadgeIds.toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          title: '徽章册',
          kicker: '成长印记',
          subtitle: '已获得 ${earned.length}/${kAcademyBadges.length} 枚 · 每一枚都对应一种真实能力',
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
                    color: earned.contains(b.id) ? fade(p.primary, 0.3) : Colors.transparent,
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
                    Text(b.title,
                        style: context.tt.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: earned.contains(b.id) ? p.ink : p.inkMuted,
                        )),
                    const SizedBox(height: 2),
                    Text(b.description,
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

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});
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
              Text('阿游的学习报告', style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.xl,
            runSpacing: AppSpace.md,
            children: <Widget>[
              _MiniMetric(value: '${report.clearedStages}', label: '已过小关'),
              _MiniMetric(value: '${report.speakingStars}★', label: '语音挑战星数'),
              _MiniMetric(value: '${report.rolePlayCleared}', label: '角色扮演通关'),
              _MiniMetric(value: '${report.cultureCorrect}', label: '文化桥答对'),
              _MiniMetric(value: '${report.reviewSessions}', label: '回炉答对'),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(report.suggestion, style: context.tt.bodySmall?.copyWith(height: 1.6, color: p.inkSecondary)),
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
        Text(value, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        Text(label, style: context.tt.labelSmall?.copyWith(color: context.palette.inkMuted)),
      ],
    );
  }
}

class _LegacyHandoverLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Center(
      child: TextButton.icon(
        key: const ValueKey<String>('academy.legacyHandover'),
        onPressed: () => Routes.openLegacyHandover(context),
        icon: Icon(Icons.swap_horiz_rounded, size: 18, color: p.inkMuted),
        label: Text(
          '经典交班台 · 3 张值班卡（综合实战回访）',
          style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
        ),
      ),
    );
  }
}
