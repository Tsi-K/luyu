import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../data/models.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_progress.dart';
import '../../design/widgets/app_tag.dart';
import '../follow_read/follow_read_bar.dart';
import 'vocab_l10n.dart';

/// 生词页的三种使用场景。
enum VocabPageMode {
  /// 生词本 / 词库浏览：顶部有显眼的「开始学词」入口，可翻看全部词库。
  library,

  /// 今日到期复习：只过已收藏、未掌握且到期日不晚于今天的词。
  review,

  /// 从头学词：先过全部待学词，再回看已掌握词；空词库引导先收词。
  study,
}

/// 生词卡：翻牌记忆，一次一张，进度可见。
///
/// 交互取舍：
///   * 不做左右滑卡（与返回手势冲突），用底部两个明确按钮自评。
///   * 「未收藏」的词点「认识了」只翻到下一张，不写入生词本；想学就点
///     「还不熟，加入生词本」或「收藏」。
///   * 「已收藏」的词自评只更新掌握度：记住了升一级、到 4 级掌握并退出
///     待学/到期队列；还不熟退回 0 级、当天重新到期。
class VocabPage extends StatefulWidget {
  const VocabPage({
    super.key,
    this.sceneId,
    this.review = false,
    this.study = false,
    this.openPickerOnStart = false,
  }) : assert(!(review && study), 'review 与 study 不能同时为 true');

  final String? sceneId;

  /// true = 只复习今天到期的生词（SRS 队列）。
  final bool review;

  /// true = 从头开始一轮学词（待学词优先，随后回看已掌握词）。
  final bool study;

  /// 进入页面后自动打开「收录词语」面板（空词库引导 / 深链用）。
  final bool openPickerOnStart;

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
  bool _didInit = false;

  /// 复习 / 学词模式的队列快照：一轮进行中不因自评后的队列变化而跳卡。
  List<String> _queueIds = const <String>[];

  VocabPageMode get _mode {
    if (widget.study) {
      return VocabPageMode.study;
    }
    if (widget.review) {
      return VocabPageMode.review;
    }
    return VocabPageMode.library;
  }

  Vocab _fromEntry(LexiconEntry e) {
    return Vocab(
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
    );
  }

  List<Vocab> _allCards() {
    final ContentBundle bundle = ContentScope.of(context).bundle;
    return bundle.lexicon.entries
        .map((LexiconEntry e) => _fromEntry(e))
        .toList(growable: false);
  }

  List<Vocab> _sessionCards() {
    if (_queueIds.isEmpty) {
      return const <Vocab>[];
    }
    final Map<String, Vocab> byId = <String, Vocab>{
      for (final LexiconEntry e
          in ContentScope.of(context).bundle.lexicon.entries)
        e.id: _fromEntry(e),
    };
    return _queueIds
        .map((String id) => byId[id])
        .whereType<Vocab>()
        .toList(growable: false);
  }

  List<String> _currentQueue() {
    final LearningController learning = context.learning;
    switch (_mode) {
      case VocabPageMode.library:
        return const <String>[];
      case VocabPageMode.review:
        return learning.dueVocabIds;
      case VocabPageMode.study:
        return learning.studyVocabIds;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) {
      return;
    }
    _didInit = true;
    if (_mode != VocabPageMode.library) {
      _queueIds = _currentQueue();
    }
    if (widget.openPickerOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openPicker();
        }
      });
    }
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
    final LearningController learning = context.learning;
    final List<Vocab> cards =
        _mode == VocabPageMode.library ? _allCards() : _sessionCards();
    if (_index < cards.length) {
      final Vocab v = cards[_index];
      if (_mode == VocabPageMode.library) {
        if (learning.isSaved(v.id)) {
          learning.reviewVocab(v.id, known: known);
        } else if (!known) {
          // 用户明确表达「还不熟，要学」，才主动收进生词本。
          learning.saveVocab(v.id);
        }
        // 未收藏 + 认识了：不写入任何生词本 / SRS 状态，只翻到下一张。
      } else {
        // review / study 队列都来自已收藏的词；reviewVocab 对未收藏 id 不生效。
        learning.reviewVocab(v.id, known: known);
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
      if (_mode != VocabPageMode.library) {
        _queueIds = _currentQueue();
      }
      _index = 0;
      _known = 0;
      _finished = false;
      _flip.value = 0;
    });
  }

  void _toggleSaved(Vocab vocab) {
    final LearningController learning = context.learning;
    if (learning.isSaved(vocab.id)) {
      learning.toggleSaved(vocab.id);
    } else {
      learning.saveVocab(vocab.id);
    }
  }

  Future<void> _openPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => const _VocabPickerSheet(),
    );
    if (!mounted) {
      return;
    }
    // 空词库先收词再回来：如果队列还是空的，就按最新收藏重新组队；
    // 已经在学的一轮保持原队列快照，不打断进度。
    if (_mode != VocabPageMode.library && _queueIds.isEmpty) {
      setState(() {
        _queueIds = _currentQueue();
        _index = 0;
        _known = 0;
        _finished = false;
        _flip.value = 0;
      });
    }
  }

  void _openStudy({bool replace = false}) {
    final MaterialPageRoute<void> route = MaterialPageRoute<void>(
      builder: (BuildContext context) => const VocabPage(study: true),
      settings: const RouteSettings(name: 'vocab-study'),
    );
    final NavigatorState navigator = Navigator.of(context);
    if (replace) {
      navigator.pushReplacement<void, void>(route);
    } else {
      navigator.push<void>(route);
    }
  }

  void _openReview() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const VocabPage(review: true),
        settings: const RouteSettings(name: 'vocab-review'),
      ),
    );
  }

  void _openLibraryReplacing() {
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const VocabPage(),
        settings: const RouteSettings(name: 'vocab'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final LearningController learning = context.learning;
    final VocabPageMode mode = _mode;
    final List<Vocab> cards =
        mode == VocabPageMode.library ? _allCards() : _sessionCards();

    final String title = mode == VocabPageMode.study
        ? vocabT(context, 'vocab.study.start')
        : context.t('vocab.title');
    final String subtitle;
    if (mode == VocabPageMode.review) {
      subtitle = '${learning.dueVocabCount} ${context.t('vocab.dueSuffix')}';
    } else {
      subtitle = vocabTn(
        context,
        'vocab.study.summary',
        <String, String>{
          'learning': '${learning.learningVocabCount}',
          'due': '${learning.dueVocabCount}',
        },
      );
    }

    return AppCompactScope(
      child: Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: title,
              subtitle: widget.sceneId == null ? subtitle : null,
              back: true,
              border: false,
              actions: <Widget>[
                if (mode == VocabPageMode.library && learning.dueVocabCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.sm),
                    child: AppButton(
                      key: const ValueKey<String>('vocab.reviewButton'),
                      label:
                          '${context.t('vocab.reviewStart')} ${learning.dueVocabCount}',
                      icon: Icons.replay_circle_filled_rounded,
                      variant: AppButtonVariant.outline,
                      size: AppButtonSize.sm,
                      onPressed: _openReview,
                    ),
                  ),
                if (mode == VocabPageMode.library)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.sm),
                    child: AppButton(
                      key: const ValueKey<String>('vocab.addButton'),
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
              child: mode == VocabPageMode.library
                  ? _buildLibrary(context, learning, cards)
                  : _buildSession(context, learning, cards),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildLibrary(
    BuildContext context,
    LearningController learning,
    List<Vocab> cards,
  ) {
    final AppPalette p = context.palette;
    if (cards.isEmpty) {
      return _VocabEmptyView(
        title: vocabT(context, 'vocab.study.emptyTitle'),
        message: vocabT(context, 'vocab.study.emptyMessage'),
        actionLabel: vocabT(context, 'vocab.study.collect'),
        actionKey: const ValueKey<String>('vocab.emptyCollect'),
        onAction: _openPicker,
      );
    }
    if (_finished) {
      return _FinishedView(
        known: _known,
        total: cards.length,
        onRestart: _restart,
        onDone: _done,
      );
    }
    final Vocab current = cards[_index];
    final bool saved = learning.isSaved(current.id);
    return AppScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.xs,
        AppSpace.page,
        AppSpace.xl,
      ),
      children: <Widget>[
        _StudyBanner(
          savedCount: learning.savedCount,
          learningCount: learning.learningVocabCount,
          dueCount: learning.dueVocabCount,
          onStart: () => _openStudy(),
          onCollect: _openPicker,
        ),
        const SizedBox(height: AppSpace.lg),
        _ProgressHeader(
          value: (_index + 1) / cards.length,
          label: '${_index + 1} / ${cards.length}',
          color: p.primary,
        ),
        const SizedBox(height: AppSpace.md),
        _CardStatusRow(
          vocabId: current.id,
          allowToggle: true,
          onToggle: () => _toggleSaved(current),
        ),
        const SizedBox(height: AppSpace.sm),
        _FlipArea(
          key: ValueKey<String>('vocab.flip.${current.id}'),
          animation: _flip,
          vocab: current,
          saved: saved,
          onTap: _toggle,
        ),
        const SizedBox(height: AppSpace.md),
        _PronunciationBlock(vocab: current),
        const SizedBox(height: AppSpace.xs),
        _HintText(
          saved
              ? vocabT(context, 'vocab.study.savedHint')
              : vocabT(context, 'vocab.study.knownHint'),
        ),
        const SizedBox(height: AppSpace.xl),
        Row(
          children: <Widget>[
            Expanded(
              child: AppButton(
                key: const ValueKey<String>('vocab.library.again'),
                label: saved
                    ? context.t('vocab.review')
                    : vocabT(context, 'vocab.study.addAndNext'),
                icon:
                    saved ? Icons.replay_rounded : Icons.bookmark_add_outlined,
                variant: AppButtonVariant.outline,
                onPressed: () => _next(known: false),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: AppButton(
                key: const ValueKey<String>('vocab.library.known'),
                label: context.t('vocab.known'),
                icon: Icons.check_rounded,
                onPressed: () => _next(known: true),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSession(
    BuildContext context,
    LearningController learning,
    List<Vocab> cards,
  ) {
    final AppPalette p = context.palette;
    if (cards.isEmpty) {
      if (_mode == VocabPageMode.review && learning.savedCount > 0) {
        return _NoDueView(
          onStartStudy: () => _openStudy(replace: true),
          onBrowse: _openLibraryReplacing,
        );
      }
      return _VocabEmptyView(
        title: vocabT(context, 'vocab.study.emptyTitle'),
        message: vocabT(context, 'vocab.study.emptyMessage'),
        actionLabel: vocabT(context, 'vocab.study.collect'),
        actionKey: const ValueKey<String>('vocab.emptyCollect'),
        onAction: _openPicker,
      );
    }
    if (_finished) {
      return _FinishedView(
        known: _known,
        total: cards.length,
        onRestart: _restart,
        onDone: _done,
      );
    }
    final Vocab current = cards[_index];
    return AppScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.xs,
        AppSpace.page,
        AppSpace.xl,
      ),
      children: <Widget>[
        _ProgressHeader(
          value: (_index + 1) / cards.length,
          label: '${_index + 1} / ${cards.length}',
          color: p.primary,
        ),
        const SizedBox(height: AppSpace.md),
        _CardStatusRow(
          vocabId: current.id,
          allowToggle: false,
          onToggle: null,
        ),
        const SizedBox(height: AppSpace.sm),
        _FlipArea(
          key: ValueKey<String>('vocab.flip.${current.id}'),
          animation: _flip,
          vocab: current,
          saved: true,
          onTap: _toggle,
        ),
        const SizedBox(height: AppSpace.md),
        _PronunciationBlock(vocab: current),
        const SizedBox(height: AppSpace.xs),
        _HintText(vocabT(context, 'vocab.study.selfCheck')),
        const SizedBox(height: AppSpace.xl),
        Row(
          children: <Widget>[
            Expanded(
              child: AppButton(
                key: const ValueKey<String>('vocab.session.again'),
                label: vocabT(context, 'vocab.study.again'),
                icon: Icons.replay_rounded,
                variant: AppButtonVariant.outline,
                onPressed: () => _next(known: false),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: AppButton(
                key: const ValueKey<String>('vocab.session.known'),
                label: context.t('vocab.known'),
                icon: Icons.check_rounded,
                onPressed: () => _next(known: true),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _done() {
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      _restart();
    }
  }
}

/// 顶部主行动：开始一轮学词；空词库时改为引导先收词。
class _StudyBanner extends StatelessWidget {
  const _StudyBanner({
    required this.savedCount,
    required this.learningCount,
    required this.dueCount,
    required this.onStart,
    required this.onCollect,
  });

  final int savedCount;
  final int learningCount;
  final int dueCount;
  final VoidCallback onStart;
  final VoidCallback onCollect;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool isEmpty = savedCount == 0;
    final String summary = isEmpty
        ? vocabT(context, 'vocab.study.homeEmpty')
        : learningCount == 0
            ? vocabTn(
                context,
                'vocab.study.masteredSummary',
                <String, String>{'n': '$savedCount'},
              )
            : vocabTn(
                context,
                'vocab.study.summary',
                <String, String>{
                  'learning': '$learningCount',
                  'due': '$dueCount',
                },
              );
    return AppCard(
      key: const ValueKey<String>('vocab.studyBanner'),
      padding: EdgeInsets.all(AppDensity.of(context).cardPaddingTight),
      tone: AppCardTone.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: p.primary,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  Icons.school_rounded,
                  size: 22,
                  color: p.onPrimary,
                ),
              ),
              SizedBox(
                width: AppDensity.of(context).compact
                    ? AppSpace.sm
                    : AppSpace.md,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vocabT(context, 'vocab.study.kicker'),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vocabT(context, 'vocab.study.start'),
                      style: context.tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      vocabT(context, 'vocab.study.lead'),
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      summary,
                      style: context.tt.labelSmall?.copyWith(
                        color: p.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(
            height: AppDensity.of(context).compact ? AppSpace.sm : AppSpace.md,
          ),
          AppButton(
            key: ValueKey<String>(
              isEmpty ? 'vocab.emptyCollect' : 'vocab.studyStart',
            ),
            label: isEmpty
                ? vocabT(context, 'vocab.study.collect')
                : vocabT(context, 'vocab.study.start'),
            icon: isEmpty ? Icons.playlist_add_rounded : Icons.school_rounded,
            expand: true,
            onPressed: isEmpty ? onCollect : onStart,
          ),
        ],
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({
    required this.value,
    required this.label,
    required this.color,
  });

  final double value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        Expanded(
          child: AppProgressBar(
            value: value,
            height: 5,
            color: color,
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Text(
          label,
          style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
        ),
      ],
    );
  }
}

/// 当前词的状态标签 +（词库浏览时）显式的收藏 / 移出按钮。
class _CardStatusRow extends StatelessWidget {
  const _CardStatusRow({
    required this.vocabId,
    required this.allowToggle,
    required this.onToggle,
  });

  final String vocabId;
  final bool allowToggle;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final LearningController learning = context.learning;
    final VocabStatus status = learning.vocabStatus(vocabId);
    final bool saved = status != VocabStatus.uncollected;
    return Row(
      children: <Widget>[
        _StatusPill(status: status, due: learning.isDue(vocabId)),
        const Spacer(),
        if (allowToggle && onToggle != null)
          AppButton(
            key: ValueKey<String>(
              saved ? 'vocab.removeSaved' : 'vocab.saveWord',
            ),
            label: saved
                ? vocabT(context, 'vocab.study.remove')
                : vocabT(context, 'vocab.study.save'),
            icon: saved
                ? Icons.bookmark_remove_rounded
                : Icons.bookmark_add_outlined,
            variant: AppButtonVariant.outline,
            size: AppButtonSize.sm,
            onPressed: onToggle,
          ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.due});

  final VocabStatus status;
  final bool due;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String label;
    final Color color;
    switch (status) {
      case VocabStatus.uncollected:
        label = vocabT(context, 'vocab.study.uncollected');
        color = p.inkSecondary;
        break;
      case VocabStatus.learning:
        label = due
            ? vocabT(context, 'vocab.study.dueBadge')
            : vocabT(context, 'vocab.study.learningBadge');
        color = p.primary;
        break;
      case VocabStatus.mastered:
        label = vocabT(context, 'vocab.study.masteredBadge');
        color = p.success;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm + 2,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: fade(color, p.isDark ? 0.22 : 0.10),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: context.tt.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FlipArea extends StatelessWidget {
  const _FlipArea({
    super.key,
    required this.animation,
    required this.vocab,
    required this.saved,
    required this.onTap,
  });

  final Animation<double> animation;
  final Vocab vocab;
  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey<String>('vocab.flipCard'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: _FlipCard(animation: animation, vocab: vocab, saved: saved),
    );
  }
}

class _PronunciationBlock extends StatelessWidget {
  const _PronunciationBlock({required this.vocab});

  final Vocab vocab;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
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
        const SizedBox(height: AppSpace.xs),
        FollowReadBar(
          key: ValueKey<String>('vocab-follow-${vocab.id}'),
          target: vocab.zh,
          mediaId: vocab.id,
          sample: vocab.zh,
          showTarget: false,
          dense: true,
        ),
        const SizedBox(height: AppSpace.xs),
        Center(
          child: Text(
            context.t('vocab.tap'),
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          ),
        ),
      ],
    );
  }
}

class _HintText extends StatelessWidget {
  const _HintText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: context.tt.bodySmall?.copyWith(
          color: context.palette.inkSecondary,
          height: 1.5,
        ),
      ),
    );
  }
}

class _VocabEmptyView extends StatelessWidget {
  const _VocabEmptyView({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.actionKey,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final Key actionKey;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool compact = AppDensity.isCompact(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? AppSpace.lg : AppSpace.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: compact ? 58 : 82,
              height: compact ? 58 : 82,
              decoration: BoxDecoration(
                color: p.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.style_rounded,
                size: compact ? 28 : 38,
                color: p.primary,
              ),
            ),
            SizedBox(height: compact ? AppSpace.md : AppSpace.xl),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.tt.headlineSmall,
            ),
            SizedBox(height: compact ? AppSpace.xs : AppSpace.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: context.tt.bodyMedium?.copyWith(
                  color: p.inkSecondary,
                  height: 1.6,
                ),
              ),
            ),
            SizedBox(height: compact ? AppSpace.md : AppSpace.xl),
            AppButton(
              key: actionKey,
              label: actionLabel,
              icon: Icons.playlist_add_rounded,
              onPressed: onAction,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoDueView extends StatelessWidget {
  const _NoDueView({
    required this.onStartStudy,
    required this.onBrowse,
  });

  final VoidCallback onStartStudy;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: p.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_outline_rounded,
                size: 38,
                color: p.primary,
              ),
            ),
            const SizedBox(height: AppSpace.xl),
            Text(
              vocabT(context, 'vocab.study.noDueTitle'),
              textAlign: TextAlign.center,
              style: context.tt.headlineSmall,
            ),
            const SizedBox(height: AppSpace.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                vocabT(context, 'vocab.study.noDueMessage'),
                textAlign: TextAlign.center,
                style: context.tt.bodyMedium?.copyWith(
                  color: p.inkSecondary,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.xl),
            AppButton(
              key: const ValueKey<String>('vocab.noDue.startStudy'),
              label: vocabT(context, 'vocab.study.start'),
              icon: Icons.school_rounded,
              onPressed: onStartStudy,
            ),
            const SizedBox(height: AppSpace.sm),
            AppButton(
              key: const ValueKey<String>('vocab.noDue.browse'),
              label: vocabT(context, 'vocab.study.browse'),
              icon: Icons.style_outlined,
              variant: AppButtonVariant.outline,
              onPressed: onBrowse,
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
    final bool compact = AppDensity.isCompact(context);
    return AppCard(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpace.lg : AppSpace.xl,
        vertical: compact ? 28 : AppSpace.x5l,
      ),
      elevated: true,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: <Widget>[
            AppTag(
              label: vocab.pos,
              dense: true,
              icon: Icons.translate_rounded,
            ),
            SizedBox(height: compact ? AppSpace.md : AppSpace.xl),
            Text(
              vocab.zh,
              textAlign: TextAlign.center,
              style: context.tt.displaySmall?.copyWith(
                fontSize: compact ? 36 : 46,
                height: 1.35,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: compact ? 4 : AppSpace.sm),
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
    final bool compact = AppDensity.isCompact(context);
    final AppLanguage lang = context.language;
    final bool hasExample = vocab.exampleZh.trim().isNotEmpty;
    final String exampleTranslation = vocab.example(lang);
    final bool showTranslation =
        hasExample && exampleTranslation != vocab.exampleZh;
    return AppCard(
      padding: EdgeInsets.all(compact ? AppSpace.lg : AppSpace.xl),
      elevated: true,
      tone: AppCardTone.muted,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    vocab.zh,
                    style:
                        context.tt.headlineSmall?.copyWith(letterSpacing: 1.5),
                  ),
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
            SizedBox(height: compact ? AppSpace.sm : AppSpace.md),
            Text(
              vocab.meaning(lang),
              style: context.tt.titleMedium?.copyWith(height: 1.6),
            ),
            SizedBox(height: compact ? AppSpace.md : AppSpace.lg),
            Container(height: AppStroke.hair, color: p.line),
            SizedBox(height: compact ? AppSpace.md : AppSpace.lg),
            Text(
              context.t('vocab.example').toUpperCase(),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(height: compact ? 6 : AppSpace.sm),
            if (hasExample) ...<Widget>[
              Text(
                vocab.exampleZh,
                style: context.tt.bodyLarge?.copyWith(
                  height: compact ? 1.62 : 1.8,
                  fontSize: compact ? 15.5 : 17,
                ),
              ),
              if (showTranslation) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  exampleTranslation,
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                    height: 1.7,
                  ),
                ),
              ],
            ] else
              Text(
                vocabT(context, 'vocab.study.noExample'),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.6,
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
    required this.onDone,
  });

  final int known;
  final int total;
  final VoidCallback onRestart;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int again = total - known;
    return Center(
      child: SingleChildScrollView(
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
              vocabT(context, 'vocab.study.finishedTitle'),
              style: context.tt.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                vocabTn(
                  context,
                  'vocab.study.finishedBody',
                  <String, String>{
                    'total': '$total',
                    'known': '$known',
                    'again': '$again',
                  },
                ),
                style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppSpace.xl),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AppButton(
                  key: const ValueKey<String>('vocab.finishedRestart'),
                  label: vocabT(context, 'vocab.study.restart'),
                  icon: Icons.replay_rounded,
                  variant: AppButtonVariant.outline,
                  onPressed: onRestart,
                ),
                const SizedBox(width: AppSpace.md),
                AppButton(
                  key: const ValueKey<String>('vocab.finishedDone'),
                  label: context.t('common.done'),
                  icon: Icons.check_rounded,
                  onPressed: onDone,
                ),
              ],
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

  List<Vocab> _filtered(BuildContext context) {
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
    final List<Vocab> list = _filtered(context);

    return AppCompactScope(
      child: Padding(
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
                        key: const ValueKey<String>('vocab.pickerClose'),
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
                              key: ValueKey<String>('vocab.pick.${v.id}'),
                              onTap: saved
                                  ? null
                                  : () {
                                      learning.saveVocab(v.id);
                                      setState(() {});
                                    },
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.xl,
                    AppSpace.xs,
                    AppSpace.xl,
                    AppSpace.md,
                  ),
                  child: AppButton(
                    key: const ValueKey<String>('vocab.pickerDone'),
                    label: context.t('common.done'),
                    expand: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
