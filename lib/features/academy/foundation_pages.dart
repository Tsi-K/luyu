import 'package:flutter/material.dart';

import '../../audio/audio_scope.dart';
import '../../core/answer_shuffle.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/speech_playback_toggle.dart';
import '../practice/widgets/practice_recorder.dart';
import 'academy_controller.dart';
import 'academy_models.dart';
import 'academy_widgets.dart';
import 'foundation_catalog.dart';
import 'foundation_l10n.dart';
import '../assistant/ayou_assistant_scope.dart';

/// 零基础启蒙营：A1 入门里的起步课，不识字也能先听、先读拼音、先开口。
class FoundationPage extends StatelessWidget {
  const FoundationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AcademyController c = context.academy;
    return AcademyPageScaffold(
      title: academyText(context, '零基础启蒙营',
          en: 'Foundations camp', ms: 'Kem asas'),
      eyebrow: academyText(context, 'A1 入门 · 开口之前',
          en: 'A1 starter · Before you speak',
          ms: 'Permulaan A1 · Sebelum bertutur'),
      subtitle: academyText(context, '拼音 → 四声 → 第一批生存词句',
          en: 'Pinyin → four tones → first survival phrases',
          ms: 'Pinyin → empat nada → frasa asas pertama'),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                fade(p.success, p.isDark ? 0.22 : 0.14),
                p.surface
              ],
            ),
            border: Border.all(color: fade(p.success, 0.28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AcademyIconBadge(
                      icon: Icons.school_rounded, color: p.success, size: 50),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Text(
                        academyText(
                          context,
                          '不认识汉字，也可以从今天开始开口',
                          en: 'You can start speaking today, even without reading Chinese characters',
                          ms: 'Anda boleh mula bertutur hari ini walaupun belum mengenal aksara Cina',
                        ),
                        style: context.tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700, height: 1.45)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                academyText(
                  context,
                  '6 节小课，每节约 3–5 分钟：先听发音，再看拼音，跟着读出来。它们属于 A1 的入门准备，不额外设一个等级；学完就能接上岗位线的「机场接机」。已过关 ${c.foundationCleared}/${kFoundationLessons.length} 课。',
                  en: 'Six short lessons of about 3–5 minutes each: listen, read the pinyin, then say it aloud. They prepare you for A1 without adding another level; finish them and you are ready for Airport pickup on the job track. Cleared ${c.foundationCleared}/${kFoundationLessons.length} lessons.',
                  ms: 'Enam pelajaran pendek kira-kira 3–5 minit setiap satu: dengar, baca pinyin, kemudian sebut dengan kuat. Ia menyediakan anda untuk A1 tanpa menambah tahap baharu; setelah selesai, anda bersedia untuk Jemputan lapangan terbang di laluan kerja. Selesai ${c.foundationCleared}/${kFoundationLessons.length} pelajaran.',
                ),
                style: context.tt.bodyMedium
                    ?.copyWith(height: 1.7, color: p.inkSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        for (int i = 0; i < kFoundationLessons.length; i++)
          _FoundationCard(
            key: ValueKey<String>(
                'foundation.lesson.${kFoundationLessons[i].id}'),
            lesson: kFoundationLessons[i],
            index: i + 1,
            stars: c.foundationStars(kFoundationLessons[i].id),
          ),
        const SizedBox(height: AppSpace.md),
        InfoNote(
          text: academyText(
            context,
            '完成启蒙课会记入「阿游每日任务」的词汇打卡与连续学习；不熟悉时可以反复回来听，不会扣星。',
            en: 'Finishing a foundations lesson counts toward Ayou’s daily vocabulary check-in and your streak. Replay lessons whenever you like; no stars are lost.',
            ms: 'Menyelesaikan pelajaran asas dikira dalam daftar kosa kata harian Ayou dan rentetan belajar anda. Ulang dengar bila-bila masa; tiada bintang hilang.',
          ),
          icon: Icons.favorite_outline_rounded,
        ),
      ],
    );
  }
}

class _FoundationCard extends StatelessWidget {
  const _FoundationCard(
      {super.key,
      required this.lesson,
      required this.index,
      required this.stars});
  final FoundationLesson lesson;
  final int index;
  final int stars;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool cleared = stars > 0;
    return AcademyPanel(
      margin: const EdgeInsets.only(bottom: AppSpace.md),
      tone: cleared ? AppCardTone.primary : AppCardTone.surface,
      onTap: () => Routes.openFoundation(context, lesson: lesson),
      child: Row(
        children: <Widget>[
          AcademyIconBadge(
              icon: journeyIcon(lesson.iconKey), color: p.success, size: 46),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(foundationLessonTitle(lesson, context.language),
                    style: context.tt.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(foundationLessonSubtitle(lesson, context.language),
                    style:
                        context.tt.labelSmall?.copyWith(color: p.inkSecondary)),
                const SizedBox(height: 4),
                Text(foundationLessonGoal(lesson, context.language),
                    style: context.tt.labelSmall
                        ?.copyWith(color: p.inkMuted, height: 1.5)),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Column(
            children: <Widget>[
              StarRow(stars: stars, size: 15),
              const SizedBox(height: 4),
              Icon(Icons.play_circle_fill_rounded, color: p.success, size: 26),
            ],
          ),
        ],
      ),
    );
  }
}

/// 单节启蒙课：教一教 → 马上练 → 开口说。
class FoundationLessonPage extends StatefulWidget {
  const FoundationLessonPage({super.key, required this.lesson});
  final FoundationLesson lesson;

  @override
  State<FoundationLessonPage> createState() => _FoundationLessonPageState();
}

class _FoundationLessonPageState extends State<FoundationLessonPage> {
  int _stepIndex = 0;
  int _wrong = 0;
  bool _finished = false;

  // choice / speaking
  bool _answered = false;
  int? _wrongIndex;
  bool _hasRecording = false;
  List<int> _choiceOrder = const <int>[];

  // order
  final List<int> _built = <int>[];
  final Set<int> _used = <int>{};
  List<int> _bankOrder = const <int>[];
  String _orderMessageZh = '';
  String _orderMessageEn = '';
  String _orderMessageMs = '';
  bool _orderOk = false;
  bool _answersPrepared = false;

  FoundationLesson get lesson => widget.lesson;
  FoundationStep get step => lesson.steps[_stepIndex];

  String _orderMessageFor(BuildContext context) {
    switch (context.language) {
      case AppLanguage.zh:
        return _orderMessageZh;
      case AppLanguage.en:
        return _orderMessageEn;
      case AppLanguage.ms:
        return _orderMessageMs;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_answersPrepared) return;
    _answersPrepared = true;
    _shuffleStep();
    _reportContext();
  }

  void _reportContext() {
    final String zh = step.explanation.trim().isNotEmpty
        ? step.explanation.trim()
        : (step.prompt.trim().isNotEmpty
            ? step.prompt.trim()
            : '先听清题目里的关键词，再排除明显不合场景的选项。');
    final String en = step.explanation.trim().isNotEmpty
        ? foundationStepExplanation(step, AppLanguage.en)
        : (step.prompt.trim().isNotEmpty
            ? foundationStepPrompt(step, AppLanguage.en)
            : 'Spot the key words in the prompt, then rule out options that clearly do not fit.');
    final String ms = step.explanation.trim().isNotEmpty
        ? foundationStepExplanation(step, AppLanguage.ms)
        : (step.prompt.trim().isNotEmpty
            ? foundationStepPrompt(step, AppLanguage.ms)
            : 'Kenal pasti kata kunci dalam soalan, kemudian buang pilihan yang jelas tidak sesuai.');
    AyouAssistantScope.read(context)?.reportQuestionContext(
      pageId: 'foundation:${lesson.id}:${step.id}',
      hint: L10nText(zh: zh, en: en, ms: ms),
      question: step.prompt.trim().isNotEmpty
          ? foundationStepPrompt(step, context.language)
          : null,
    );
  }

  /// 每进入一个新的选择/排序步骤都重新随机；错误重选不重排当前题。
  void _shuffleStep() {
    final AnswerShuffler shuffler = context.answerShuffler;
    if (step.kind == FoundationStepKind.choice) {
      _choiceOrder = shuffler.permutation(step.options.length);
    } else if (step.kind == FoundationStepKind.order) {
      _bankOrder = shuffler.permutation(step.chunks.length);
    }
  }

  void _resetInteraction() {
    _answered = false;
    _wrongIndex = null;
    _hasRecording = false;
    _built.clear();
    _used.clear();
    _orderMessageZh = '';
    _orderMessageEn = '';
    _orderMessageMs = '';
    _orderOk = false;
  }

  void _advance() {
    if (_stepIndex >= lesson.steps.length - 1) {
      final int stars = _wrong == 0 ? 3 : (_wrong <= 2 ? 2 : 1);
      context.academy.recordFoundation(lesson.id, stars: stars);
      setState(() {
        _finished = true;
      });
      return;
    }
    setState(() {
      _stepIndex += 1;
      _resetInteraction();
      _shuffleStep();
    });
    _reportContext();
  }

  void _choose(int index) {
    if (_answered) return;
    final StageOption o = step.options[index];
    if (o.correct) {
      setState(() {
        _answered = true;
        _wrongIndex = null;
      });
    } else {
      setState(() {
        _wrong += 1;
        _wrongIndex = index;
      });
    }
    AyouAssistantScope.read(context)?.reportAnswer(
      correct: o.correct,
      hint: o.correct
          ? null
          : foundationOptionFeedback(step, index, context.language),
    );
  }

  void _checkOrder() {
    if (_answered || _built.isEmpty) return;
    bool ok = _built.length == step.chunks.length;
    if (ok) {
      for (int i = 0; i < _built.length; i++) {
        if (_built[i] != i) {
          ok = false;
          break;
        }
      }
    }
    setState(() {
      if (ok) {
        _answered = true;
        _orderOk = true;
        _orderMessageZh = '拼对啦！大声读一遍：${step.answer}';
        _orderMessageEn = 'Correct! Read it aloud once: ${step.answer}';
        _orderMessageMs = 'Betul! Baca dengan kuat sekali: ${step.answer}';
      } else {
        _wrong += 1;
        _orderOk = false;
        _orderMessageZh = '顺序还不对，再试一次。';
        _orderMessageEn = 'Not in the right order yet. Try again.';
        _orderMessageMs = 'Susunan masih belum betul. Cuba lagi.';
        _built.clear();
        _used.clear();
      }
    });
    AyouAssistantScope.read(context)?.reportAnswer(
      correct: ok,
      hint: ok
          ? null
          : context.localized(
              '顺序还不对，再试一次。',
              'Not in the right order yet. Try again.',
              'Susunan masih belum betul. Cuba sekali lagi.',
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool done = _finished;
    return AcademyPageScaffold(
      title: foundationLessonTitle(lesson, context.language),
      eyebrow: academyText(
        context,
        '零基础启蒙营 · 第 ${done ? lesson.steps.length : _stepIndex + 1}/${lesson.steps.length} 步',
        en: 'Foundations camp · Step ${done ? lesson.steps.length : _stepIndex + 1}/${lesson.steps.length}',
        ms: 'Kem asas · Langkah ${done ? lesson.steps.length : _stepIndex + 1}/${lesson.steps.length}',
      ),
      subtitle: foundationLessonSubtitle(lesson, context.language),
      children: <Widget>[
        if (done)
          AcademyPanel(
            keyValue: 'foundation.done',
            tone: AppCardTone.primary,
            child: Column(
              children: <Widget>[
                Icon(Icons.celebration_rounded, size: 42, color: p.success),
                const SizedBox(height: AppSpace.md),
                Text(
                    academyText(context, '这一课学完啦！',
                        en: 'Lesson complete!', ms: 'Pelajaran selesai!'),
                    style: context.tt.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: AppSpace.sm),
                Text(foundationLessonGoal(lesson, context.language),
                    textAlign: TextAlign.center,
                    style: context.tt.bodyMedium?.copyWith(height: 1.7)),
                const SizedBox(height: AppSpace.lg),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: <Widget>[
                    AppButton(
                      key: const ValueKey<String>('foundation.back'),
                      label: academyText(context, '返回启蒙营',
                          en: 'Back to camp', ms: 'Kembali ke kem'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    AppButton(
                      label: academyText(context, '再学一遍',
                          en: 'Learn it again', ms: 'Belajar semula'),
                      variant: AppButtonVariant.outline,
                      onPressed: () => setState(() {
                        _stepIndex = 0;
                        _wrong = 0;
                        _finished = false;
                        _resetInteraction();
                        _shuffleStep();
                      }),
                    ),
                  ],
                ),
              ],
            ),
          )
        else ...<Widget>[
          LinearProgressIndicator(
            value: (_stepIndex + 1) / lesson.steps.length,
            minHeight: 6,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            backgroundColor: p.surfaceMuted,
            color: p.success,
          ),
          const SizedBox(height: AppSpace.lg),
          Text(foundationStepTitle(step, context.language),
              style: context.tt.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700, height: 1.45)),
          const SizedBox(height: AppSpace.md),
          if (step.kind == FoundationStepKind.teach) ..._buildTeach(context),
          if (step.kind == FoundationStepKind.choice) ..._buildChoice(context),
          if (step.kind == FoundationStepKind.order) ..._buildOrder(context),
          if (step.kind == FoundationStepKind.speaking)
            ..._buildSpeaking(context),
        ],
      ],
    );
  }

  List<Widget> _buildTeach(BuildContext context) {
    final AppPalette p = context.palette;
    return <Widget>[
      Text(
        foundationStepBody(step, context.language),
        style: context.tt.bodyLarge?.copyWith(height: 1.75),
      ),
      const SizedBox(height: AppSpace.lg),
      for (final FoundationExample e in step.examples)
        AcademyPanel(
          margin: const EdgeInsets.only(bottom: AppSpace.sm),
          padding: const EdgeInsets.all(AppSpace.md),
          tone: AppCardTone.muted,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(e.zh,
                        style: context.tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700, height: 1.4)),
                    const SizedBox(height: 2),
                    Text(e.pinyin,
                        style: context.tt.bodySmall?.copyWith(
                            color: p.primary, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                        foundationExampleHint(
                          step,
                          step.examples.indexOf(e),
                          context.language,
                        ),
                        style: context.tt.labelSmall
                            ?.copyWith(color: p.inkSecondary, height: 1.6)),
                  ],
                ),
              ),
              SpeechPlaybackToggle(
                key: ValueKey<String>(
                    'foundation.speakToggle.${step.id}.${e.zh}'),
                player: context.speech,
                onStart: () => context.speech.speak(e.zh, rate: 0.82),
                builder: (
                  BuildContext context,
                  SpeechPlaybackVisual visual,
                  VoidCallback toggle,
                ) {
                  return IconButton(
                    key: ValueKey<String>('foundation.speak.${e.zh}'),
                    tooltip: speechPlaybackLabel(
                      context,
                      visual,
                      idleLabel: academyText(
                        context,
                        '听示范',
                        en: 'Hear a model',
                        ms: 'Dengar contoh',
                      ),
                    ),
                    onPressed: toggle,
                    icon: SpeechPlaybackStateIcon(
                      visual: visual,
                      size: 22,
                      color: p.primary,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      const SizedBox(height: AppSpace.lg),
      AppButton(
        key: const ValueKey<String>('foundation.next'),
        label: academyText(context, '听懂了，继续',
            en: 'Got it — continue', ms: 'Faham — teruskan'),
        expand: true,
        icon: Icons.arrow_forward_rounded,
        onPressed: _advance,
      ),
    ];
  }

  List<Widget> _buildChoice(BuildContext context) {
    final AppPalette p = context.palette;
    return <Widget>[
      Text(foundationStepPrompt(step, context.language),
          style: context.tt.bodyLarge
              ?.copyWith(height: 1.7, fontWeight: FontWeight.w600)),
      if (step.ttsText != null) ...<Widget>[
        const SizedBox(height: AppSpace.md),
        Align(
          alignment: Alignment.centerLeft,
          child: SpeechPlaybackToggle(
            key: ValueKey<String>('foundation.choiceToggle.${step.id}'),
            player: context.speech,
            onStart: () => context.speech.speak(step.ttsText!, rate: 0.82),
            builder: (
              BuildContext context,
              SpeechPlaybackVisual visual,
              VoidCallback toggle,
            ) {
              return SizedBox(
                width: 124,
                child: FilledButton.icon(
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
                      idleLabel: academyText(context, '再听一次',
                          en: 'Play again', ms: 'Dengar lagi'),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
      const SizedBox(height: AppSpace.md),
      for (final int originalIndex in _choiceOrder)
        academyOption(
          key: ValueKey<String>('foundation.option.$originalIndex'),
          label: step.options[originalIndex].text,
          look: _answered && step.options[originalIndex].correct
              ? OptionLook.correct
              : (_wrongIndex == originalIndex &&
                      !step.options[originalIndex].correct
                  ? OptionLook.wrong
                  : OptionLook.idle),
          onTap: _answered ? null : () => _choose(originalIndex),
        ),
      if (_wrongIndex != null && !_answered) ...<Widget>[
        FeedbackCard(
            correct: false,
            title: academyText(context, '再听一听、想一想',
                en: 'Listen again and think', ms: 'Dengar lagi dan fikirkan'),
            message: foundationOptionFeedback(
              step,
              _wrongIndex!,
              context.language,
            )),
        const SizedBox(height: AppSpace.sm),
      ],
      if (_answered) ...<Widget>[
        FeedbackCard(
          correct: true,
          title: academyText(context, '答对了！', en: 'Correct!', ms: 'Betul!'),
          message: foundationOptionFeedback(
            step,
            step.options.indexWhere((StageOption o) => o.correct),
            context.language,
          ),
          explanation: foundationStepExplanation(step, context.language),
        ),
        const SizedBox(height: AppSpace.lg),
        AppButton(
          key: const ValueKey<String>('foundation.next'),
          label: academyText(context, '继续', en: 'Continue', ms: 'Teruskan'),
          expand: true,
          icon: Icons.arrow_forward_rounded,
          onPressed: _advance,
        ),
      ],
      if (!_answered) ...<Widget>[
        const SizedBox(height: AppSpace.sm),
        Text(
            academyText(
              context,
              '选错也没关系，会告诉你为什么。',
              en: 'A wrong choice is fine — you’ll see why.',
              ms: 'Pilihan salah tidak mengapa — anda akan lihat sebabnya.',
            ),
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted)),
      ],
      SizedBox(height: p.isDark ? 12 : 0),
    ];
  }

  List<Widget> _buildOrder(BuildContext context) {
    final AppPalette p = context.palette;
    return <Widget>[
      Text(foundationStepPrompt(step, context.language),
          style: context.tt.bodyLarge
              ?.copyWith(height: 1.7, fontWeight: FontWeight.w600)),
      const SizedBox(height: AppSpace.md),
      Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 80),
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
            color: p.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.md)),
        child: _built.isEmpty
            ? Center(
                child: Text(
                    academyText(
                      context,
                      '点词块，按正确顺序排出来',
                      en: 'Tap the chunks in the correct order',
                      ms: 'Ketik serpihan mengikut urutan betul',
                    ),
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
                          color:
                              _orderOk ? fade(p.success, 0.2) : p.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm)),
                      child: Text(step.chunks[idx],
                          style: context.tt.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
      ),
      const SizedBox(height: AppSpace.md),
      if (!_answered)
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final int idx in _bankOrder)
              if (!_used.contains(idx))
                OutlinedButton(
                  key: ValueKey<String>('foundation.token.$idx'),
                  onPressed: () => setState(() {
                    _used.add(idx);
                    _built.add(idx);
                    _orderMessageZh = '';
                    _orderMessageEn = '';
                    _orderMessageMs = '';
                  }),
                  child: Text(step.chunks[idx]),
                ),
          ],
        ),
      if (_orderMessageZh.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpace.md),
        FeedbackCard(
            correct: _orderOk,
            title: _orderOk
                ? academyText(context, '拼对啦！',
                    en: 'Built correctly!', ms: 'Susunan betul!')
                : academyText(context, '顺序还不对',
                    en: 'Not the right order yet',
                    ms: 'Susunan masih belum betul'),
            message: _orderMessageFor(context),
            explanation: _orderOk
                ? foundationStepExplanation(step, context.language)
                : ''),
      ],
      if (!_answered) ...<Widget>[
        const SizedBox(height: AppSpace.sm),
        Row(
          children: <Widget>[
            TextButton.icon(
              onPressed: _built.isEmpty
                  ? null
                  : () => setState(() => _used.remove(_built.removeLast())),
              icon: const Icon(Icons.backspace_outlined, size: 16),
              label: Text(academyText(context, '撤销', en: 'Undo', ms: 'Batal')),
            ),
            TextButton(
              onPressed: _built.isEmpty
                  ? null
                  : () => setState(() {
                        _built.clear();
                        _used.clear();
                      }),
              child: Text(
                  academyText(context, '重排', en: 'Reset', ms: 'Susun semula')),
            ),
            const Spacer(),
            AppButton(
              key: const ValueKey<String>('foundation.submitOrder'),
              label: academyText(context, '检查一下', en: 'Check it', ms: 'Semak'),
              size: AppButtonSize.sm,
              onPressed: _built.isEmpty ? null : _checkOrder,
            ),
          ],
        ),
      ] else ...<Widget>[
        const SizedBox(height: AppSpace.md),
        Text(step.answer,
            style:
                context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpace.xs),
        Text(step.answerPinyin,
            style: context.tt.bodySmall?.copyWith(color: p.inkMuted)),
        const SizedBox(height: AppSpace.lg),
        AppButton(
          key: const ValueKey<String>('foundation.next'),
          label: academyText(context, '继续', en: 'Continue', ms: 'Teruskan'),
          expand: true,
          icon: Icons.arrow_forward_rounded,
          onPressed: _advance,
        ),
      ],
    ];
  }

  List<Widget> _buildSpeaking(BuildContext context) {
    final AppPalette p = context.palette;
    final SpeakingTask task = step.speaking!;
    return <Widget>[
      Text(foundationStepPrompt(step, context.language),
          style: context.tt.bodyLarge
              ?.copyWith(height: 1.7, fontWeight: FontWeight.w600)),
      const SizedBox(height: AppSpace.md),
      AcademyPanel(
        tone: AppCardTone.primary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(task.targetZh,
                style: context.tt.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700, height: 1.6)),
            const SizedBox(height: AppSpace.xs),
            Text(task.pinyin,
                style: context.tt.bodySmall
                    ?.copyWith(color: p.inkSecondary, height: 1.6)),
            const SizedBox(height: AppSpace.md),
            SpeechPlaybackToggle(
              key: ValueKey<String>('foundation.targetToggle.${step.id}'),
              player: context.speech,
              onStart: () => context.speech.speak(task.targetZh, rate: 0.8),
              builder: (
                BuildContext context,
                SpeechPlaybackVisual visual,
                VoidCallback toggle,
              ) {
                return SizedBox(
                  width: 124,
                  child: FilledButton.icon(
                    key: const ValueKey<String>('foundation.listenTarget'),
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
                        idleLabel: academyText(
                          context,
                          '听示范',
                          en: 'Hear a model',
                          ms: 'Dengar contoh',
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.md),
      InfoNote(
        text: foundationStepTip(step, context.language),
        icon: Icons.lightbulb_outline_rounded,
      ),
      const SizedBox(height: AppSpace.md),
      AcademyPanel(
        child: PracticeRecorder(
          targetSeconds: task.targetSeconds,
          onStopped: (int seconds) => setState(() {
            _hasRecording = true;
            _answered = true;
          }),
        ),
      ),
      if (_answered) ...<Widget>[
        const SizedBox(height: AppSpace.md),
        FeedbackCard(
          correct: true,
          title: _hasRecording
              ? academyText(context, '开口就是进步！',
                  en: 'Speaking up is progress!',
                  ms: 'Mula bertutur ialah kemajuan!')
              : academyText(context, '读完了就继续',
                  en: 'Finished reading? Continue',
                  ms: 'Sudah selesai membaca? Teruskan'),
          message: academyText(
            context,
            '可以再点「再录一次」多读几遍，把声音和声调读顺。准备好就进入下一步。',
            en: 'Tap “Record again” to repeat it and smooth out the sounds and tones. Move on when you feel ready.',
            ms: 'Ketik “Rakam semula” untuk mengulang dan melancarkan bunyi serta nada. Teruskan apabila anda sudah bersedia.',
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        AppButton(
          key: const ValueKey<String>('foundation.next'),
          label: _stepIndex == lesson.steps.length - 1
              ? academyText(context, '完成这一课',
                  en: 'Finish this lesson', ms: 'Selesaikan pelajaran ini')
              : academyText(context, '继续', en: 'Continue', ms: 'Teruskan'),
          expand: true,
          icon: Icons.arrow_forward_rounded,
          onPressed: _advance,
        ),
      ],
      const SizedBox(height: AppSpace.sm),
      Text(
          academyText(
            context,
            '录音只用于本次回放与练习，识别文字仅供参考，不参与评价。',
            en: 'The recording is only for this playback and practice; the transcript is for reference only and is not graded.',
            ms: 'Rakaman hanya untuk main semula dan latihan ini; transkrip hanya untuk rujukan dan tidak digred.',
          ),
          style:
              context.tt.labelSmall?.copyWith(color: p.inkMuted, height: 1.5)),
    ];
  }
}
