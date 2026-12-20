import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/app_language.dart';
import '../../core/level_guide.dart';

import '../../content/content_models.dart';
import '../../content/content_purpose.dart';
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
import '../../design/widgets/content_audience_tag.dart';
import '../../design/widgets/purpose_note.dart';
import '../../design/widgets/app_hover_scale.dart';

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
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final LearningController learning = context.learning;
    final _Progress progress = _progressOf(learning, bundle);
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
                  _BoardHero(
                    board: board,
                    countLine: _countLine(context, bundle),
                    done: progress.done,
                    total: progress.total,
                  ),
                  const SizedBox(height: AppSpace.md),
                  PurposeNote(_boardPurpose(context, board)),
                  const SizedBox(height: AppSpace.xl),
                  ..._sections(context, bundle, learning),
                  const SizedBox(height: AppSpace.xl),
                  _NextStepCard(board: board),
                ],
              ),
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
        return '${bundle.dialogue.scenes.length} ${context.t('board.unit.scenes')}';
      case BoardId.oral:
        return '${bundle.oral.tasks.length} ${context.t('board.unit.tasks')}';
    }
  }

  String _boardPurpose(BuildContext context, BoardId board) {
    final String zh;
    final String en;
    final String ms;
    switch (board) {
      case BoardId.expressions:
        zh = '这一板块集中练能直接说出口的短句：逐句听、跟读，再按场景和岗位找到最贴近现场的一组。';
        en = 'Ready-to-use sentences for the front line: listen, shadow, then find the set closest to your role and setting.';
        ms = 'Ayat sedia guna untuk barisan hadapan: dengar, ikut sebut, kemudian cari set yang paling rapat dengan peranan dan situasi anda.';
        break;
      case BoardId.guide:
        zh = '这一板块练成段讲解：用中文把景点、美食与手艺的看点和来历讲清楚，适合带团与景点讲解。';
        en = 'Full spoken presentations: explain the highlight, story and practical details of places, food and crafts in Chinese.';
        ms = 'Pembentangan lisan penuh: terangkan tarikan, kisah dan maklumat praktikal tempat, makanan dan kraftangan dalam bahasa Cina.';
        break;
      case BoardId.dialogue:
        zh = '这一板块练一问一答：先听懂客人问什么，再比较不同答法，点气泡就能听示范。';
        en = 'Question-and-answer practice: understand the guest first, compare replies, then tap a bubble to hear the model.';
        ms = 'Latihan soal jawab: fahami tetamu dahulu, bandingkan jawapan, kemudian ketik gelembung untuk mendengar contoh.';
        break;
      case BoardId.oral:
        zh = '这一板块练独立开口：给自己录音并听回放，系统按要点覆盖和识别文字给出参考，不代替老师评分。';
        en = 'Independent speaking: record, play back and get a reference score from key points and an on-device transcript — not a teacher’s grade.';
        ms = 'Pertuturan bebas: rakam, main semula dan dapatkan skor rujukan daripada isi utama serta transkripsi pada peranti — bukan gred guru.';
        break;
    }
    switch (context.language) {
      case AppLanguage.zh:
        return zh;
      case AppLanguage.en:
        return en;
      case AppLanguage.ms:
        return ms;
    }
  }

  /// 已看过 / 总数：与进度页使用同一套 doneItems 前缀。
  _Progress _progressOf(LearningController learning, ContentBundle bundle) {
    switch (board) {
      case BoardId.expressions:
        final int total = bundle.expressions.itemCount;
        final int done = bundle.expressions.groups
            .expand((ExpressionGroup g) => g.items)
            .where((ContentItem i) => learning.isItemDone(i.id))
            .length;
        return _Progress(done.clamp(0, total), total);
      case BoardId.guide:
        final int total = bundle.guide.scripts.length;
        return _Progress(
          learning.doneItemsUnder('gd.').clamp(0, total),
          total,
        );
      case BoardId.dialogue:
        final int total = bundle.dialogue.scenes.length;
        return _Progress(
          learning.doneItemsUnder('dlg.').clamp(0, total),
          total,
        );
      case BoardId.oral:
        final Set<String> ids =
            bundle.oral.tasks.map((OralTask t) => t.id).toSet();
        final int done = ids.where(learning.isItemDone).length;
        return _Progress(done, ids.length);
    }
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
        return <Widget>[_dialogue(context, bundle.dialogue)];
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
        final int ra =
            contentAudienceRank(a.audience, a.roleId, currentRole);
        final int rb =
            contentAudienceRank(b.audience, b.roleId, currentRole);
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

  // --- 对答如流 -------------------------------------------------------------

  Widget _dialogue(BuildContext context, DialogueModule module) {
    final List<DialogueScene> scenes = module.scenes.toList(growable: false)
      ..sort((DialogueScene a, DialogueScene b) => a.order - b.order);
    final List<String> levels =
        scenes.map((DialogueScene s) => s.level).toSet().toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int l = 0; l < levels.length; l++) ...<Widget>[
          if (l > 0) const SizedBox(height: AppSpace.lg),
          _GroupHeader(
            title: _dialogueLevelLabel(context, levels[l]),
            trailing:
                '${scenes.where((DialogueScene s) => s.level == levels[l]).length} '
                '${context.t('board.unit.scenes')}',
          ),
          const SizedBox(height: AppSpace.sm),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
            child: Column(
              children: <Widget>[
                for (final (int i, DialogueScene scene) in scenes
                    .where((DialogueScene s) => s.level == levels[l])
                    .indexed)
                  _DialogueRow(
                    scene: scene,
                    showDivider: i <
                        scenes
                                .where(
                                    (DialogueScene s) => s.level == levels[l])
                                .length -
                            1,
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpace.md),
        _NoteCard(
          icon: Icons.swap_horiz_rounded,
          title: switch (context.language) {
            AppLanguage.zh => '一问多答',
            AppLanguage.en => 'One question, several replies',
            AppLanguage.ms => 'Satu soalan, beberapa jawapan',
          },
          body: switch (context.language) {
            AppLanguage.zh => '同一个问题常有不同的问法，回答也会随场合变化。'
                '详情页里左右并列的，就是这几种问法下都能用的答句；'
                '先把一种说顺，再换着说。',
            AppLanguage.en =>
              'One question can be asked in different ways, and the best reply changes with the situation. '
                  'The side-by-side replies in the detail page work across these phrasings; get one comfortable first, then vary it.',
            AppLanguage.ms =>
              'Satu soalan boleh ditanya dalam pelbagai cara, dan jawapan terbaik berubah mengikut keadaan. '
                  'Jawapan bersebelahan di halaman butiran sesuai untuk pelbagai cara ini; lancarkan satu dahulu, kemudian tukar.',
          },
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

class _Progress {
  const _Progress(this.done, this.total);

  final int done;
  final int total;
}

// ---------------------------------------------------------------------------
// 页首封面与站点衔接
// ---------------------------------------------------------------------------

class _BoardHero extends StatelessWidget {
  const _BoardHero({
    required this.board,
    required this.countLine,
    required this.done,
    required this.total,
  });

  final BoardId board;
  final String countLine;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double ratio = total == 0 ? 0 : (done / total).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        decoration: BoxDecoration(color: p.primary),
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -10,
              top: -28,
              child: ExcludeSemantics(
                child: Text(
                  '${board.index + 1}'.padLeft(2, '0'),
                  style: const TextStyle(
                    fontSize: 118,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -4,
                    color: Color(0x1AFFFFFF),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: p.onPrimary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _boardIcon(board),
                          size: 18,
                          color: p.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Text(
                          context.t('${board.l10nKey}.kicker'),
                          style: context.tt.labelSmall?.copyWith(
                            color: p.onPrimary.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Text(
                    context.t('${board.l10nKey}.title'),
                    style: context.tt.headlineLarge?.copyWith(
                      color: p.onPrimary,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    context.t('${board.l10nKey}.lead'),
                    style: context.tt.bodyMedium?.copyWith(
                      color: p.onPrimary.withValues(alpha: 0.86),
                      height: 1.65,
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          countLine,
                          style: context.tt.labelSmall?.copyWith(
                            color: p.onPrimary.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        context
                            .t('home.route.done')
                            .replaceAll('{done}', '$done')
                            .replaceAll('{total}', '$total'),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: SizedBox(
                      height: 5,
                      child: Stack(
                        children: <Widget>[
                          Container(
                            color: p.onPrimary.withValues(alpha: 0.22),
                          ),
                          FractionallySizedBox(
                            widthFactor: ratio,
                            child: Container(color: p.onPrimary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextStepCard extends StatelessWidget {
  const _NextStepCard({required this.board});

  final BoardId board;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final BoardId next =
        BoardId.values[(board.index + 1) % BoardId.values.length];
    return AppHoverScale(
      hoverScale: 1.012,
      pressedScale: 0.994,
      child: Material(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Routes.openBoard(context, next),
          focusColor: Colors.transparent,
          hoverColor: fade(p.primary, 0.04),
          splashColor: fade(p.primary, 0.08),
          highlightColor: fade(p.primary, 0.05),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(_boardIcon(next), size: 19, color: p.primary),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.t('board.next'),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkSecondary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.t('${next.l10nKey}.title'),
                        style: context.tt.titleMedium?.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_rounded, size: 20, color: p.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

IconData _boardIcon(BoardId board) {
  switch (board) {
    case BoardId.expressions:
      return Icons.chat_bubble_outline_rounded;
    case BoardId.guide:
      return Icons.headphones_rounded;
    case BoardId.dialogue:
      return Icons.forum_outlined;
    case BoardId.oral:
      return Icons.mic_none_rounded;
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

class _DialogueRow extends StatelessWidget {
  const _DialogueRow({required this.scene, required this.showDivider});

  final DialogueScene scene;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return AppListTile(
      title: localizedContentText(scene.title, context.language),
      subtitle: '${_dialogueTopicLabel(context, scene.topic)} · '
          '${scene.exchanges.length} ${context.t('board.unit.exchanges')}',
      showDivider: showDivider,
      leading: SceneThumb(topic: scene.topic, size: 48),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ContentAudienceTag(
            audience: scene.audience,
            roleId: scene.roleId,
          ),
          const SizedBox(width: AppSpace.xs),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: context.palette.inkMuted,
          ),
        ],
      ),
      onTap: () => Routes.openDialogue(context, scene),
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

String _dialogueLevelLabel(BuildContext context, String level) {
  return levelLabel(context, level);
}

String _dialogueTopicLabel(BuildContext context, String topic) {
  return sceneTopicName(topic, context.language);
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
    case 'checkin':
      return '入住';
    case 'room':
      return '客房';
    case 'dining':
      return '用餐';
    case 'shopping':
      return '购物';
    case 'pickup':
      return '接送';
    case 'taxi':
      return '打车';
    case 'clinic':
      return '看诊';
    case 'bank':
      return '银行';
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
    final String currentRole = currentContentRole(context);
    final List<OralTask> sorted = tasks.toList(growable: false)
      ..sort((OralTask a, OralTask b) {
        final int ra =
            contentAudienceRank(a.audience, a.roleId, currentRole);
        final int rb =
            contentAudienceRank(b.audience, b.roleId, currentRole);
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
