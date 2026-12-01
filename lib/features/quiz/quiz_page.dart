import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_progress.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/section_header.dart';

/// 小测：单题单屏，选完立即判定并给出解释，最后一题转为成绩页。
///
/// 交互取舍：不设倒计时、不做连击动画 —— 面向一线从业者的碎片时间练习，
/// 压力越小越愿意第二天再来。
class QuizPage extends StatefulWidget {
  const QuizPage({super.key, required this.sceneId});

  final String sceneId;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

enum _OptState { idle, picked, correct, wrong }

class _QuizPageState extends State<QuizPage> {
  late final List<QuizQuestion> _questions = _resolveQuestions();

  int _index = 0;
  int _correct = 0;
  int? _picked;
  bool _checked = false;
  bool _done = false;

  Scene? get _scene {
    for (final Scene s in MockData.scenes) {
      if (s.id == widget.sceneId) {
        return s;
      }
    }
    return null;
  }

  List<QuizQuestion> _resolveQuestions() {
    final List<QuizQuestion> list = MockData.questions
        .where((QuizQuestion q) => q.sceneId == widget.sceneId)
        .toList(growable: false);
    if (list.isNotEmpty) {
      return list;
    }
    return MockData.questions.take(5).toList(growable: false);
  }

  QuizQuestion get _current => _questions[_index];

  void _check() {
    if (_picked == null) {
      return;
    }
    setState(() {
      _checked = true;
      if (_picked == _current.answerIndex) {
        _correct += 1;
      }
    });
  }

  void _next() {
    if (_index >= _questions.length - 1) {
      _finish();
      return;
    }
    setState(() {
      _index += 1;
      _picked = null;
      _checked = false;
    });
  }

  void _finish() {
    context.learning.recordResult(
      QuizResult(
        sceneId: widget.sceneId,
        correct: _correct,
        total: _questions.length,
        at: DateTime.now(),
      ),
    );
    if (_correct == _questions.length) {
      context.learning.markSceneDone(widget.sceneId);
    }
    setState(() => _done = true);
  }

  void _restart() {
    setState(() {
      _index = 0;
      _correct = 0;
      _picked = null;
      _checked = false;
      _done = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('quiz.title'),
              subtitle: _scene?.title.of(context.language),
              back: true,
              border: false,
            ),
            if (_done)
              Expanded(child: _buildResult(context))
            else
              Expanded(child: _buildQuestion(context)),
          ],
        ),
      ),
      bottomNavigationBar: _done
          ? null
          : Container(
              decoration: BoxDecoration(
                color: p.canvas,
                border: Border(
                  top: BorderSide(color: p.line, width: AppStroke.hair),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.page,
                    AppSpace.sm + 2,
                    AppSpace.page,
                    AppSpace.md,
                  ),
                  child: AppButton(
                    label: _checked
                        ? (_index >= _questions.length - 1
                            ? context.t('quiz.finish')
                            : context.t('quiz.next'))
                        : context.t('quiz.check'),
                    expand: true,
                    onPressed: _checked ? _next : (_picked == null ? null : _check),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final AppPalette p = context.palette;
    final QuizQuestion q = _current;

    return AppScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.xs,
        AppSpace.page,
        AppSpace.xl,
      ),
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              context.tn('quiz.question', <String, String>{
                'n': '${_index + 1}',
              }),
              style: context.tt.labelMedium?.copyWith(
                color: p.inkSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              '$_correct / ${_index + (_checked ? 1 : 0)}',
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        AppProgressBar(
          value: (_index + 1) / _questions.length,
          height: 5,
          color: p.primary,
        ),
        const SizedBox(height: AppSpace.xl),

        // 题干
        AppCard(
          padding: const EdgeInsets.all(AppSpace.xl),
          tone: AppCardTone.muted,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                q.prompt,
                style: context.tt.titleLarge?.copyWith(
                  fontSize: 22,
                  height: 1.65,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                q.promptSub,
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),

        // 选项
        for (int i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.md),
            child: _OptionTile(
              letter: String.fromCharCode(65 + i),
              text: q.options[i],
              state: _stateOf(i),
              onTap: _checked
                  ? null
                  : () => setState(() => _picked = i),
            ),
          ),

        // 解析
        AnimatedSize(
          duration: AppMotion.base,
          curve: AppMotion.enter,
          alignment: Alignment.topCenter,
          child: _checked
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpace.sm),
                  child: AppCard(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          _picked == q.answerIndex
                              ? Icons.check_circle_rounded
                              : Icons.info_rounded,
                          size: 20,
                          color: _picked == q.answerIndex
                              ? p.success
                              : p.warning,
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                _picked == q.answerIndex
                                    ? context.t('quiz.correct')
                                    : context.t('quiz.wrong'),
                                style: context.tt.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: _picked == q.answerIndex
                                      ? p.success
                                      : p.warning,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                q.explain,
                                style: context.tt.bodySmall?.copyWith(
                                  color: p.inkSecondary,
                                  height: 1.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  _OptState _stateOf(int i) {
    if (!_checked) {
      return _picked == i ? _OptState.picked : _OptState.idle;
    }
    if (i == _current.answerIndex) {
      return _OptState.correct;
    }
    if (_picked == i) {
      return _OptState.wrong;
    }
    return _OptState.idle;
  }

  Widget _buildResult(BuildContext context) {
    final AppPalette p = context.palette;
    final double ratio = _questions.isEmpty
        ? 0.0
        : _correct / _questions.length;
    final bool passed = ratio >= 0.8;

    return AppScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.x2l,
        AppSpace.page,
        AppSpace.xl,
      ),
      children: <Widget>[
        Center(
          child: AppProgressRing(
            value: ratio,
            size: 148,
            strokeWidth: 8,
            color: passed ? p.primary : p.warning,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '$_correct',
                  style: context.tt.displaySmall?.copyWith(
                    fontSize: 44,
                    fontWeight: FontWeight.w600,
                    color: passed ? p.primary : p.warning,
                  ),
                ),
                Text(
                  '/ ${_questions.length}',
                  style: context.tt.labelMedium?.copyWith(color: p.inkMuted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        Text(
          context.t('quiz.result'),
          textAlign: TextAlign.center,
          style: context.tt.labelMedium?.copyWith(
            color: p.inkMuted,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          passed ? '这一课可以进入巩固了' : '再听一遍对话，然后重试',
          textAlign: TextAlign.center,
          style: context.tt.headlineSmall?.copyWith(height: 1.5),
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          _scene == null
              ? ''
              : '${_scene!.title.of(context.language)} · ${_scene!.theme.label}',
          textAlign: TextAlign.center,
          style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
        ),
        const SizedBox(height: AppSpace.xl),
        AppCard(
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: MetricBlock(
                      value: '$_correct',
                      unit: context.t('common.words'),
                      label: context.t('quiz.correct'),
                    ),
                  ),
                  Container(width: AppStroke.hair, height: 40, color: p.line),
                  Expanded(
                    child: Center(
                      child: MetricBlock(
                        value: '${_questions.length - _correct}',
                        unit: context.t('common.words'),
                        label: context.t('quiz.wrong'),
                        color: p.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        AppButton(
          label: context.t('quiz.again'),
          icon: Icons.replay_rounded,
          variant: AppButtonVariant.outline,
          expand: true,
          onPressed: _restart,
        ),
        const SizedBox(height: AppSpace.md),
        AppButton(
          label: context.t('quiz.backHome'),
          variant: AppButtonVariant.ghost,
          expand: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpace.sm,
          children: <Widget>[
            AppTag(label: _scene?.level.code ?? 'A1', dense: true),
            AppTag(label: _scene?.theme.label ?? '', dense: true),
          ],
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final String text;
  final _OptState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    late Color border;
    late Color background;
    late Color foreground;
    switch (state) {
      case _OptState.correct:
        border = p.success;
        background = fade(p.success, 0.10);
        foreground = p.success;
      case _OptState.wrong:
        border = p.danger;
        background = fade(p.danger, 0.08);
        foreground = p.danger;
      case _OptState.picked:
        border = p.primary;
        background = p.primarySoft;
        foreground = p.primary;
      case _OptState.idle:
        border = p.line;
        background = p.surface;
        foreground = p.inkSecondary;
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.enter,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.lg - 2,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: border, width: AppStroke.thick),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: state == _OptState.idle
                    ? p.surfaceMuted
                    : fade(foreground, 0.14),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Text(
                letter,
                style: context.tt.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: state == _OptState.idle ? p.inkMuted : foreground,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Text(
                text,
                style: context.tt.bodyLarge?.copyWith(
                  height: 1.6,
                  fontSize: 16.5,
                  color: state == _OptState.idle ? p.ink : foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
