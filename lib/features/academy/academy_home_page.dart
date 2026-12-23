import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/purpose_note.dart';
import '../../design/widgets/section_header.dart';
import '../assistant/ayou_assistant_scope.dart';
import '../assistant/ayou_character.dart';
import '../assistant/ayou_character_models.dart';
import '../assistant/ayou_character_state.dart';
import '../guide/tour_targets.dart';
import 'academy_catalog.dart';
import 'academy_controller.dart';
import 'academy_l10n.dart';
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
    final AppDensity density = AppDensity.of(context);
    final AcademyController c = context.academy;
    final AyouAdvice advice = ayouAdvice(c);
    return AcademyPageScaffold(
      title: academyText(context, '南洋通关', en: 'Route map', ms: 'Peta laluan'),
      eyebrow:
          academyText(context, '阿游伴学', en: 'Ayou companion', ms: 'Rakan Ayou'),
      subtitle: academyText(
        context,
        '岗位线 × 地点线 · 每天一点点，现场更从容',
        en: 'Job track × Places track · a little each day, calmer on the floor',
        ms: 'Laluan kerja × laluan destinasi · sedikit setiap hari, lebih tenang di tempat kerja',
      ),
      maxWidth: 1040,
      embedded: embedded,
      tourTab: embedded ? 2 : null,
      children: <Widget>[
        tourAnchorIf(
          embedded,
          TourTargets.academyDaily,
          _HeroCard(controller: c, advice: advice),
        ),
        const SizedBox(height: AppSpace.sm),
        PurposeNote(academyText(
          context,
          '这一页负责安排闯关：从「继续闯关」接着练，完成阿游的每日任务，或在地理闯关地图里选下一站；下面的其他练法用于角色扮演、文化礼仪、错题回炉和零基础启蒙。',
          en: 'This page organises your challenges: continue where you stopped, finish Ayou’s daily tasks or choose a stop on the geographic journey map. The extra practice below covers role play, culture, review and beginner foundations.',
          ms: 'Halaman ini mengatur cabaran anda: teruskan latihan, selesaikan tugas harian Ayou atau pilih perhentian pada peta cabaran geografi. Latihan di bawah merangkumi main peranan, budaya, ulang kaji dan asas pemula.',
        )),
        SizedBox(height: density.compact ? AppSpace.md : AppSpace.xl),
        _DailyCard(controller: c),
        SizedBox(height: density.compact ? AppSpace.lg : AppSpace.x2l),
        tourAnchorIf(
          embedded,
          TourTargets.academyMap,
          _MapOverviewCard(controller: c),
        ),
        SizedBox(height: density.compact ? AppSpace.lg : AppSpace.x2l),
        SectionHeader(
          title: academyText(context, '更多练法',
              en: 'More ways to practise', ms: 'Lebih banyak cara berlatih'),
          kicker: academyText(context, '同一个目标，换一种方式练',
              en: 'Same goal, a different way to practise',
              ms: 'Sasaran sama, cara berlatih berbeza'),
          subtitle: academyText(context, '角色扮演、文化桥、错题回炉与零基础启蒙',
              en: 'Role play, culture bridge, review queue and beginner foundations',
              ms: 'Main peranan, titian budaya, ulang kaji dan asas untuk pemula'),
        ),
        const SizedBox(height: AppSpace.sm),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool wide = constraints.maxWidth >= 680;
            final double w = wide
                ? (constraints.maxWidth - AppSpace.md) / 2
                : constraints.maxWidth;
            final List<Widget> cards = <Widget>[
              _FeatureCard(
                keyValue: 'academy.roleplayCard',
                icon: Icons.theater_comedy_rounded,
                color: p.fizz?.pop(0) ?? p.clay,
                title: academyText(context, '游客来了 · 情景角色扮演',
                    en: 'Visitors are here · Role play',
                    ms: 'Tetamu tiba · Main peranan'),
                subtitle: academyText(
                    context, '${kRolePlayMissions.length} 个剧本 · 5 种游客 · 7 类突发',
                    en: '${kRolePlayMissions.length} scripts · 5 visitor types · 7 incidents',
                    ms: '${kRolePlayMissions.length} skrip · 5 jenis pelawat · 7 kejadian'),
                detail: academyText(context,
                    '已通关 ${c.rolePlayClearedCount}/${kRolePlayMissions.length} · 生成可复制话术卡',
                    en: 'Cleared ${c.rolePlayClearedCount}/${kRolePlayMissions.length} · copyable phrase card',
                    ms: 'Selesai ${c.rolePlayClearedCount}/${kRolePlayMissions.length} · kad frasa boleh disalin'),
                onTap: () => Routes.openRolePlay(context),
              ),
              _FeatureCard(
                keyValue: 'academy.cultureCard',
                icon: Icons.balance_rounded,
                color: p.fizz?.pop(1) ?? p.primary,
                title: academyText(context, '文化桥 · 跨文化沟通',
                    en: 'Culture bridge · Cross-cultural communication',
                    ms: 'Titian budaya · Komunikasi rentas budaya'),
                subtitle: academyText(context,
                    '${kCultureCategories.length} 个主题 · ${kCultureCases.length} 道题',
                    en: '${kCultureCategories.length} topics · ${kCultureCases.length} questions',
                    ms: '${kCultureCategories.length} topik · ${kCultureCases.length} soalan'),
                detail: academyText(context,
                    '答对 ${c.cultureCorrect}/${kCultureCases.length} · 称呼、饮食、礼仪与常见误解',
                    en: 'Correct ${c.cultureCorrect}/${kCultureCases.length} · names, food, etiquette and common misunderstandings',
                    ms: 'Betul ${c.cultureCorrect}/${kCultureCases.length} · sapaan, makanan, adab dan salah faham biasa'),
                onTap: () => Routes.openCultureBridge(context),
              ),
              _FeatureCard(
                keyValue: 'academy.reviewCard',
                icon: Icons.replay_circle_filled_rounded,
                color: p.fizz?.pop(2) ?? p.warning,
                title: academyText(context, '错题回炉 · 间隔复习',
                    en: 'Review queue · Spaced review',
                    ms: 'Ulang kaji · Ulang kaji berselang'),
                subtitle: academyText(
                    context, '1 天 → 3 天 → 7 天 · 到期 ${c.dueReviewCount()} 题',
                    en: '1 day → 3 days → 7 days · ${c.dueReviewCount()} due',
                    ms: '1 hari → 3 hari → 7 hari · ${c.dueReviewCount()} perlu diulang'),
                detail: c.allReviewItems.isEmpty
                    ? academyText(context, '还没有错题。闯关时答错会自动收进来。',
                        en:
                            'No mistakes yet. Wrong answers are added automatically.',
                        ms:
                            'Belum ada kesilapan. Jawapan salah ditambah secara automatik.')
                    : academyText(context,
                        '待回炉 ${c.allReviewItems.length} 题 · 已掌握 ${c.masteredReviewCount} 题',
                        en: '${c.allReviewItems.length} to review · ${c.masteredReviewCount} mastered',
                        ms: '${c.allReviewItems.length} untuk diulang · ${c.masteredReviewCount} dikuasai'),
                onTap: () => Routes.openReview(context),
              ),
              _FeatureCard(
                keyValue: 'academy.foundationCard',
                icon: Icons.school_rounded,
                color: p.fizz?.pop(3) ?? p.success,
                title: academyText(context, '零基础启蒙营 · A1 入门',
                    en: 'Foundations camp · A1 starter',
                    ms: 'Kem asas · Permulaan A1'),
                subtitle: academyText(context, '拼音 · 四声 · 首批生存词句',
                    en: 'Pinyin · four tones · first survival words',
                    ms: 'Pinyin · empat nada · perkataan asas pertama'),
                detail: academyText(context,
                    '已过关 ${c.foundationCleared}/${kFoundationLessons.length} 课 · 不认识汉字也能开始',
                    en: 'Cleared ${c.foundationCleared}/${kFoundationLessons.length} lessons · start even without Chinese characters',
                    ms: 'Selesai ${c.foundationCleared}/${kFoundationLessons.length} pelajaran · mula walaupun belum kenal aksara Cina'),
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
        SizedBox(height: density.compact ? AppSpace.lg : AppSpace.x2l),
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
    final AppDensity density = AppDensity.of(context);
    final AppFizzTheme? fizz = p.fizz;
    final bool light = !p.isDark;
    final Color fg = fizz?.onGradient ?? (light ? p.inkInverse : p.ink);
    final Color bg1 = fizz?.gradient.first ?? (light ? p.ink : p.surfaceRaised);
    final Color bg2 = fizz?.gradient.last ??
        (light
            ? Color.lerp(p.ink, p.primaryPressed, 0.6)!
            : Color.lerp(p.surfaceRaised, p.primary, 0.2)!);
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
          colors: fizz?.gradient ?? <Color>[bg1, bg2],
        ),
        boxShadow: AppShadow.of(context, level: 2),
      ),
      child: Stack(
        children: <Widget>[
          if (fizz != null) ...<Widget>[
            Positioned(
              right: -30,
              bottom: -46,
              child: IgnorePointer(
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fade(fizz.pop(0), 0.42),
                  ),
                ),
              ),
            ),
            Positioned(
              left: -24,
              top: -34,
              child: IgnorePointer(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fade(fizz.pop(1), 0.36),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 86,
              top: 84,
              child: IgnorePointer(
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fade(fizz.pop(2), 0.45),
                  ),
                ),
              ),
            ),
          ],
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
            padding: EdgeInsets.all(
              density.compact ? AppSpace.lg : AppSpace.xl,
            ),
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
                          AcademyTag(
                              academyText(context, '阿游伴学',
                                  en: 'Ayou companion', ms: 'Rakan Ayou'),
                              tone: AppTagTone.sand,
                              icon: Icons.auto_awesome_rounded),
                          AcademyTag(
                              academyText(
                                  context, '连续学习 ${controller.streakDays} 天',
                                  en: '${controller.streakDays}-day streak',
                                  ms: '${controller.streakDays} hari berterusan'),
                              tone: AppTagTone.success,
                              icon: Icons.local_fire_department_rounded),
                          AcademyTag(
                              academyText(context, '${controller.xp} 成长值',
                                  en: '${controller.xp} XP',
                                  ms: '${controller.xp} XP'),
                              tone: AppTagTone.primary,
                              icon: Icons.bolt_rounded),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Builder(
                      builder: (BuildContext context) {
                        final AyouCharacterState state =
                            AyouAssistantScope.maybeOf(context)
                                    ?.characterState(context.language) ??
                                resolveAyouCharacterState(
                                  signals: const AyouCharacterSignals(),
                                  now: DateTime.now(),
                                  language: context.language,
                                );
                        return AyouCharacter(
                          state: state,
                          size: density.compact ? 54 : 68,
                          animate: false,
                        );
                      },
                    ),
                  ],
                ),
                SizedBox(height: density.compact ? AppSpace.md : AppSpace.lg),
                Text(
                  academyText(context, '把中文，练成现场的本事',
                      en: 'Turn Chinese into real on-the-job skills',
                      ms: 'Jadikan bahasa Cina kemahiran di tempat kerja'),
                  style: context.tt.displaySmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  advice.messageFor(context.language),
                  style: context.tt.bodyLarge?.copyWith(
                    color: fade(fg, 0.9),
                    height: density.compact ? 1.5 : 1.65,
                  ),
                ),
                SizedBox(height: density.compact ? AppSpace.md : AppSpace.lg),
                Wrap(
                  spacing: density.compact ? AppSpace.sm : AppSpace.md,
                  runSpacing: density.compact ? AppSpace.sm : AppSpace.md,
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
                          minimumSize: const Size(0, 46),
                          tapTargetSize: MaterialTapTargetSize.padded,
                          padding: EdgeInsets.symmetric(
                            horizontal:
                                density.compact ? AppSpace.lg : AppSpace.xl,
                            vertical: density.compact ? 10 : 14,
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: Text(
                          academyText(
                            context,
                            '继续闯关 · ${nextNode.title} · ${nextStage.kind.label}',
                            en: 'Continue · ${journeyNodeTitle(nextNode, AppLanguage.en)} · ${journeyStageKindLabel(nextStage.kind, AppLanguage.en)}',
                            ms: 'Teruskan · ${journeyNodeTitle(nextNode, AppLanguage.ms)} · ${journeyStageKindLabel(nextStage.kind, AppLanguage.ms)}',
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    OutlinedButton(
                      onPressed: () => _followAdvice(context, advice.action),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: fg,
                        side: BorderSide(color: fade(fg, 0.35)),
                        minimumSize: const Size(0, 46),
                        tapTargetSize: MaterialTapTargetSize.padded,
                        padding: EdgeInsets.symmetric(
                          horizontal:
                              density.compact ? AppSpace.md : AppSpace.lg,
                          vertical: density.compact ? 10 : 14,
                        ),
                      ),
                      child: Text(advice.actionLabelFor(context.language)),
                    ),
                  ],
                ),
                SizedBox(height: density.compact ? AppSpace.md : AppSpace.lg),
                Wrap(
                  spacing: density.compact ? AppSpace.lg : AppSpace.xl,
                  runSpacing: density.compact ? AppSpace.xs : AppSpace.sm,
                  children: <Widget>[
                    _Stat(
                        label: academyText(context, '星星',
                            en: 'Stars', ms: 'Bintang'),
                        value:
                            '${controller.totalStars} / ${kJourneyNodes.fold<int>(0, (int s, JourneyNode n) => s + n.stages.length * 3)}'),
                    _Stat(
                        label: academyText(context, '岗位线',
                            en: 'Job track', ms: 'Laluan kerja'),
                        value:
                            '${controller.clearedCountInTrack(JourneyTrack.job)} / ${kJobNodes.length}'),
                    _Stat(
                        label: academyText(context, '地点线',
                            en: 'Places track', ms: 'Laluan destinasi'),
                        value:
                            '${controller.clearedCountInTrack(JourneyTrack.place)} / ${kPlaceNodes.length}'),
                    _Stat(
                        label: academyText(context, '徽章',
                            en: 'Badges', ms: 'Lencana'),
                        value:
                            '${controller.earnedBadgeIds.length} / ${kAcademyBadges.length}'),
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
    final AppDensity density = AppDensity.of(context);
    final String languageCode = context.language.code;
    final List<AyouDailyItem> items = ayouDailyItems(controller);
    final List<AyouDailyItem> remaining =
        items.where((AyouDailyItem item) => !item.done).toList(growable: false);
    final bool allDone = controller.allDailyDone;
    final String remainingLabels = remaining
        .map((AyouDailyItem item) => ayouDailyShortLabel(item, languageCode))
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
              padding: EdgeInsets.all(density.compact ? 10 : AppSpace.md),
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
                      style: context.tt.bodySmall?.copyWith(
                        height: density.compact ? 1.45 : 1.55,
                      ),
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
    final AppDensity density = AppDensity.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: density.compact ? 3 : 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            item.done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 19,
            color: item.done ? p.success : p.inkMuted,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text(
              ayouDailyLabel(item, languageCode),
              style: context.tt.bodyMedium?.copyWith(
                height: density.compact ? 1.42 : 1.55,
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

/// 地理闯关地图的摘要入口：只显示两条线的进度与下一站，具体选站、看提示
/// 和进入关卡统一在 [ShiftDeskPage]（地理闯关地图）完成，不再重复铺 13 张节点卡。
class _MapOverviewCard extends StatelessWidget {
  const _MapOverviewCard({required this.controller});

  final AcademyController controller;

  JourneyNode? _nextNode(List<JourneyNode> nodes) {
    for (final JourneyNode node in nodes) {
      if (!controller.isNodeCleared(node)) {
        return node;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final int jobCleared = kJobNodes.where(controller.isNodeCleared).length;
    final int placeCleared = kPlaceNodes.where(controller.isNodeCleared).length;
    final JourneyNode? nextJob = _nextNode(kJobNodes);
    final JourneyNode? nextPlace = _nextNode(kPlaceNodes);
    return AppCard(
      key: const ValueKey<String>('academy.mapOverview'),
      padding: EdgeInsets.all(density.cardPaddingTight),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AcademyIconBadge(
                icon: Icons.route_rounded,
                color: p.primary,
                size: 42,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      academyText(
                        context,
                        '地理闯关地图',
                        en: 'Geographic journey map',
                        ms: 'Peta cabaran geografi',
                      ),
                      style: context.tt.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      academyText(
                        context,
                        '两条路线、十三站各有其地：先选一站，再按该站步骤闯关。',
                        en: 'Two learning lines, 13 stops in real places: pick a stop, then clear its stages.',
                        ms: 'Dua laluan pembelajaran, 13 perhentian di tempat sebenar: pilih satu, kemudian selesaikan peringkatnya.',
                      ),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          _MapTrackLine(
            icon: Icons.work_outline_rounded,
            color: p.primary,
            title: academyText(context, '岗位线 · 八个现场',
                en: 'Job track · 8 real scenarios',
                ms: 'Laluan kerja · 8 situasi sebenar'),
            progress: academyText(
              context,
              '$jobCleared/${kJobNodes.length} 站',
              en: '$jobCleared/${kJobNodes.length} stops',
              ms: '$jobCleared/${kJobNodes.length} perhentian',
            ),
            nextLabel: nextJob == null
                ? academyText(context, '整条岗位线已通关',
                    en: 'All job-track stops cleared',
                    ms: 'Semua perhentian laluan kerja selesai')
                : academyText(
                    context,
                    '下一站：${journeyNodeTitle(nextJob, context.language)}',
                    en: 'Next: ${journeyNodeTitle(nextJob, context.language)}',
                    ms: 'Seterusnya: ${journeyNodeTitle(nextJob, context.language)}',
                  ),
          ),
          const SizedBox(height: AppSpace.sm),
          _MapTrackLine(
            icon: Icons.location_city_rounded,
            color: p.clay,
            title: academyText(context, '地点线 · 五座目的地',
                en: 'Places track · 5 destinations',
                ms: 'Laluan destinasi · 5 destinasi'),
            progress: academyText(
              context,
              '$placeCleared/${kPlaceNodes.length} 站',
              en: '$placeCleared/${kPlaceNodes.length} stops',
              ms: '$placeCleared/${kPlaceNodes.length} perhentian',
            ),
            nextLabel: nextPlace == null
                ? academyText(context, '整条地点线已通关',
                    en: 'All destination stops cleared',
                    ms: 'Semua perhentian destinasi selesai')
                : academyText(
                    context,
                    '下一站：${journeyNodeTitle(nextPlace, context.language)}',
                    en: 'Next: ${journeyNodeTitle(nextPlace, context.language)}',
                    ms: 'Seterusnya: ${journeyNodeTitle(nextPlace, context.language)}',
                  ),
          ),
          const SizedBox(height: AppSpace.md),
          AppButton(
            key: const ValueKey<String>('academy.mapLink'),
            label: academyText(
              context,
              '打开闯关地图',
              en: 'Open journey map',
              ms: 'Buka peta cabaran',
            ),
            icon: Icons.map_outlined,
            trailingIcon: Icons.arrow_forward_rounded,
            expand: true,
            onPressed: () => Routes.openShiftDesk(context),
          ),
        ],
      ),
    );
  }
}

class _MapTrackLine extends StatelessWidget {
  const _MapTrackLine({
    required this.icon,
    required this.color,
    required this.title,
    required this.progress,
    required this.nextLabel,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String progress;
  final String nextLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 19, color: color),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: context.tt.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  nextLabel,
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Text(
            progress,
            style: context.tt.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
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
              style: context.tt.bodySmall
                  ?.copyWith(color: p.inkSecondary, height: 1.55)),
        ],
      ),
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
          academyText(context, '经典交班台 · 3 张值班卡（综合实战回访）',
              en: 'Classic handover desk · 3 shift cards (integrated review)',
              ms: 'Meja serah tugas klasik · 3 kad syif (ulang kaji bersepadu)'),
          style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
        ),
      ),
    );
  }
}
