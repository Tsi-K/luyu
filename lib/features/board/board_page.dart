import 'package:flutter/material.dart';

import '../../core/app_scope.dart';

import '../../content/content_models.dart';
import '../../content/guide_photo.dart';
import '../../content/scene_photo.dart';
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
import '../../design/widgets/section_header.dart';

/// 板块页：一个板块 = 一组同类练习，入口在首页四宫格。
///
/// 页面只负责「列出来」，具体的一条内容交给详情页；这样四板块共用一套
/// 导航与版式，后面加板块时不用复制页面。
class BoardPage extends StatelessWidget {
  const BoardPage({super.key, required this.board});

  final BoardId board;

  @override
  Widget build(BuildContext context) {
    final ContentBundle bundle = ContentScope.of(context).bundle;
    return Scaffold(
      backgroundColor: context.palette.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              back: true,
              eyebrow: context.t('${board.l10nKey}.kicker'),
              title: context.t('${board.l10nKey}.title'),
              subtitle: _countLine(context, bundle),
            ),
            Expanded(
              child: AppScrollView(children: _sections(context, bundle)),
            ),
          ],
        ),
      ),
    );
  }

  String _countLine(BuildContext context, ContentBundle bundle) {
    switch (board) {
      case BoardId.expressions:
        return '${bundle.expressions.itemCount} ${context.t('board.unit.items')}';
      case BoardId.guide:
        return '${bundle.guide.scripts.length} ${context.t('board.unit.scripts')}';
      case BoardId.dialogue:
        return '${bundle.dialogue.exchangeCount} ${context.t('board.unit.exchanges')}';
      case BoardId.oral:
        return '${bundle.oral.tasks.length} ${context.t('board.unit.tasks')}';
    }
  }

  List<Widget> _sections(BuildContext context, ContentBundle bundle) {
    final List<Widget> lead = <Widget>[
      Text(
        context.t('${board.l10nKey}.lead'),
        style: context.tt.bodyMedium?.copyWith(
          color: context.palette.inkSecondary,
          height: 1.6,
        ),
      ),
      const SizedBox(height: AppSpace.lg),
    ];

    switch (board) {
      case BoardId.expressions:
        return <Widget>[...lead, _expressions(context, bundle.expressions)];
      case BoardId.guide:
        return <Widget>[...lead, _guide(context, bundle.guide)];
      case BoardId.dialogue:
        return <Widget>[...lead, _dialogue(context, bundle.dialogue)];
      case BoardId.oral:
        return <Widget>[...lead, ..._oral(context, bundle.oral)];
    }
  }

  // --- 先声夺人 -------------------------------------------------------------

  Widget _expressions(BuildContext context, ExpressionModule module) {
    final List<ExpressionGroup> groups = module.groups.toList(growable: false)
      ..sort((ExpressionGroup a, ExpressionGroup b) => a.order - b.order);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < groups.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpace.md),
          _ExpressionGroupCard(index: i + 1, group: groups[i]),
        ],
      ],
    );
  }

  // --- 循声入胜 -------------------------------------------------------------

  Widget _guide(BuildContext context, GuideModule module) {
    final List<GuideScript> scripts = module.scripts.toList(growable: false)
      ..sort((GuideScript a, GuideScript b) => a.order - b.order);
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < scripts.length; i++)
            _GuideRow(
              script: scripts[i],
              showDivider: i < scripts.length - 1,
            ),
        ],
      ),
    );
  }

  // --- 对答如流 -------------------------------------------------------------

  Widget _dialogue(BuildContext context, DialogueModule module) {
    final List<DialogueScene> scenes = module.scenes.toList(growable: false)
      ..sort((DialogueScene a, DialogueScene b) => a.order - b.order);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < scenes.length; i++)
                _DialogueRow(
                  scene: scenes[i],
                  showDivider: i < scenes.length - 1,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        _NoteCard(
          icon: Icons.swap_horiz_rounded,
          title: '一问多答',
          body: '同一个问题常有不同的问法，回答也会随场合变化。'
              '详情页里左右并列的，就是这几种问法下都能用的答句；'
              '先把一种说顺，再换着说。',
        ),
      ],
    );
  }

  // --- 声入人心 -------------------------------------------------------------

  List<Widget> _oral(BuildContext context, OralModule module) {
    final List<OralTask> random = module.byType('randomQa');
    final List<OralTask> guide = module.byType('guidePractice');
    final List<OralTask> itinerary = module.byType('itinerary');

    return <Widget>[
      SectionHeader(
        title: context.t('oral.random'),
        subtitle: '${random.length} ${context.t('board.unit.tasks')}',
      ),
      _OralCard(tasks: random),
      const SizedBox(height: AppSpace.section),
      SectionHeader(
        title: context.t('oral.guide'),
        subtitle: '${guide.length} ${context.t('board.unit.tasks')}',
      ),
      _OralCard(tasks: guide),
      const SizedBox(height: AppSpace.section),
      SectionHeader(
        title: context.t('oral.itinerary'),
        subtitle: '${itinerary.length} ${context.t('board.unit.tasks')}',
      ),
      _OralCard(tasks: itinerary),
    ];
  }
}

// ---------------------------------------------------------------------------
// 表达组
// ---------------------------------------------------------------------------

class _ExpressionGroupCard extends StatelessWidget {
  const _ExpressionGroupCard({required this.index, required this.group});

  final int index;
  final ExpressionGroup group;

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
                  group.title.zh,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${items.length} ${context.t('board.unit.items')}',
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
    return InkWell(
      onTap: () => Routes.openExpression(context, item),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        decoration: BoxDecoration(
          border: showDivider
              ? Border(
                  bottom: BorderSide(color: p.lineSoft, width: AppStroke.hair),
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
    return AppListTile(
      title: script.title.zh,
      subtitle:
          '${script.kind != 'attraction' ? context.t('board.guide.title') : context.t('detail.scriptOf')}'
          ' · ${_cityLabel(context, script.city)} · '
          '${script.sentences.length} ${context.t('board.unit.items')}',
      showDivider: showDivider,
      leading: GuideThumb(id: script.id, size: 48),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: context.palette.inkMuted,
      ),
      onTap: () => Routes.openGuide(context, script),
    );
  }

  String _cityLabel(BuildContext context, String city) {
    switch (city) {
      case 'kualalumpur':
        return '吉隆坡';
      case 'penang':
        return '槟城';
      case 'melaka':
        return '马六甲';
      default:
        return city;
    }
  }
}

class _DialogueRow extends StatelessWidget {
  const _DialogueRow({required this.scene, required this.showDivider});

  final DialogueScene scene;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return AppListTile(
      title: scene.title.zh,
      subtitle: '${scene.exchanges.length} '
          '${context.t('board.unit.exchanges')}',
      showDivider: showDivider,
      leading: SceneThumb(topic: scene.topic, size: 48),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: context.palette.inkMuted,
      ),
      onTap: () => Routes.openDialogue(context, scene),
    );
  }
}

/// 对话主题的中文标签。主题是内容契约里的固定枚举，所以写在 UI 侧即可。
String dialogueTopicLabel(String topic) {
  switch (topic) {
    case 'directions':
      return '问路';
    case 'payment':
      return '付款';
    case 'time':
      return '时间';
    case 'food':
      return '点菜';
    default:
      return topic;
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
    final List<OralTask> sorted = tasks.toList(growable: false)
      ..sort((OralTask a, OralTask b) => a.order - b.order);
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
              trailing: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: context.palette.inkMuted,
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
class _NoteCard extends StatelessWidget {
  const _NoteCard(
      {required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: context.palette.accentSoft,
              borderRadius: AppRadius.rSm,
            ),
            child: Icon(icon, size: 20, color: context.palette.accent),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: context.tt.titleSmall?.copyWith(
                    color: context.palette.ink,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  body,
                  style: context.tt.bodySmall?.copyWith(
                    color: context.palette.inkMuted,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
