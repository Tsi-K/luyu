import 'package:flutter/material.dart';

import '../../audio/audio_scope.dart';
import '../../core/answer_shuffle.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/speech_playback_toggle.dart';
import 'academy_catalog.dart';
import 'academy_controller.dart';
import 'academy_models.dart';
import 'academy_widgets.dart';
import '../assistant/ayou_assistant_scope.dart';

/// 错题回炉站：自动归类、1/3/7 天间隔、错题变关卡、薄弱场景推荐。
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  List<String> _queue = <String>[];
  int _cursor = 0;
  int _correctInSession = 0;
  int _wrongInSession = 0;
  bool _seeded = false;
  bool _onlyDue = true;
  int? _lastStars;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    _buildQueue(onlyDue: true);
  }

  void _buildQueue({required bool onlyDue}) {
    final AcademyController c = context.academy;
    final List<ReviewItem> items = onlyDue ? c.dueReviews() : c.allReviewItems;
    _onlyDue = onlyDue;
    _queue = items.map((ReviewItem i) => i.id).toList(growable: false);
    _cursor = 0;
    _correctInSession = 0;
    _wrongInSession = 0;
    _lastStars = null;
  }

  void _next() {
    setState(() {
      _cursor += 1;
      _lastStars = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AcademyController c = context.academy;
    final List<ReviewItem> due = c.dueReviews();
    final List<ReviewItem> all = c.allReviewItems;
    final ReviewCategory? weak = c.weakestCategory;
    final JourneyNode? weakNode = c.weakestNode;
    final List<ReviewItem> queueItems = _queue
        .map((String id) => c.reviewById(id))
        .whereType<ReviewItem>()
        .toList(growable: false);
    return AcademyPageScaffold(
      title: '错题回炉',
      eyebrow: '间隔复习 · 1 天 → 3 天 → 7 天',
      subtitle: '错题不是扣分，是下一次拿手的起点',
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                fade(p.warning, p.isDark ? 0.22 : 0.16),
                p.surface
              ],
            ),
            border: Border.all(color: fade(p.warning, 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AcademyIconBadge(
                      icon: Icons.replay_circle_filled_rounded,
                      color: p.warning,
                      size: 48),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('今日到期 ${due.length} 题 · 待回炉 ${all.length} 题',
                            style: context.tt.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700, height: 1.4)),
                        const SizedBox(height: 2),
                        Text(
                            '已掌握 ${c.masteredReviewCount} 题 · 累计答对 ${c.reviewSessions} 次',
                            style: context.tt.labelSmall
                                ?.copyWith(color: p.inkMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                '规则：答错当天入队，1 天后再见；答对一次间隔拉长到 3 天，再对到 7 天，第三次答对即可掌握并退出队列。再次答错会回到 1 天后重新开始。',
                style: context.tt.bodySmall
                    ?.copyWith(color: p.inkSecondary, height: 1.65),
              ),
              if (weak != null) ...<Widget>[
                const SizedBox(height: AppSpace.md),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    AcademyTag('当前薄弱：${weak.label}',
                        tone: AppTagTone.clay,
                        icon: Icons.trending_down_rounded),
                    if (weakNode != null)
                      ActionChip(
                        key: const ValueKey<String>('review.weakNode'),
                        avatar: const Icon(Icons.explore_rounded, size: 16),
                        label: Text('回炉关卡：${weakNode.title}'),
                        onPressed: () =>
                            Routes.openJourneyNode(context, weakNode),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final ReviewCategory cat in ReviewCategory.values)
              _CategoryPill(
                label: cat.label,
                count: all.where((ReviewItem i) => i.category == cat).length,
              ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        if (all.isEmpty)
          _EmptyReview(onGo: () => Routes.openJourney(context))
        else ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  due.isEmpty ? '现在没有到期的题，可以提前回炉任意错题' : '到期队列 · 先清掉今天该复习的',
                  style: context.tt.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (due.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _buildQueue(onlyDue: false)),
                  child: const Text('练全部错题'),
                )
              else if (!_onlyDue)
                TextButton(
                  onPressed: () => setState(() => _buildQueue(onlyDue: true)),
                  child: const Text('只看到期'),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          if (_queue.isEmpty)
            _EmptyReview(
              onGo: () => setState(() => _buildQueue(onlyDue: false)),
              message: '今日到期的题已经清完啦！可以提前回炉全部错题，或者去闯下一关。',
              actionLabel: '提前回炉全部错题',
            )
          else if (_cursor >= queueItems.length)
            _SessionDone(
              correct: _correctInSession,
              wrong: _wrongInSession,
              stars: _lastStars,
              onAgain: () => setState(() => _buildQueue(onlyDue: _onlyDue)),
            )
          else ...<Widget>[
            Text('第 ${_cursor + 1} / ${queueItems.length} 题',
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted)),
            const SizedBox(height: AppSpace.sm),
            _ReviewCard(
              key: ValueKey<String>('review.card.${queueItems[_cursor].id}'),
              item: queueItems[_cursor],
              onResult: (ReviewOutcome outcome) {
                setState(() {
                  if (outcome.correct) {
                    _correctInSession += 1;
                    _lastStars = 3;
                  } else {
                    _wrongInSession += 1;
                    _lastStars = 1;
                  }
                });
              },
            ),
            const SizedBox(height: AppSpace.md),
            AppButton(
              key: const ValueKey<String>('review.next'),
              label: _cursor + 1 >= queueItems.length ? '查看本轮结果' : '下一题',
              expand: true,
              icon: Icons.arrow_forward_rounded,
              onPressed: _next,
              variant: AppButtonVariant.tonal,
            ),
          ],
        ],
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.label, required this.count});
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text('$label · $count',
          style: context.tt.labelSmall?.copyWith(
              color: context.palette.inkSecondary,
              fontWeight: FontWeight.w600)),
    );
  }
}

class _EmptyReview extends StatelessWidget {
  const _EmptyReview({required this.onGo, this.message, this.actionLabel});
  final VoidCallback onGo;
  final String? message;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AcademyPanel(
      keyValue: 'review.empty',
      child: Column(
        children: <Widget>[
          Icon(Icons.auto_stories_rounded, size: 38, color: p.primary),
          const SizedBox(height: AppSpace.md),
          Text(message ?? '错题本还是空的。去闯关或做文化桥题目，答错的题会自动归类到这里，并按间隔提醒你回炉。',
              textAlign: TextAlign.center,
              style: context.tt.bodyMedium?.copyWith(height: 1.7)),
          const SizedBox(height: AppSpace.lg),
          AppButton(
              label: actionLabel ?? '去闯关',
              icon: Icons.explore_rounded,
              onPressed: onGo),
        ],
      ),
    );
  }
}

class _SessionDone extends StatelessWidget {
  const _SessionDone(
      {required this.correct,
      required this.wrong,
      this.stars,
      required this.onAgain});
  final int correct;
  final int wrong;
  final int? stars;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AcademyPanel(
      keyValue: 'review.sessionDone',
      tone: AppCardTone.primary,
      child: Column(
        children: <Widget>[
          Icon(Icons.celebration_rounded, size: 40, color: p.primary),
          const SizedBox(height: AppSpace.md),
          Text('这一轮回炉完成',
              style:
                  context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpace.sm),
          Text('答对 $correct 题 · 答错 $wrong 题。答对的题已按间隔排到下一次；答错的题 1 天后再来。',
              textAlign: TextAlign.center,
              style: context.tt.bodyMedium?.copyWith(height: 1.7)),
          const SizedBox(height: AppSpace.lg),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            alignment: WrapAlignment.center,
            children: <Widget>[
              AppButton(
                  label: '再回炉一轮',
                  icon: Icons.replay_rounded,
                  onPressed: onAgain),
              AppButton(
                  label: '返回通关图',
                  variant: AppButtonVariant.outline,
                  onPressed: () => Navigator.of(context).maybePop()),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatefulWidget {
  const _ReviewCard({super.key, required this.item, required this.onResult});
  final ReviewItem item;
  final ValueChanged<ReviewOutcome> onResult;

  @override
  State<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<_ReviewCard> {
  bool _answered = false;
  bool _correct = false;
  int? _pickedWrong;
  String _message = '';
  List<int> _optionOrder = const <int>[];
  List<int> _bankOrder = const <int>[];
  bool _answersPrepared = false;

  // 句子重排状态
  final List<int> _built = <int>[];
  final Set<int> _used = <int>{};

  ReviewItem get item => widget.item;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_answersPrepared) return;
    _answersPrepared = true;
    final AnswerShuffler shuffler = context.answerShuffler;
    if (item.format == ReviewFormat.sentenceOrder) {
      _bankOrder = shuffler.permutation(item.chunks.length);
    } else {
      _optionOrder = shuffler.permutation(item.options.length);
    }
    final String tip = item.explanation.trim().isNotEmpty
        ? item.explanation.trim()
        : '回炉题别急着选：先想这道题考的是哪个场景，再回忆上次为什么错。';
    AyouAssistantScope.read(context)?.reportQuestionContext(
      pageId: 'review:${item.id}:step${item.step}',
      hint: L10nText(zh: tip, en: tip, ms: tip),
      question: item.prompt,
    );
  }

  void _answerChoice(int index) {
    if (_answered) return;
    final bool correct = index == item.correctIndex;
    if (!correct) {
      // 允许再试一次，但本次立即记录为答错；再选对也不会重复推进。
      final ReviewOutcome? outcome =
          context.academy.finishReview(item.id, correct: false);
      setState(() {
        _pickedWrong = index;
        _answered = true;
        _correct = false;
        _message = '正确答案已标出。先读一遍解析，1 天后我们会再见面。';
      });
      AyouAssistantScope.read(context)?.reportAnswer(
        correct: false,
        hint: item.explanation.trim().isNotEmpty
            ? '${item.explanation.trim()} 先抓住题目里的场景词，下次就不会被干扰项带走了。'
            : '先读一遍解析：抓住题目里的场景词，下次就不会被干扰项带走了。',
      );
      if (outcome != null) widget.onResult(outcome);
    } else {
      _finishCorrect();
    }
  }

  void _finishCorrect() {
    final ReviewOutcome? outcome =
        context.academy.finishReview(item.id, correct: true);
    setState(() {
      _answered = true;
      _correct = true;
      if (outcome != null && outcome.item.step >= 3) {
        _message = '太棒了，这题已掌握，退出复习队列！';
      } else if (outcome != null) {
        _message =
            '答对了！下次复习在 ${outcome.item.dueAt.month} 月 ${outcome.item.dueAt.day} 日（间隔 ${outcome.item.lastIntervalDays} 天）。';
      }
    });
    AyouAssistantScope.read(context)?.reportAnswer(correct: true);
    if (outcome != null) widget.onResult(outcome);
  }

  void _checkSentence() {
    if (_answered || _built.isEmpty) return;
    bool correct = _built.length == item.chunks.length;
    if (correct) {
      for (int i = 0; i < _built.length; i++) {
        if (_built[i] != i) {
          correct = false;
          break;
        }
      }
    }
    if (correct) {
      _finishCorrect();
    } else {
      final ReviewOutcome? outcome =
          context.academy.finishReview(item.id, correct: false);
      setState(() {
        _answered = true;
        _correct = false;
        _message = '顺序还不对，正确答案已显示在下方。1 天后我们再练一次。';
      });
      AyouAssistantScope.read(context)?.reportAnswer(
        correct: false,
        hint: '句子顺序还不对：先找“谁 + 做什么 + 对谁”的主干，再把时间、地点放回合适的位置。',
      );
      if (outcome != null) widget.onResult(outcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int step = item.step.clamp(0, 3);
    return AcademyPanel(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            children: <Widget>[
              AcademyTag(item.category.label, tone: AppTagTone.clay),
              AcademyTag('第 ${step + 1}/3 轮间隔 · ${item.lastIntervalDays} 天',
                  tone: AppTagTone.neutral),
              if (item.sourceNodeId.isNotEmpty)
                AcademyTag(
                    nodeById(item.sourceNodeId)?.title ?? item.sourceNodeId,
                    tone: AppTagTone.primary),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          if (item.format == ReviewFormat.listeningMeaning)
            ..._buildListening(context),
          if (item.format == ReviewFormat.sentenceOrder)
            ..._buildOrder(context),
          if (item.format == ReviewFormat.scenarioChoice)
            ..._buildScenario(context),
          if (_answered) ...<Widget>[
            const SizedBox(height: AppSpace.lg),
            FeedbackCard(
              correct: _correct,
              title: _correct ? '回炉成功' : '记住它，下次就会了',
              message: _message,
              explanation: item.explanation,
            ),
          ],
          if (!_answered &&
              item.format != ReviewFormat.sentenceOrder) ...<Widget>[
            const SizedBox(height: AppSpace.sm),
            Text('选一个答案，立即看到解析。',
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted)),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildListening(BuildContext context) {
    final AppPalette p = context.palette;
    final bool revealed = _answered;
    return <Widget>[
      Text(item.prompt,
          style: context.tt.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700, height: 1.5)),
      const SizedBox(height: AppSpace.md),
      Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          SpeechPlaybackToggle(
            key: ValueKey<String>('review.listenToggle.${item.id}'),
            player: context.speech,
            onStart: () => context.speech.speak(
              item.answer.isEmpty ? item.prompt : item.answer,
              rate: 0.86,
            ),
            builder: (
              BuildContext context,
              SpeechPlaybackVisual visual,
              VoidCallback toggle,
            ) {
              return SizedBox(
                width: 124,
                child: FilledButton.icon(
                  key: const ValueKey<String>('review.listen'),
                  onPressed: toggle,
                  icon: SpeechPlaybackStateIcon(
                    visual: visual,
                    size: 18,
                    color: p.onPrimary,
                  ),
                  label: Text(
                    speechPlaybackLabel(
                      context,
                      visual,
                      idleLabel: item.category == ReviewCategory.pronunciation
                          ? '听示范'
                          : '听发音',
                    ),
                  ),
                ),
              );
            },
          ),
          if (revealed)
            Text(
                '${item.answer}${item.pinyin.isNotEmpty ? '  ${item.pinyin}' : ''}',
                style: context.tt.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600, color: p.primary)),
          if (!revealed && item.category == ReviewCategory.pronunciation)
            Text('先听，再选出你听到的那句话。',
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted)),
        ],
      ),
      const SizedBox(height: AppSpace.md),
      if (!revealed)
        for (final int originalIndex in _optionOrder)
          academyOption(
            key: ValueKey<String>('review.option.$originalIndex'),
            label: item.options[originalIndex],
            look: OptionLook.idle,
            onTap: () => _answerChoice(originalIndex),
          )
      else ...<Widget>[
        if (!_correct &&
            item.category == ReviewCategory.pronunciation) ...<Widget>[
          Text(decodePronunciationAnswer(item),
              style:
                  context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpace.md),
        ],
        for (final int originalIndex in _optionOrder)
          if (originalIndex == item.correctIndex ||
              originalIndex == _pickedWrong)
            academyOption(
              key: ValueKey<String>('review.option.$originalIndex'),
              label: item.options[originalIndex],
              look: originalIndex == item.correctIndex
                  ? OptionLook.correct
                  : OptionLook.wrong,
              onTap: null,
              dense: true,
            ),
      ],
    ];
  }

  List<Widget> _buildOrder(BuildContext context) {
    final AppPalette p = context.palette;
    final bool revealed = _answered;
    final String shown = item.chunks.join();
    return <Widget>[
      Text(item.prompt,
          style: context.tt.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700, height: 1.5)),
      const SizedBox(height: AppSpace.md),
      if (!revealed) ...<Widget>[
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.all(AppSpace.md),
          decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.md)),
          child: _built.isEmpty
              ? Center(
                  child: Text('按顺序点词块，把句子拼回来',
                      style: context.tt.bodySmall?.copyWith(color: p.inkMuted)))
              : Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: <Widget>[
                    for (final int idx in _built)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                            color: p.primarySoft,
                            borderRadius: BorderRadius.circular(AppRadius.sm)),
                        child: Text(item.chunks[idx],
                            style: context.tt.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpace.md),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final int idx in _bankOrder)
              if (!_used.contains(idx))
                OutlinedButton(
                  key: ValueKey<String>('review.token.$idx'),
                  onPressed: () => setState(() {
                    _used.add(idx);
                    _built.add(idx);
                  }),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.ink,
                    side: BorderSide(color: p.line),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md)),
                  ),
                  child: Text(item.chunks[idx]),
                ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Row(
          children: <Widget>[
            TextButton.icon(
              onPressed: _built.isEmpty
                  ? null
                  : () => setState(() {
                        _used.remove(_built.removeLast());
                      }),
              icon: const Icon(Icons.backspace_outlined, size: 16),
              label: const Text('撤销'),
            ),
            TextButton(
              onPressed: _built.isEmpty
                  ? null
                  : () => setState(() {
                        _built.clear();
                        _used.clear();
                      }),
              child: const Text('重排'),
            ),
            const Spacer(),
            AppButton(
              key: const ValueKey<String>('review.submitOrder'),
              label: '检查',
              size: AppButtonSize.sm,
              onPressed: _built.isEmpty ? null : _checkSentence,
            ),
          ],
        ),
      ] else ...<Widget>[
        Text(item.answer,
            style: context.tt.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700, height: 1.5)),
        if (item.pinyin.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpace.xs),
          Text(item.pinyin,
              style: context.tt.bodySmall
                  ?.copyWith(color: p.inkMuted, height: 1.6)),
        ],
        if (!_correct) ...<Widget>[
          const SizedBox(height: AppSpace.sm),
          Text('正确顺序：$shown',
              style: context.tt.labelSmall?.copyWith(color: p.inkSecondary)),
        ],
      ],
    ];
  }

  List<Widget> _buildScenario(BuildContext context) {
    return <Widget>[
      Text(item.prompt,
          style: context.tt.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700, height: 1.6)),
      const SizedBox(height: AppSpace.md),
      for (final int originalIndex in _optionOrder)
        academyOption(
          key: ValueKey<String>('review.option.$originalIndex'),
          label: item.options[originalIndex],
          look: _answered
              ? (originalIndex == item.correctIndex
                  ? OptionLook.correct
                  : (originalIndex == _pickedWrong
                      ? OptionLook.wrong
                      : OptionLook.dimmed))
              : OptionLook.idle,
          onTap: _answered ? null : () => _answerChoice(originalIndex),
        ),
    ];
  }

  String decodePronunciationAnswer(ReviewItem item) => '正确答案：${item.answer}';
}
