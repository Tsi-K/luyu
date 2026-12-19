import 'package:flutter/material.dart';

import '../../audio/audio_scope.dart';
import '../../core/answer_shuffle.dart';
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
import '../assistant/ayou_assistant_scope.dart';

/// 零基础启蒙营：A1 入门里的起步课，不识字也能先听、先读拼音、先开口。
class FoundationPage extends StatelessWidget {
  const FoundationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AcademyController c = context.academy;
    return AcademyPageScaffold(
      title: '零基础启蒙营',
      eyebrow: 'A1 入门 · 开口之前',
      subtitle: '拼音 → 四声 → 第一批生存词句',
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
                    child: Text('不认识汉字，也可以从今天开始开口',
                        style: context.tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700, height: 1.45)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                '6 节小课，每节约 3–5 分钟：先听发音，再看拼音，跟着读出来。它们属于 A1 的入门准备，不额外设一个等级；学完就能接上岗位线的「机场接机」。已过关 ${c.foundationCleared}/${kFoundationLessons.length} 课。',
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
        const InfoNote(
          text: '完成启蒙课会记入「阿游每日任务」的词汇打卡与连续学习；不熟悉时可以反复回来听，不会扣星。',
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
                Text(lesson.title,
                    style: context.tt.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(lesson.subtitle,
                    style:
                        context.tt.labelSmall?.copyWith(color: p.inkSecondary)),
                const SizedBox(height: 4),
                Text(lesson.goal,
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
  String _orderMessage = '';
  bool _orderOk = false;
  bool _answersPrepared = false;

  FoundationLesson get lesson => widget.lesson;
  FoundationStep get step => lesson.steps[_stepIndex];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_answersPrepared) return;
    _answersPrepared = true;
    _shuffleStep();
    _reportContext();
  }

  void _reportContext() {
    final String tip = step.explanation.trim().isNotEmpty
        ? step.explanation.trim()
        : (step.prompt.trim().isNotEmpty
            ? step.prompt.trim()
            : '先听清题目里的关键词，再排除明显不合场景的选项。');
    AyouAssistantScope.read(context)?.reportQuestionContext(
      pageId: 'foundation:${lesson.id}:${step.id}',
      hint: L10nText(zh: tip, en: tip, ms: tip),
      question: step.prompt.trim().isNotEmpty ? step.prompt : null,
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
    _orderMessage = '';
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
      hint: o.correct ? null : o.feedback,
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
        _orderMessage = '拼对啦！大声读一遍：${step.answer}';
      } else {
        _wrong += 1;
        _orderOk = false;
        _orderMessage = '顺序还不对，再试一次。';
        _built.clear();
        _used.clear();
      }
    });
    AyouAssistantScope.read(context)?.reportAnswer(
      correct: ok,
      hint: ok ? null : '顺序还不对，再试一次。',
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool done = _finished;
    return AcademyPageScaffold(
      title: lesson.title,
      eyebrow:
          '零基础启蒙营 · 第 ${done ? lesson.steps.length : _stepIndex + 1}/${lesson.steps.length} 步',
      subtitle: lesson.subtitle,
      children: <Widget>[
        if (done)
          AcademyPanel(
            keyValue: 'foundation.done',
            tone: AppCardTone.primary,
            child: Column(
              children: <Widget>[
                Icon(Icons.celebration_rounded, size: 42, color: p.success),
                const SizedBox(height: AppSpace.md),
                Text('这一课学完啦！',
                    style: context.tt.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: AppSpace.sm),
                Text(lesson.goal,
                    textAlign: TextAlign.center,
                    style: context.tt.bodyMedium?.copyWith(height: 1.7)),
                const SizedBox(height: AppSpace.lg),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: <Widget>[
                    AppButton(
                      key: const ValueKey<String>('foundation.back'),
                      label: '返回启蒙营',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    AppButton(
                      label: '再学一遍',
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
          Text(step.title,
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
      Text(step.body, style: context.tt.bodyLarge?.copyWith(height: 1.75)),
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
                    Text(e.hint,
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
                      idleLabel: '听示范',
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
        label: '听懂了，继续',
        expand: true,
        icon: Icons.arrow_forward_rounded,
        onPressed: _advance,
      ),
    ];
  }

  List<Widget> _buildChoice(BuildContext context) {
    final AppPalette p = context.palette;
    return <Widget>[
      Text(step.prompt,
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
                      idleLabel: '再听一次',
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
            title: '再听一听、想一想',
            message: step.options[_wrongIndex!].feedback),
        const SizedBox(height: AppSpace.sm),
      ],
      if (_answered) ...<Widget>[
        FeedbackCard(
          correct: true,
          title: '答对了！',
          message:
              step.options.firstWhere((StageOption o) => o.correct).feedback,
          explanation: step.explanation,
        ),
        const SizedBox(height: AppSpace.lg),
        AppButton(
          key: const ValueKey<String>('foundation.next'),
          label: '继续',
          expand: true,
          icon: Icons.arrow_forward_rounded,
          onPressed: _advance,
        ),
      ],
      if (!_answered) ...<Widget>[
        const SizedBox(height: AppSpace.sm),
        Text('选错也没关系，会告诉你为什么。',
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted)),
      ],
      SizedBox(height: p.isDark ? 12 : 0),
    ];
  }

  List<Widget> _buildOrder(BuildContext context) {
    final AppPalette p = context.palette;
    return <Widget>[
      Text(step.prompt,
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
                child: Text('点词块，按正确顺序排出来',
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
                    _orderMessage = '';
                  }),
                  child: Text(step.chunks[idx]),
                ),
          ],
        ),
      if (_orderMessage.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpace.md),
        FeedbackCard(
            correct: _orderOk,
            title: _orderOk ? '拼对啦！' : '顺序还不对',
            message: _orderMessage,
            explanation: _orderOk ? step.explanation : ''),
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
              key: const ValueKey<String>('foundation.submitOrder'),
              label: '检查一下',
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
          label: '继续',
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
      Text(step.prompt,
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
                        idleLabel: '听示范',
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
      InfoNote(text: task.tip, icon: Icons.lightbulb_outline_rounded),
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
          title: _hasRecording ? '开口就是进步！' : '读完了就继续',
          message: '可以再点「再录一次」多读几遍，把声音和声调读顺。准备好就进入下一步。',
        ),
        const SizedBox(height: AppSpace.lg),
        AppButton(
          key: const ValueKey<String>('foundation.next'),
          label: _stepIndex == lesson.steps.length - 1 ? '完成这一课' : '继续',
          expand: true,
          icon: Icons.arrow_forward_rounded,
          onPressed: _advance,
        ),
      ],
      const SizedBox(height: AppSpace.sm),
      Text('录音只用于本次回放与练习，识别文字仅供参考，不参与评价。',
          style:
              context.tt.labelSmall?.copyWith(color: p.inkMuted, height: 1.5)),
    ];
  }
}
