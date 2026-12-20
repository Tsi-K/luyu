import 'package:flutter/material.dart';

import '../../core/answer_shuffle.dart';
import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import 'academy_controller.dart';
import 'academy_l10n.dart';
import 'academy_models.dart';
import 'academy_review.dart';
import 'academy_widgets.dart';
import 'culture_catalog.dart';
import '../assistant/ayou_assistant_scope.dart';

/// 文化桥：跨文化沟通与禁忌提示，按五个主题刷题，答错自动进文化类错题。
class CultureBridgePage extends StatefulWidget {
  const CultureBridgePage({super.key});

  @override
  State<CultureBridgePage> createState() => _CultureBridgePageState();
}

class _CultureBridgePageState extends State<CultureBridgePage> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AcademyController c = context.academy;
    final List<CultureCase> cases = kCultureCases
        .where((CultureCase item) =>
            _category == null || item.category == _category)
        .toList(growable: false);
    return AcademyPageScaffold(
      title: academyText(context, '文化桥',
          en: 'Culture bridge', ms: 'Titian budaya'),
      eyebrow: academyText(context, '跨文化沟通 · 先理解，再服务',
          en: 'Cross-cultural communication · Understand first, then serve',
          ms: 'Komunikasi rentas budaya · Fahami dahulu, kemudian layan'),
      subtitle: academyText(context, '不是背“禁忌清单”，而是学会先观察、再询问、会解释',
          en: 'Not a list of taboos: learn to observe, ask, then explain',
          ms: 'Bukan senarai pantang larang: belajar perhati, tanya, kemudian jelaskan'),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                fade(p.primary, p.isDark ? 0.28 : 0.16),
                p.surface
              ],
            ),
            border: Border.all(color: fade(p.primary, 0.24)),
          ),
          child: Row(
            children: <Widget>[
              AcademyIconBadge(
                  icon: Icons.balance_rounded, color: p.primary, size: 50),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                        academyText(
                          context,
                          '文化桥 · 已答对 ${c.cultureCorrect}/${kCultureCases.length} 题',
                          en: 'Culture bridge · ${c.cultureCorrect}/${kCultureCases.length} correct',
                          ms: 'Titian budaya · ${c.cultureCorrect}/${kCultureCases.length} betul',
                        ),
                        style: context.tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700, height: 1.4)),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                        academyText(
                          context,
                          '同一个群体里每个人的习惯都不同。这里的“常见”只是提醒你多问一句，不是给任何人贴标签。',
                          en: 'People in the same group differ. “Common” here is only a reminder to ask one more question, never a label for anyone.',
                          ms: 'Setiap orang dalam kumpulan yang sama berbeza. “Biasa” di sini hanya peringatan untuk bertanya sekali lagi, bukan label untuk sesiapa.',
                        ),
                        style: context.tt.bodySmall
                            ?.copyWith(color: p.inkSecondary, height: 1.6)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            ChoiceChip(
              label: Text(academyText(context, '全部主题',
                  en: 'All topics', ms: 'Semua topik')),
              selected: _category == null,
              onSelected: (_) => setState(() => _category = null),
            ),
            for (final String category in kCultureCategories)
              ChoiceChip(
                label: Text(cultureCategoryLabel(category, context.language)),
                selected: _category == category,
                onSelected: (_) => setState(
                    () => _category = _category == category ? null : category),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        for (final CultureCase item in cases)
          _CultureCaseCard(
              key: ValueKey<String>('culture.case.${item.id}'), item: item),
        const SizedBox(height: AppSpace.md),
        InfoNote(
          text: academyText(
            context,
            '答错的题会自动进入「错题回炉」的文化分类，按 1 天 → 3 天 → 7 天间隔复习。',
            en: 'Wrong answers enter the Culture category of your review queue and return after 1 day → 3 days → 7 days.',
            ms: 'Jawapan salah masuk kategori Budaya dalam senarai ulang kaji dan muncul semula selepas 1 hari → 3 hari → 7 hari.',
          ),
          icon: Icons.replay_circle_filled_rounded,
        ),
      ],
    );
  }
}

class _CultureCaseCard extends StatefulWidget {
  const _CultureCaseCard({super.key, required this.item});
  final CultureCase item;

  @override
  State<_CultureCaseCard> createState() => _CultureCaseCardState();
}

class _CultureCaseCardState extends State<_CultureCaseCard> {
  final Set<int> _wrongPicked = <int>{};
  bool _recorded = false;
  List<int> _optionOrder = const <int>[];
  bool _answersPrepared = false;

  CultureCase get item => widget.item;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_answersPrepared) return;
    _answersPrepared = true;
    final AnswerShuffler shuffler = context.answerShuffler;
    _optionOrder = shuffler.permutation(item.options.length);
  }

  /// 只在用户真正作答某一张题卡时上报；多个题卡同页铺开时，不能在各自
  /// 初始化时全部上报，否则最后一张卡会覆盖“当前正在做的题”。
  void _reportQuestionContext() {
    final String tip = item.explanation.trim().isNotEmpty
        ? item.explanation.trim()
        : '先看场合和对象，再决定怎么说。';
    AyouAssistantScope.read(context)?.reportQuestionContext(
      pageId: 'culture:${item.id}',
      hint: L10nText(zh: tip, en: tip, ms: tip),
      question: item.scenario,
    );
  }

  void _choose(int index) {
    final AcademyController c = context.academy;
    if (c.cultureSolved(item.id)) return;
    _reportQuestionContext();
    final StageOption option = item.options[index];
    if (option.correct) {
      c.recordCulture(item.id, correct: true);
      setState(() {});
      AyouAssistantScope.read(context)?.reportAnswer(correct: true);
    } else {
      if (!_recorded) {
        _recorded = true;
        c.recordMistake(seedFromCulture(c: item, now: c.now));
      }
      c.recordCulture(item.id, correct: false);
      setState(() => _wrongPicked.add(index));
      AyouAssistantScope.read(context)?.reportAnswer(
        correct: false,
        hint: option.feedback.trim().isNotEmpty
            ? option.feedback.trim()
            : item.explanation,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AcademyController c = context.academy;
    final bool solved = c.cultureSolved(item.id);
    final int? correctIndex =
        item.options.indexWhere((StageOption o) => o.correct);
    final String pickedFeedback = _lastFeedback();
    return AcademyPanel(
      margin: const EdgeInsets.only(bottom: AppSpace.md),
      tone: solved ? AppCardTone.primary : AppCardTone.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            children: <Widget>[
              AcademyTag(cultureCategoryLabel(item.category, context.language),
                  tone: AppTagTone.primary),
              AcademyTag(cultureKindLabel(item.kind, context.language),
                  tone: AppTagTone.sand),
              if (solved)
                AcademyTag(
                    academyText(context, '已答对', en: 'Correct', ms: 'Betul'),
                    tone: AppTagTone.success,
                    icon: Icons.check_circle_rounded),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(item.title,
              style: context.tt.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700, height: 1.4)),
          const SizedBox(height: AppSpace.sm),
          Text(item.scenario,
              style: context.tt.bodyMedium?.copyWith(height: 1.7)),
          const SizedBox(height: AppSpace.md),
          for (final int originalIndex in _optionOrder)
            academyOption(
              key: ValueKey<String>(
                'culture.option.${item.id}.$originalIndex',
              ),
              label: item.options[originalIndex].text,
              look: solved && originalIndex == correctIndex
                  ? OptionLook.correct
                  : (_wrongPicked.contains(originalIndex)
                      ? OptionLook.wrong
                      : OptionLook.idle),
              onTap: solved ? null : () => _choose(originalIndex),
            ),
          if (_wrongPicked.isNotEmpty && !solved) ...<Widget>[
            FeedbackCard(
              correct: false,
              title: academyText(context, '再想一想',
                  en: 'Think again', ms: 'Fikir semula'),
              message: pickedFeedback,
            ),
            const SizedBox(height: AppSpace.sm),
          ],
          if (solved) ...<Widget>[
            FeedbackCard(
              correct: true,
              title: academyText(context, '答对了！', en: 'Correct!', ms: 'Betul!'),
              message: correctIndex == null
                  ? item.explanation
                  : item.options[correctIndex].feedback,
              explanation:
                  '${item.explanation}\n\n${academyText(context, '记住：', en: 'Remember: ', ms: 'Ingat: ')}${item.takeaway}',
            ),
          ],
          if (!solved &&
              _wrongPicked.isEmpty &&
              item.ttsText != null) ...<Widget>[
            const SizedBox(height: AppSpace.xs),
            Text(
                academyText(
                  context,
                  '参考说法：${item.ttsText}',
                  en: 'Reference phrase: ${item.ttsText}',
                  ms: 'Frasa rujukan: ${item.ttsText}',
                ),
                style: context.tt.labelSmall
                    ?.copyWith(color: p.inkMuted, height: 1.5)),
          ],
        ],
      ),
    );
  }

  String _lastFeedback() {
    if (_wrongPicked.isEmpty) return '';
    final int last = _wrongPicked.last;
    return item.options[last].feedback;
  }
}
