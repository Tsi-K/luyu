import 'package:flutter/material.dart';

import '../../audio/audio_port.dart';
import '../../audio/audio_scope.dart';
import '../../audio/scoring/oral_scorer.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../content/guide_photo.dart';
import '../../content/learning_relations.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/asr_model_reminder.dart';
import '../../design/widgets/speech_playback_toggle.dart';
import 'widgets/practice_recorder.dart';
import 'widgets/rubric_panel.dart';
import 'widgets/script_link_card.dart';

String _kindLabel(BuildContext context, String kind) {
  switch (kind) {
    case 'food':
      return context.t('guide.kind.food');
    case 'craft':
      return context.t('guide.kind.craft');
    case 'service':
      return context.t('guide.kind.service');
    case 'specialty':
      return context.t('guide.kind.specialty');
    default:
      return context.t('guide.kind.attraction');
  }
}

class GuidePracticePage extends StatefulWidget {
  const GuidePracticePage({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<GuidePracticePage> createState() => _GuidePracticePageState();
}

class _GuidePracticePageState extends State<GuidePracticePage> {
  List<OralTask>? _tasks;
  int _index = 0;
  int _round = 0;
  SpeechPlayer? _speech;
  final Map<String, int> _scores = <String, int>{};
  OralScore? _autoScore;

  List<OralTask> get _list => _tasks ?? const <OralTask>[];

  OralTask get _task => _list[_index];

  GuideScript? get _script => _scriptFor(_task);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tasks != null) {
      return;
    }
    final ContentBundle bundle = ContentScope.of(context).bundle;
    _tasks = bundle.oral.byType('guidePractice');
    _index =
        _tasks!.isEmpty ? 0 : widget.initialIndex.clamp(0, _tasks!.length - 1);
  }

  @override
  void dispose() {
    _speech?.stop();
    super.dispose();
  }

  Future<void> _startSentence(ContentItem sentence) async {
    final SpeechPlayer speech = context.speech;
    _speech = speech;
    if (context.recorder.current == RecorderState.playing) {
      await context.recorder.stopPlayback();
    }
    final String? asset =
        ContentScope.of(context).bundle.media.audioFor(sentence.id);
    final double rate = context.settings.speechRate;
    if (asset != null) {
      try {
        if (await speech.playAsset(asset)) {
          return;
        }
      } on Object {
        // 资源不可播时退回系统 TTS。
      }
    }
    if (speech.supportsTts) {
      try {
        await speech.speak(sentence.text.zh, rate: rate);
      } on Object {}
    }
  }

  int get _totalScore =>
      _scores.values.fold<int>(0, (int sum, int score) => sum + score);

  void _save({bool next = false}) {
    context.learning.markPractised(
      _task.id,
      selfScore: _totalScore > 0
          ? _totalScore
          : _autoScore?.outOf(_task.rubric.maxScore),
    );
    if (!next) {
      return;
    }
    _speech?.stop();
    setState(() {
      if (_list.length > 1) {
        _index = (_index + 1) % _list.length;
      }
      _round += 1;
      _scores.clear();
      _autoScore = null;
    });
  }

  void _select(int i) {
    _speech?.stop();
    setState(() {
      _index = i;
      _round += 1;
      _scores.clear();
      _autoScore = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    if (_list.isEmpty) {
      return Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              AppTopBar(title: context.t('practice.guide'), back: true),
              Expanded(
                child: Center(
                  child: Text(
                    context.localized(
                      '内容包里还没有讲解练习',
                      'No guide practice is available in the content pack yet.',
                      'Belum ada latihan pemanduan dalam pek kandungan.',
                    ),
                    style: context.tt.bodyMedium?.copyWith(color: p.inkMuted),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final OralTask task = _task;
    final GuideScript? script = _script;
    final bool practised = context.learning.isPractised(task.id);
    final int expected = OralScorer.expectedSeconds(task);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('practice.guide'),
              subtitle: context.tn('practice.question', <String, String>{
                'n': '${_index + 1}',
                'total': '${_list.length}',
              }),
              back: true,
            ),
            Expanded(
              child: AppScrollView(
                children: <Widget>[
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.hardEdge,
                      itemCount: _list.length,
                      separatorBuilder: (BuildContext context, int _) =>
                          const SizedBox(width: AppSpace.sm),
                      itemBuilder: (BuildContext context, int i) {
                        final GuideScript? item = _scriptFor(_list[i]);
                        final String label =
                            item?.title.zh ?? _list[i].prompt.zh;
                        return ChoiceChip(
                          label: Text(label),
                          selected: i == _index,
                          onSelected: (_) => _select(i),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  const AsrModelReminder(),
                  const SizedBox(height: AppSpace.md),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            AppTag(label: task.level, dense: true),
                            const SizedBox(width: AppSpace.sm),
                            if (script != null)
                              AppTag(
                                label: _kindLabel(context, script.kind),
                                dense: true,
                                tone: AppTagTone.sand,
                              ),
                            const Spacer(),
                            if (practised)
                              AppTag(
                                label: context.t('practice.done'),
                                tone: AppTagTone.success,
                                dense: true,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.md),
                        Text(
                          task.prompt.zh,
                          style: context.tt.headlineSmall,
                        ),
                        if (task.prompt.en.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            task.prompt.en,
                            style: context.tt.bodySmall?.copyWith(
                              color: p.inkMuted,
                              height: 1.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpace.xs),
                        Text(
                          context.tn('practice.guideMeta', <String, String>{
                            'sec': '$expected',
                            'chars': '${script?.charCount ?? 0}',
                            'keywords': '${task.keywords.length}',
                          }),
                          style: context.tt.labelSmall?.copyWith(
                            color: p.inkMuted,
                          ),
                        ),
                        if (task.keywords.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpace.md),
                          Wrap(
                            spacing: AppSpace.sm,
                            runSpacing: AppSpace.sm,
                            children: <Widget>[
                              for (final String word in task.keywords)
                                AppTag(label: word, dense: true),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  if (script != null) ...<Widget>[
                    ScriptLinkCard(script: script),
                    const SizedBox(height: AppSpace.lg),
                  ],
                  PracticeRecorder(
                    key: ValueKey<String>('gp-${task.id}-$_round'),
                    targetSeconds: expected,
                    task: task,
                    onScore: (OralScore? score) {
                      final int? overall = score?.overall;
                      if (score == null ||
                          !score.isScored ||
                          overall == null ||
                          !mounted) {
                        return;
                      }
                      context.learning.recordFollowScore(task.id, overall);
                      setState(() => _autoScore = score);
                    },
                  ),
                  const SizedBox(height: AppSpace.lg),
                  if (script != null) ...<Widget>[
                    Text(
                      context.t('practice.scriptPeek'),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.lg,
                        AppSpace.sm,
                        AppSpace.lg,
                        AppSpace.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          GuidePhoto(id: script.id),
                          const SizedBox(height: AppSpace.sm),
                          Column(
                            children: <Widget>[
                              for (int i = 0; i < script.sentences.length; i++)
                                SpeechPlaybackToggle(
                                  key: ValueKey<String>(
                                    'gp.speech.${script.sentences[i].id}',
                                  ),
                                  player: context.speech,
                                  onStart: () =>
                                      _startSentence(script.sentences[i]),
                                  builder: (
                                    BuildContext context,
                                    SpeechPlaybackVisual visual,
                                    VoidCallback toggle,
                                  ) {
                                    return _ScriptSentence(
                                      sentence: script.sentences[i],
                                      index: i + 1,
                                      visual: visual,
                                      onPlay: toggle,
                                    );
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.lg),
                  ],
                  RubricPanel(
                    rubric: task.rubric,
                    values: _scores,
                    onChanged: (String dimension, int score) {
                      setState(() => _scores[dimension] = score);
                    },
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    context.t('practice.recordedNote'),
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _save(),
                          child: Text(context.t('practice.markDone')),
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => _save(next: true),
                          child: Text(context.t('practice.next')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.x3l),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  GuideScript? _scriptFor(OralTask task) {
    return LearningRelations.scriptForGuidePractice(
      ContentScope.of(context).bundle,
      task,
    );
  }
}

class _ScriptSentence extends StatelessWidget {
  const _ScriptSentence({
    required this.sentence,
    required this.index,
    required this.visual,
    required this.onPlay,
  });

  final ContentItem sentence;
  final int index;
  final SpeechPlaybackVisual visual;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Tooltip(
      message: speechPlaybackLabel(
        context,
        visual,
        idleLabel: context.t('detail.listen'),
      ),
      child: InkWell(
        onTap: onPlay,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          margin: const EdgeInsets.only(top: AppSpace.xs),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.sm,
            vertical: AppSpace.xs,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 22,
                child: Text(
                  '$index',
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      sentence.text.zh,
                      style: context.tt.bodyMedium?.copyWith(height: 1.7),
                    ),
                    if (sentence.text.pinyin.isNotEmpty)
                      Text(
                        sentence.text.pinyin,
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                          height: 1.6,
                        ),
                      ),
                    if (sentence.text.en.isNotEmpty)
                      Text(
                        sentence.text.en,
                        style: context.tt.bodySmall?.copyWith(
                          color: p.inkSecondary,
                          height: 1.5,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.xs),
                child: AnimatedSwitcher(
                  duration: AppMotion.fast,
                  child: SpeechPlaybackStateIcon(
                    key: ValueKey<SpeechPlaybackVisual>(visual),
                    visual: visual,
                    size: 18,
                    color: p.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
