import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/level_guide.dart';

import '../../content/content_models.dart';
import '../../content/content_purpose.dart';
import '../../content/guide_photo.dart';
import '../../content/content_schema.dart';
import '../../content/content_scope.dart';
import '../../audio/scoring/oral_scorer.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/content_audience_tag.dart';
import '../../design/widgets/purpose_note.dart';
import '../../design/widgets/app_hover_scale.dart';
import '../courses/scenario_browser_page.dart';
import 'course_module_chrome.dart';

/// 板块页：一个板块 = 一组同类练习。
///
/// 页首是这一站的「封面」：编号、口号、一段导语与完成进度；
/// 下面把内容按主题分组列出来，页尾指到下一站，形成
/// 「先声夺人 → 循声入胜 → 对答如流 → 声入人心」的学习路径。
class BoardPage extends StatelessWidget {
  const BoardPage({super.key, required this.board});

  final BoardId board;

  @override
  Widget build(BuildContext context) {
    // 情景对话有唯一的独立浏览器页；即使旧代码直接构造 BoardPage(dialogue)，
    // 也落到同一个页面，绝不重新渲染旧的按等级列表。
    if (board == BoardId.dialogue) {
      return const ScenarioBrowserPage();
    }
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final LearningController learning = context.learning;
    final CourseModuleProgress progress = courseModuleProgress(context, board);
    return Scaffold(
      backgroundColor: context.palette.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            // 页首封面自带标题，这里只留返回键。
            const AppTopBar(back: true, border: false),
            Expanded(
              child: AppScrollView(
                children: <Widget>[
                  CourseModuleHero(
                    board: board,
                    countLine: courseModuleCountLine(context, bundle, board),
                    done: progress.done,
                    total: progress.total,
                  ),
                  const SizedBox(height: AppSpace.md),
                  PurposeNote(courseModulePurpose(context, board)),
                  const SizedBox(height: AppSpace.xl),
                  ..._sections(context, bundle, learning),
                  const SizedBox(height: AppSpace.xl),
                  CourseNextStepCard(board: board),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sections(
    BuildContext context,
    ContentBundle bundle,
    LearningController learning,
  ) {
    switch (board) {
      case BoardId.expressions:
        return <Widget>[_expressions(context, bundle.expressions, learning)];
      case BoardId.guide:
        return <Widget>[_guide(context, bundle.guide)];
      case BoardId.dialogue:
        return const <Widget>[];
      case BoardId.oral:
        return _oral(context, bundle.oral);
    }
  }

  // --- 先声夺人 -------------------------------------------------------------

  Widget _expressions(
    BuildContext context,
    ExpressionModule module,
    LearningController learning,
  ) {
    final String currentRole =
        context.account.account?.roleId.trim().isNotEmpty == true
            ? context.account.account!.roleId.trim()
            : context.settings.onboardingRoleId;
    final List<ExpressionGroup> ordered = module.groups.toList(growable: false)
      ..sort((ExpressionGroup a, ExpressionGroup b) {
        final int ra = contentAudienceRank(a.audience, a.roleId, currentRole);
        final int rb = contentAudienceRank(b.audience, b.roleId, currentRole);
        return ra != rb ? ra - rb : a.order - b.order;
      });
    final List<ExpressionGroup> groups = ordered;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < groups.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpace.md),
          _ExpressionGroupCard(
            index: i + 1,
            group: groups[i],
            done: groups[i]
                .items
                .where((ContentItem it) => learning.isItemDone(it.id))
                .length,
          ),
        ],
      ],
    );
  }

  // --- 循声入胜 -------------------------------------------------------------

  Widget _guide(BuildContext context, GuideModule module) {
    final List<GuideScript> scripts = module.scripts.toList(growable: false)
      ..sort((GuideScript a, GuideScript b) => a.order - b.order);
    const List<String> kindOrder = <String>[
      'attraction',
      'specialty',
      'food',
      'craft',
      'service',
    ];
    final List<String> kinds = <String>[
      ...kindOrder
          .where((String k) => scripts.any((GuideScript s) => s.kind == k)),
      ...scripts
          .map((GuideScript s) => s.kind)
          .where((String k) => !kindOrder.contains(k))
          .toSet(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int k = 0; k < kinds.length; k++) ...<Widget>[
          if (k > 0) const SizedBox(height: AppSpace.lg),
          _GroupHeader(
            title: _guideKindLabel(context, kinds[k]),
            trailing:
                '${scripts.where((GuideScript s) => s.kind == kinds[k]).length} '
                '${context.t('board.unit.scripts')}',
          ),
          const SizedBox(height: AppSpace.sm),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
            child: Column(
              children: <Widget>[
                for (final (int i, GuideScript script) in scripts
                    .where((GuideScript s) => s.kind == kinds[k])
                    .indexed)
                  _GuideRow(
                    script: script,
                    showDivider: i <
                        scripts
                                .where((GuideScript s) => s.kind == kinds[k])
                                .length -
                            1,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // --- 声入人心 -------------------------------------------------------------

  List<Widget> _oral(BuildContext context, OralModule module) {
    final List<OralTask> random = module.byType('randomQa');
    final List<OralTask> guide = module.byType('guidePractice');
    final List<OralTask> itinerary = module.byType('itinerary');

    return <Widget>[
      _GroupHeader(
        title: context.t('oral.random'),
        trailing: '${random.length} ${context.t('board.unit.tasks')}',
      ),
      const SizedBox(height: AppSpace.sm),
      _OralCard(tasks: random),
      const SizedBox(height: AppSpace.lg),
      _GroupHeader(
        title: context.t('oral.guide'),
        trailing: '${guide.length} ${context.t('board.unit.tasks')}',
      ),
      const SizedBox(height: AppSpace.sm),
      _OralCard(tasks: guide),
      const SizedBox(height: AppSpace.lg),
      _GroupHeader(
        title: context.t('oral.itinerary'),
        trailing: '${itinerary.length} ${context.t('board.unit.tasks')}',
      ),
      const SizedBox(height: AppSpace.sm),
      _OralCard(tasks: itinerary),
    ];
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.tt.titleSmall?.copyWith(
              color: p.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Container(height: 1, color: p.lineSoft),
        ),
        const SizedBox(width: AppSpace.sm),
        Text(
          trailing,
          style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 表达组
// ---------------------------------------------------------------------------

class _ExpressionGroupCard extends StatelessWidget {
  const _ExpressionGroupCard({
    required this.index,
    required this.group,
    required this.done,
  });

  final int index;
  final ExpressionGroup group;
  final int done;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<ContentItem> items = group.items.toList(growable: false)
      ..sort((ContentItem a, ContentItem b) => a.order - b.order);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                '$index'.padLeft(2, '0'),
                style: context.tt.labelSmall?.copyWith(
                  color: p.inkMuted,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  localizedContentText(group.title, context.language),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              ContentAudienceTag(
                audience: group.audience,
                roleId: group.roleId,
              ),
              const SizedBox(width: AppSpace.xs),
              AppTag(
                label: levelRangeLabel(
                  context,
                  items.map((ContentItem it) => it.level),
                ),
                dense: true,
              ),
              const SizedBox(width: AppSpace.xs),
              Text(
                done > 0
                    ? '$done/${items.length}'
                    : '${items.length} ${context.t('board.unit.items')}',
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          for (int i = 0; i < items.length; i++)
            _ExpressionRow(
              item: items[i],
              showDivider: i < items.length - 1,
            ),
        ],
      ),
    );
  }
}

class _ExpressionRow extends StatelessWidget {
  const _ExpressionRow({required this.item, required this.showDivider});

  final ContentItem item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppHoverScale(
      hoverScale: 1.008,
      pressedScale: 0.994,
      child: InkWell(
        onTap: () => Routes.openExpression(context, item),
        borderRadius: BorderRadius.circular(AppRadius.md),
        focusColor: Colors.transparent,
        hoverColor: fade(p.primary, 0.035),
        splashColor: fade(p.primary, 0.08),
        highlightColor: fade(p.primary, 0.05),
        child: Container(
          decoration: BoxDecoration(
            border: showDivider
                ? Border(
                    bottom:
                        BorderSide(color: p.lineSoft, width: AppStroke.hair),
                  )
                : null,
          ),
          padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(item.text.zh, style: context.tt.titleMedium),
                    if (item.text.pinyin.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(
                        item.text.pinyin,
                        style: context.tt.bodySmall?.copyWith(
                          color: p.inkMuted,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              AppTag(label: item.level, dense: true),
              const SizedBox(width: AppSpace.xxs),
              Icon(Icons.chevron_right_rounded, size: 18, color: p.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 讲解与对话行
// ---------------------------------------------------------------------------

class _GuideRow extends StatelessWidget {
  const _GuideRow({required this.script, required this.showDivider});

  final GuideScript script;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final List<String> parts = <String>[
      if (_placeLabel(script.city).isNotEmpty) _placeLabel(script.city),
      '${script.sentences.length} ${context.t('board.unit.items')}',
      if (script.level.isNotEmpty) script.level,
    ];
    return AppListTile(
      title: localizedContentText(script.title, context.language),
      subtitle: parts.join(' · '),
      showDivider: showDivider,
      leading: GuideThumb(id: script.id, size: 48),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ContentAudienceTag(
            audience: script.audience,
            roleId: script.roleId,
          ),
          const SizedBox(width: AppSpace.xs),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: context.palette.inkMuted,
          ),
        ],
      ),
      onTap: () => Routes.openGuide(context, script),
    );
  }
}

String _placeLabel(String city) {
  switch (city.toLowerCase()) {
    case 'kualalumpur':
    case 'kuala lumpur':
      return '吉隆坡';
    case 'penang':
      return '槟城';
    case 'melaka':
      return '马六甲';
    case 'sabah':
      return '沙巴';
    case 'sarawak':
      return '砂拉越';
    case 'terengganu':
      return '登嘉楼';
    case 'kelantan':
      return '吉兰丹';
    default:
      return city;
  }
}

String _guideKindLabel(BuildContext context, String kind) {
  switch (kind) {
    case 'attraction':
    case 'specialty':
    case 'food':
    case 'craft':
    case 'service':
      return context.t('guide.kind.$kind');
    default:
      return kind;
  }
}

// ---------------------------------------------------------------------------
// 口语任务
// ---------------------------------------------------------------------------

class _OralCard extends StatelessWidget {
  const _OralCard({required this.tasks});

  final List<OralTask> tasks;

  @override
  Widget build(BuildContext context) {
    final String currentRole = currentContentRole(context);
    final List<OralTask> sorted = tasks.toList(growable: false)
      ..sort((OralTask a, OralTask b) {
        final int ra = contentAudienceRank(a.audience, a.roleId, currentRole);
        final int rb = contentAudienceRank(b.audience, b.roleId, currentRole);
        return ra != rb ? ra - rb : a.order - b.order;
      });
    if (sorted.isEmpty) {
      return const SizedBox.shrink();
    }
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < sorted.length; i++)
            AppListTile(
              title: sorted[i].prompt.zh,
              subtitle: _subtitle(context, sorted[i]),
              showDivider: i < sorted.length - 1,
              leading: Text(
                '${sorted[i].order}'.padLeft(2, '0'),
                style: context.tt.labelSmall?.copyWith(
                  color: context.palette.inkMuted,
                  letterSpacing: 1.2,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ContentAudienceTag(
                    audience: sorted[i].audience,
                    roleId: sorted[i].roleId,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: context.palette.inkMuted,
                  ),
                ],
              ),
              onTap: () => Routes.openOralTask(context, sorted[i]),
            ),
        ],
      ),
    );
  }

  String _subtitle(BuildContext context, OralTask task) {
    final List<String> parts = <String>[
      '${OralScorer.expectedSeconds(task)} ${context.t('oral.second')}',
    ];
    if (task.level.isNotEmpty) {
      parts.add(task.level);
    }
    if (!task.constraints.isEmpty) {
      parts.add(
        '${task.constraints.days} 天 · ${task.constraints.pax} 人',
      );
    }
    return parts.join(' · ');
  }
}

/// 板块底部的说明卡：图标 + 标题 + 一段话，用来交代这一块怎么用。
