import 'dart:async';

import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/guide_photo.dart';
import '../../content/content_scope.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/timer_ring.dart';
import '../follow_read/follow_read_bar.dart';
import 'widgets/rubric_panel.dart';

/// 讲解练习：对着讲解稿，把 75 秒的景点 / 特产介绍讲完整。
///
/// 与「随机问答」的区别在准备量：这里先把整篇稿子摊开，
/// 一句一句给出拼音，再让你连着讲一遍，最后按关键词自评。
String _kindLabel(String kind) {
  switch (kind) {
    case 'food':
      return '美食';
    case 'craft':
      return '手工艺';
    case 'service':
      return '服务';
    case 'specialty':
      return '特产';
    default:
      return '景点';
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
  List<GuideScript>? _scripts;
  int _index = 0;
  int _sentenceIndex = 0;
  Timer? _ticker;
  int _elapsed = 0;
  bool _running = false;
  final Map<String, int> _scores = <String, int>{};

  List<OralTask> get _list => _tasks ?? const <OralTask>[];

  OralTask get _task => _list[_index];

  GuideScript? get _script {
    final List<GuideScript> all = _scripts ?? const <GuideScript>[];
    final String wanted = _task.id.replaceFirst('gp.', 'gd.');
    for (final GuideScript script in all) {
      if (script.id == wanted) {
        return script;
      }
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tasks != null) {
      return;
    }
    final ContentBundle bundle = ContentScope.of(context).bundle;
    _tasks = bundle.oral.byType('guidePractice');
    _scripts = bundle.guide.scripts;
    _index =
        _tasks!.isEmpty ? 0 : widget.initialIndex.clamp(0, _tasks!.length - 1);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    if (_running) {
      _ticker?.cancel();
      final int seconds = _elapsed;
      setState(() => _running = false);
      if (seconds > 0) {
        context.learning.addRecordedSeconds(seconds);
      }
      return;
    }
    setState(() {
      _elapsed = 0;
      _running = true;
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsed += 1);
      }
    });
  }

  int get _totalScore =>
      _scores.values.fold<int>(0, (int sum, int score) => sum + score);

  void _save({bool next = false}) {
    context.learning.markPractised(
      _task.id,
      selfScore: _totalScore > 0 ? _totalScore : null,
    );
    if (!next) {
      return;
    }
    _ticker?.cancel();
    setState(() {
      if (_list.length > 1) {
        _index = (_index + 1) % _list.length;
      }
      _elapsed = 0;
      _running = false;
      _sentenceIndex = 0;
      _scores.clear();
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
                    '内容包里还没有讲解练习',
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
                      clipBehavior: Clip.none,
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
                          onSelected: (_) {
                            _ticker?.cancel();
                            setState(() {
                              _index = i;
                              _elapsed = 0;
                              _running = false;
                              _sentenceIndex = 0;
                              _scores.clear();
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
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
                                label: _kindLabel(script.kind),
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
                          '讲满 ${task.targetSec} 秒 · '
                          '${script?.charCount ?? 0} 字 · 关键词 '
                          '${task.keywords.length} 个',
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
                  Center(
                    child: TimerRing(
                      elapsed: Duration(seconds: _elapsed),
                      target: Duration(seconds: task.targetSec),
                      running: _running,
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  FilledButton.icon(
                    onPressed: _toggleTimer,
                    icon: Icon(
                      _running
                          ? Icons.stop_circle_outlined
                          : Icons.mic_none_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _running
                          ? context.t('practice.finish')
                          : context.t('practice.start'),
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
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
                          for (int i = 0; i < script.sentences.length; i++)
                            InkWell(
                              onTap: () => setState(() => _sentenceIndex = i),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              child: Container(
                                margin: const EdgeInsets.only(top: AppSpace.xs),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpace.sm,
                                  vertical: AppSpace.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: i == _sentenceIndex
                                      ? p.primarySoft
                                      : null,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    SizedBox(
                                      width: 22,
                                      child: Text(
                                        '${i + 1}',
                                        style: context.tt.labelSmall?.copyWith(
                                          color: i == _sentenceIndex
                                              ? p.primary
                                              : p.inkMuted,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            script.sentences[i].text.zh,
                                            style: context.tt.bodyMedium
                                                ?.copyWith(height: 1.7),
                                          ),
                                          if (script.sentences[i].text.pinyin
                                              .isNotEmpty)
                                            Text(
                                              script.sentences[i].text.pinyin,
                                              style: context.tt.labelSmall
                                                  ?.copyWith(
                                                color: p.inkMuted,
                                                height: 1.6,
                                              ),
                                            ),
                                          if (script
                                              .sentences[i].text.en.isNotEmpty)
                                            Text(
                                              script.sentences[i].text.en,
                                              style: context.tt.bodySmall
                                                  ?.copyWith(
                                                color: p.inkSecondary,
                                                height: 1.5,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
                  const SizedBox(height: AppSpace.lg),
                  if (script != null) ...<Widget>[
                    Text(
                      context.tn('practice.followSentence', <String, String>{
                        'n':
                            '${(_sentenceIndex < script.sentences.length ? _sentenceIndex : script.sentences.length - 1) + 1}',
                      }),
                      style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    FollowReadBar(
                      target: script
                          .sentences[_sentenceIndex < script.sentences.length
                              ? _sentenceIndex
                              : script.sentences.length - 1]
                          .text
                          .zh,
                      mediaId: script
                          .sentences[_sentenceIndex < script.sentences.length
                              ? _sentenceIndex
                              : script.sentences.length - 1]
                          .id,
                      sample: script
                          .sentences[_sentenceIndex < script.sentences.length
                              ? _sentenceIndex
                              : script.sentences.length - 1]
                          .text
                          .zh,
                      dense: true,
                    ),
                  ],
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
    final String wanted = task.id.replaceFirst('gp.', 'gd.');
    for (final GuideScript script in _scripts ?? const <GuideScript>[]) {
      if (script.id == wanted) {
        return script;
      }
    }
    return null;
  }
}
