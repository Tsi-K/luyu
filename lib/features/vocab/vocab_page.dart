import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../core/router.dart';
import '../../data/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_empty_state.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_progress.dart';
import '../../design/widgets/app_tag.dart';
import '../follow_read/follow_read_bar.dart';

/// 生词卡：翻牌记忆，一次一张，进度可见。
///
/// 交互取舍：不做左右滑卡（与返回手势冲突），改为两个明确按钮
/// 「再练一次 / 认识了」，让非母语学习者每一步都知道会发生什么。
class VocabPage extends StatefulWidget {
  const VocabPage({super.key, this.sceneId, this.review = false});

  final String? sceneId;

  /// true = 只复习今天到期的生词（SRS 队列）；false = 浏览全部词表。
  final bool review;

  @override
  State<VocabPage> createState() => _VocabPageState();
}

class _VocabPageState extends State<VocabPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
  );

  int _index = 0;
  int _known = 0;
  bool _finished = false;

  List<Vocab> _allCards() {
    final ContentBundle bundle = ContentScope.of(context).bundle;
    return bundle.lexicon.entries
        .map((LexiconEntry e) => Vocab(
              id: e.id,
              zh: e.zh,
              pinyin: e.pinyin,
              pos: e.pos.isEmpty ? '词' : e.pos,
              en: e.en,
              ms: e.ms,
              exampleZh: e.example,
              exampleEn: '',
              exampleMs: '',
              sceneId: e.refId,
            ))
        .toList(growable: false);
  }

  List<Vocab> _cardsOf() {
    final List<Vocab> all = _allCards();
    if (!widget.review) {
      return all;
    }
    final Set<String> due = context.learning.dueVocabIds.toSet();
    final List<Vocab> queue =
        all.where((Vocab v) => due.contains(v.id)).toList(growable: false);
    return queue.isEmpty ? all : queue;
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_flip.isAnimating) {
      return;
    }
    if (_flip.value < 0.5) {
      _flip.forward();
    } else {
      _flip.reverse();
    }
  }

  void _next({required bool known}) {
    final List<Vocab> cards = _cardsOf();
    if (_index < cards.length) {
      final Vocab v = cards[_index];
      if (widget.review) {
        context.learning.reviewVocab(v.id, known: known);
      } else if (known) {
        context.learning.saveVocab(v.id);
      }
    }
    if (known) {
      _known += 1;
    }
    if (_index >= cards.length - 1) {
      setState(() => _finished = true);
      return;
    }
    setState(() {
      _index += 1;
      _flip.value = 0;
    });
  }

  void _restart() {
    setState(() {
      _index = 0;
      _finished = false;
      _flip.value = 0;
    });
  }

  Future<void> _openPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => const _VocabPickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<Vocab> cards = _cardsOf();

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('vocab.title'),
              subtitle: widget.sceneId == null
                  ? (widget.review
                      ? '${context.learning.dueVocabCount} ${context.t('vocab.dueSuffix')}'
                      : '${cards.length} ${context.t('common.words')}')
                  : null,
              back: true,
              border: false,
              actions: <Widget>[
                if (!widget.review && context.learning.dueVocabCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.sm),
                    child: AppButton(
                      label:
                          '${context.t('vocab.reviewStart')} ${context.learning.dueVocabCount}',
                      icon: Icons.replay_circle_filled_rounded,
                      variant: AppButtonVariant.outline,
                      size: AppButtonSize.sm,
                      onPressed: () => Routes.openVocabReview(context),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: AppSpace.sm),
                  child: AppButton(
                    label: context.t('vocab.add'),
                    icon: Icons.playlist_add_rounded,
                    variant: AppButtonVariant.outline,
                    size: AppButtonSize.sm,
                    onPressed: _openPicker,
                  ),
                ),
              ],
            ),
            Expanded(
              child: cards.isEmpty
                  ? AppEmptyState(
                      title: context.t('course.empty'),
                      message: context.t('course.emptyHint'),
                    )
                  : _finished
                      ? _FinishedView(
                          known: _known,
                          total: cards.length,
                          onRestart: _restart,
                        )
                      : AppScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpace.page,
                            AppSpace.xs,
                            AppSpace.page,
                            AppSpace.xl,
                          ),
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: AppProgressBar(
                                    value: (_index + 1) / cards.length,
                                    height: 5,
                                    color: p.primary,
                                  ),
                                ),
                                const SizedBox(width: AppSpace.md),
                                Text(
                                  '${_index + 1} / ${cards.length}',
                                  style: context.tt.labelSmall?.copyWith(
                                    color: p.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpace.lg),
                            GestureDetector(
                              onTap: _toggle,
                              child: _FlipCard(
                                animation: _flip,
                                vocab: cards[_index],
                                saved:
                                    context.learning.isSaved(cards[_index].id),
                              ),
                            ),
                            const SizedBox(height: AppSpace.md),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                context.t('follow.training'),
                                style: context.tt.labelSmall?.copyWith(
                                  color: p.inkMuted,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            FollowReadBar(
                              key:
                                  ValueKey<String>('vocab-${cards[_index].id}'),
                              target: cards[_index].zh,
                              mediaId: cards[_index].id,
                              sample: cards[_index].zh,
                              showTarget: false,
                              dense: true,
                            ),
                            const SizedBox(height: AppSpace.xs),
                            Center(
                              child: Text(
                                context.t('vocab.tap'),
                                style: context.tt.labelSmall?.copyWith(
                                  color: p.inkMuted,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpace.xl),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: AppButton(
                                    label: context.t('vocab.review'),
                                    icon: Icons.replay_rounded,
                                    variant: AppButtonVariant.outline,
                                    onPressed: () => _next(known: false),
                                  ),
                                ),
                                const SizedBox(width: AppSpace.md),
                                Expanded(
                                  child: AppButton(
                                    label: context.t('vocab.known'),
                                    icon: Icons.check_rounded,
                                    onPressed: () => _next(known: true),
                                  ),
                                ),
                              ],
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

class _FlipCard extends StatelessWidget {
  const _FlipCard({
    required this.animation,
    required this.vocab,
    required this.saved,
  });

  final Animation<double> animation;
  final Vocab vocab;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? _) {
        final double angle = animation.value * math.pi;
        final bool showBack = animation.value > 0.5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle),
          child: showBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(math.pi),
                  child: _BackFace(vocab: vocab, saved: saved),
                )
              : _FrontFace(vocab: vocab),
        );
      },
    );
  }
}

class _FrontFace extends StatelessWidget {
  const _FrontFace({required this.vocab});

  final Vocab vocab;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.xl,
        vertical: AppSpace.x5l,
      ),
      elevated: true,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: <Widget>[
            AppTag(
                label: vocab.pos, dense: true, icon: Icons.translate_rounded),
            const SizedBox(height: AppSpace.xl),
            Text(
              vocab.zh,
              textAlign: TextAlign.center,
              style: context.tt.displaySmall?.copyWith(
                fontSize: 46,
                height: 1.35,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              vocab.pinyin,
              textAlign: TextAlign.center,
              style: context.tt.titleSmall?.copyWith(
                color: p.clay,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackFace extends StatelessWidget {
  const _BackFace({required this.vocab, required this.saved});

  final Vocab vocab;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.xl),
      elevated: true,
      tone: AppCardTone.muted,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  vocab.zh,
                  style: context.tt.headlineSmall?.copyWith(letterSpacing: 1.5),
                ),
                const SizedBox(width: AppSpace.sm),
                Text(
                  vocab.pinyin,
                  style: context.tt.labelMedium?.copyWith(color: p.clay),
                ),
                const Spacer(),
                if (saved)
                  Icon(Icons.bookmark_rounded, size: 18, color: p.primary),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              vocab.meaning(context.language),
              style: context.tt.titleMedium?.copyWith(height: 1.6),
            ),
            const SizedBox(height: AppSpace.lg),
            Container(height: AppStroke.hair, color: p.line),
            const SizedBox(height: AppSpace.lg),
            Text(
              context.t('vocab.example').toUpperCase(),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              vocab.exampleZh,
              style: context.tt.bodyLarge?.copyWith(height: 1.8, fontSize: 17),
            ),
            const SizedBox(height: 6),
            Text(
              vocab.example(context.language),
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FinishedView extends StatelessWidget {
  const _FinishedView({
    required this.known,
    required this.total,
    required this.onRestart,
  });

  final int known;
  final int total;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppProgressRing(
              value: total == 0 ? 0.0 : known / total,
              size: 108,
              strokeWidth: 6,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    '$known',
                    style: context.tt.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: p.primary,
                    ),
                  ),
                  Text(
                    '/ $total',
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.xl),
            Text(
              '这一组生词过完了',
              style: context.tt.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              '已收藏 $known 张卡片，随时可以在「我的」里回看。',
              style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.xl),
            AppButton(
              label: context.t('quiz.again'),
              icon: Icons.replay_rounded,
              variant: AppButtonVariant.outline,
              onPressed: onRestart,
            ),
          ],
        ),
      ),
    );
  }
}

/// 收录词语：从全量词表里挑选，点一下即加入生词本。
class _VocabPickerSheet extends StatefulWidget {
  const _VocabPickerSheet();

  @override
  State<_VocabPickerSheet> createState() => _VocabPickerSheetState();
}

class _VocabPickerSheetState extends State<_VocabPickerSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Vocab> _filtered() {
    final List<Vocab> all = ContentScope.of(context)
        .bundle
        .lexicon
        .entries
        .map((LexiconEntry e) => Vocab(
              id: e.id,
              zh: e.zh,
              pinyin: e.pinyin,
              pos: e.pos.isEmpty ? '词' : e.pos,
              en: e.en,
              ms: e.ms,
              exampleZh: e.example,
              exampleEn: '',
              exampleMs: '',
              sceneId: e.refId,
            ))
        .toList(growable: false);
    final String q = _controller.text.trim().toLowerCase();
    if (q.isEmpty) {
      return all;
    }
    return all
        .where((Vocab v) =>
            v.zh.contains(q) ||
            v.en.toLowerCase().contains(q) ||
            v.ms.toLowerCase().contains(q) ||
            v.pinyin.toLowerCase().contains(q))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppLanguage lang = context.language;
    final LearningController learning = context.learning;
    final List<Vocab> list = _filtered();

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Material(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: Column(
              children: <Widget>[
                Container(
                  margin: const EdgeInsets.only(top: AppSpace.sm),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.xl,
                    AppSpace.md,
                    AppSpace.md,
                    AppSpace.sm,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              context.t('vocab.add'),
                              style: context.tt.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.t('vocab.addHint'),
                              style: context.tt.bodySmall
                                  ?.copyWith(color: p.inkMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.sm,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.search_rounded, size: 18, color: p.inkMuted),
                        const SizedBox(width: AppSpace.sm),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            onChanged: (_) => setState(() {}),
                            style: context.tt.bodyMedium,
                            cursorColor: p.primary,
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: context.t('vocab.searchHint'),
                              hintStyle: context.tt.bodyMedium
                                  ?.copyWith(color: p.inkMuted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Expanded(
                  child: list.isEmpty
                      ? Center(
                          child: Text(
                            context.t('vocab.noMatch'),
                            style: context.tt.bodyMedium
                                ?.copyWith(color: p.inkMuted),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpace.xl,
                            AppSpace.xs,
                            AppSpace.xl,
                            AppSpace.lg,
                          ),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            thickness: AppStroke.hair,
                            color: p.lineSoft,
                          ),
                          itemBuilder: (BuildContext context, int i) {
                            final Vocab v = list[i];
                            final bool saved = learning.isSaved(v.id);
                            return InkWell(
                              onTap:
                                  saved ? null : () => learning.saveVocab(v.id),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpace.md,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            v.zh,
                                            style: context.tt.bodyLarge,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            v.pinyin,
                                            style: context.tt.bodySmall
                                                ?.copyWith(color: p.inkMuted),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${v.pos} ${v.meaning(lang)}',
                                            style:
                                                context.tt.bodySmall?.copyWith(
                                              color: p.inkSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      saved
                                          ? Icons.check_circle_rounded
                                          : Icons.add_circle_outline_rounded,
                                      color: saved ? p.primary : p.inkMuted,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
