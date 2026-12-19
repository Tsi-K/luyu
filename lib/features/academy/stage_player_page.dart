import 'package:flutter/material.dart';

import '../../audio/audio_scope.dart';
import '../../audio/audio_port.dart';
import '../../audio/scoring/oral_scorer.dart';
import '../../content/content_scope.dart';
import '../../core/answer_shuffle.dart';
import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/asr_model_reminder.dart';
import '../../design/widgets/app_hover_scale.dart';
import '../../design/widgets/speech_playback_toggle.dart';
import '../practice/widgets/practice_recorder.dart';
import '../assistant/ayou_assistant_scope.dart';
import 'academy_controller.dart';
import 'academy_l10n.dart';
import 'academy_models.dart';
import 'academy_review.dart';
import 'academy_widgets.dart';

String _stageUi(
  BuildContext context,
  String zh,
  String en,
  String ms,
) =>
    academyText(context, zh, en: en, ms: ms);

/// 通用关卡播放器：听辨门 / 词汇桥 / 句型拼图 / 角色对话 / 语音挑战 / Boss 关。
/// 所有错误自动转成错题种子入库；完成时写入星级与每日任务进度。
class StagePlayerPage extends StatefulWidget {
  const StagePlayerPage({super.key, required this.node, required this.stage});

  final JourneyNode node;
  final JourneyStage stage;

  @override
  State<StagePlayerPage> createState() => _StagePlayerPageState();
}

class _StagePlayerPageState extends State<StagePlayerPage> {
  final Set<String> _reviewRecorded = <String>{};
  int _wrongAttempts = 0;
  bool _finished = false;
  int _stars = 0;
  int _recorderEpoch = 0;

  // 单选（听辨）
  final Set<int> _wrongOptions = <int>{};
  List<int> _singleOrder = const <int>[];
  bool _singleSolved = false;
  String _singleFeedback = '';
  bool _singleCorrect = false;

  // 词汇配对
  int? _leftSelected;
  int? _rightSelected;
  final Set<int> _matchedPairs = <int>{};
  List<int> _vocabRightOrder = const <int>[];
  String _vocabMessage = '';
  bool _vocabMessageGood = false;

  // 拼句
  final List<int> _built = <int>[];
  final Set<int> _usedTokens = <int>{};
  List<int> _bankOrder = const <int>[];
  bool _sentenceSolved = false;
  String _sentenceFeedback = '';
  bool _sentenceGood = false;

  // 对话 / Boss
  int _beatIndex = 0;
  bool _beatSolved = false;
  final Set<int> _beatWrongChoices = <int>{};
  List<List<int>> _replyOrders = const <List<int>>[];
  String _dialogueFeedback = '';
  bool _dialogueGood = false;
  final List<_ChatLine> _chat = <_ChatLine>[];

  // 语音
  bool _hasRecording = false;
  int _recordedSeconds = 0;
  String _transcript = '';
  bool _answersPrepared = false;
  OralScore? _score;

  JourneyStage get stage => widget.stage;
  AcademyController get _academy => context.academy;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_answersPrepared) return;
    _answersPrepared = true;
    _shuffleAnswers();
    _reportQuestionContext();
  }

  /// 向全局阿游上报当前题目上下文：停留过久或连续答错时据此给提示。
  void _reportQuestionContext() {
    final String tip = _questionHintForContext();
    AyouAssistantScope.read(context)?.reportQuestionContext(
      pageId: _questionContextId(),
      hint: L10nText(zh: tip, en: tip, ms: tip),
      question: _questionTextForContext(),
    );
  }

  /// 对话 / Boss 的当前小回合；其它关卡只有一道题。
  int? get _contextBeatIndex {
    if (stage.kind != JourneyStageKind.dialogue &&
        stage.kind != JourneyStageKind.boss) {
      return null;
    }
    if (stage.beats.isEmpty) return null;
    return _beatIndex.clamp(0, stage.beats.length - 1);
  }

  String _questionContextId() {
    final int? beat = _contextBeatIndex;
    return beat == null ? 'stage:${stage.id}' : 'stage:${stage.id}:beat$beat';
  }

  String _questionTextForContext() {
    final int? beat = _contextBeatIndex;
    return beat == null
        ? journeyStagePrompt(stage, context.language)
        : stage.beats[beat].guest;
  }

  String _questionHintForContext() {
    final int? beat = _contextBeatIndex;
    if (beat != null) {
      for (final StageOption reply in stage.beats[beat].replies) {
        if (reply.correct && reply.feedback.trim().isNotEmpty) {
          return reply.feedback.trim();
        }
      }
    }
    return stage.explanation.trim().isNotEmpty
        ? stage.explanation.trim()
        : journeyStageKindHint(stage.kind, context.language);
  }

  void _reportAnswer({required bool correct, String? hint}) {
    final String tip = _questionHintForContext();
    AyouAssistantScope.read(context)?.reportAnswer(
      correct: correct,
      hint: hint,
      pageId: _questionContextId(),
      question: _questionTextForContext(),
      contextHint: L10nText(zh: tip, en: tip, ms: tip),
    );
  }

  /// 每次进入或点「再练」都重新洗牌；解答与反馈仍用数据里的原始索引。
  void _shuffleAnswers() {
    final AnswerShuffler shuffler = context.answerShuffler;
    switch (stage.kind) {
      case JourneyStageKind.listening:
        _singleOrder = shuffler.permutation(stage.options.length);
        break;
      case JourneyStageKind.vocab:
        _vocabRightOrder = shuffler.permutation(stage.pairs.length);
        break;
      case JourneyStageKind.sentence:
        _bankOrder = shuffler.permutation(stage.chunks.length);
        break;
      case JourneyStageKind.dialogue:
      case JourneyStageKind.boss:
        _replyOrders = <List<int>>[
          for (final DialogueBeat beat in stage.beats)
            shuffler.permutation(beat.replies.length),
        ];
        break;
      case JourneyStageKind.speaking:
        break;
    }
  }

  void _recordReview(ReviewItem seed) {
    if (_reviewRecorded.add(seed.id)) {
      _academy.recordMistake(seed);
    }
  }

  int _attemptStars() {
    if (_wrongAttempts == 0) return 3;
    if (_wrongAttempts == 1) return 2;
    return 1;
  }

  void _finish([int? forcedStars]) {
    if (_finished) return;
    final int stars = (forcedStars ?? _attemptStars()).clamp(1, 3);
    _academy.recordStage(
      stageId: stage.id,
      nodeId: widget.node.id,
      kind: stage.kind,
      stars: stars,
    );
    setState(() {
      _finished = true;
      _stars = stars;
    });
  }

  void _resetForRetry() {
    setState(() {
      _shuffleAnswers();
      _finished = false;
      _stars = 0;
      _wrongAttempts = 0;
      _reviewRecorded.clear();

      _wrongOptions.clear();
      _singleSolved = false;
      _singleFeedback = '';
      _singleCorrect = false;

      _leftSelected = null;
      _rightSelected = null;
      _matchedPairs.clear();
      _vocabMessage = '';
      _vocabMessageGood = false;

      _built.clear();
      _usedTokens.clear();
      _sentenceSolved = false;
      _sentenceFeedback = '';
      _sentenceGood = false;

      _beatIndex = 0;
      _beatSolved = false;
      _beatWrongChoices.clear();
      _dialogueFeedback = '';
      _dialogueGood = false;
      _chat.clear();

      _hasRecording = false;
      _recordedSeconds = 0;
      _transcript = '';
      _recorderEpoch += 1;
    });
    _reportQuestionContext();
  }

  // ---------------------------------------------------------------------------
  // 单选 / 听辨
  // ---------------------------------------------------------------------------
  void _chooseSingle(int index) {
    if (_finished || _singleSolved) return;
    final StageOption option = stage.options[index];
    if (option.correct) {
      setState(() {
        _singleSolved = true;
        _singleCorrect = true;
        _singleFeedback = option.feedback;
      });
      _finish();
      _reportAnswer(correct: true);
    } else {
      _wrongAttempts += 1;
      _recordReview(seedFromListening(
          node: widget.node, stage: stage, now: _academy.now));
      setState(() {
        _wrongOptions.add(index);
        _singleCorrect = false;
        _singleFeedback = option.feedback;
      });
      _reportAnswer(
        correct: false,
        hint: option.feedback.trim().isNotEmpty
            ? option.feedback.trim()
            : stage.explanation,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 词汇配对
  // ---------------------------------------------------------------------------
  void _tapLeft(int index) {
    if (_finished || _matchedPairs.contains(index)) return;
    setState(() {
      _leftSelected = _leftSelected == index ? null : index;
      _rightSelected = null;
      _vocabMessage = '';
    });
  }

  void _tapRight(int rightIndex) {
    if (_finished || _matchedPairs.contains(rightIndex)) return;
    final int? left = _leftSelected;
    if (left == null) {
      setState(() {
        _vocabMessage = _stageUi(
          context,
          '先点左边的中文词，再点右边对应的意思。',
          'First tap a Chinese word on the left, then its meaning on the right.',
          'Ketik perkataan Cina di kiri dahulu, kemudian maksudnya di kanan.',
        );
        _vocabMessageGood = false;
      });
      return;
    }
    if (left == rightIndex) {
      setState(() {
        _matchedPairs.add(left);
        _leftSelected = null;
        _rightSelected = null;
        _vocabMessage = _stageUi(
          context,
          '配对成功：${stage.pairs[left].zh}（${stage.pairs[left].pinyin}）＝ ${stage.pairs[left].en}',
          'Matched: ${stage.pairs[left].zh} (${stage.pairs[left].pinyin}) = ${stage.pairs[left].en}',
          'Padan: ${stage.pairs[left].zh} (${stage.pairs[left].pinyin}) = ${stage.pairs[left].en}',
        );
        _vocabMessageGood = true;
      });
      if (_matchedPairs.length == stage.pairs.length) {
        _finish();
      }
      _reportAnswer(correct: true);
    } else {
      _wrongAttempts += 1;
      _recordReview(seedFromVocab(
        node: widget.node,
        stage: stage,
        pairIndex: left,
        now: _academy.now,
      ));
      setState(() {
        _vocabMessage = _stageUi(
          context,
          '「${stage.pairs[left].zh}」和「${stage.pairs[rightIndex].en}」不是一对，再想想。',
          '"${stage.pairs[left].zh}" and "${stage.pairs[rightIndex].en}" do not match yet. Try again.',
          '"${stage.pairs[left].zh}" dan "${stage.pairs[rightIndex].en}" belum sepadan. Cuba lagi.',
        );
        _vocabMessageGood = false;
        _leftSelected = null;
        _rightSelected = null;
      });
      _reportAnswer(
        correct: false,
        hint: _stageUi(
          context,
          '「${stage.pairs[left].zh}」和「${stage.pairs[rightIndex].en}」不是一对，再想想。',
          '"${stage.pairs[left].zh}" and "${stage.pairs[rightIndex].en}" do not match yet. Try again.',
          '"${stage.pairs[left].zh}" dan "${stage.pairs[rightIndex].en}" belum sepadan. Cuba lagi.',
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 拼句
  // ---------------------------------------------------------------------------
  void _tapBank(int chunkIndex) {
    if (_finished || _sentenceSolved || _usedTokens.contains(chunkIndex))
      return;
    setState(() {
      _usedTokens.add(chunkIndex);
      _built.add(chunkIndex);
      _sentenceFeedback = '';
    });
  }

  void _undoToken() {
    if (_finished || _sentenceSolved || _built.isEmpty) return;
    setState(() {
      final int removed = _built.removeLast();
      _usedTokens.remove(removed);
    });
  }

  void _resetSentence() {
    if (_finished || _sentenceSolved) return;
    setState(() {
      _built.clear();
      _usedTokens.clear();
      _sentenceFeedback = '';
    });
  }

  void _submitSentence() {
    if (_finished || _sentenceSolved || _built.isEmpty) return;
    bool correct = _built.length == stage.chunks.length;
    if (correct) {
      for (int i = 0; i < _built.length; i++) {
        if (_built[i] != i) {
          correct = false;
          break;
        }
      }
    }
    if (correct) {
      setState(() {
        _sentenceSolved = true;
        _sentenceGood = true;
        _sentenceFeedback = stage.explanation;
      });
      _finish();
      _reportAnswer(correct: true);
    } else {
      _wrongAttempts += 1;
      _recordReview(
          seedFromSentence(node: widget.node, stage: stage, now: _academy.now));
      setState(() {
        _sentenceGood = false;
        _sentenceFeedback = _stageUi(
          context,
          '顺序还不太对。${stage.explanation}',
          'Not quite in order yet. Check the word order and try again.',
          'Urutannya belum betul. Semak susunan perkataan dan cuba lagi.',
        );
        _built.clear();
        _usedTokens.clear();
      });
      _reportAnswer(
        correct: false,
        hint: _stageUi(
          context,
          '顺序还不太对。${stage.explanation}',
          'Not quite in order yet. Check the word order and try again.',
          'Urutannya belum betul. Semak susunan perkataan dan cuba lagi.',
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 对话 / Boss
  // ---------------------------------------------------------------------------
  void _chooseReply(int index) {
    if (_finished || _beatSolved) return;
    final DialogueBeat beat = stage.beats[_beatIndex];
    final StageOption reply = beat.replies[index];
    if (reply.correct) {
      setState(() {
        _beatSolved = true;
        _dialogueGood = true;
        _dialogueFeedback = reply.feedback;
        _chat
          ..add(_ChatLine(text: beat.guest, guest: true))
          ..add(_ChatLine(text: reply.text, guest: false));
      });
      if (_beatIndex == stage.beats.length - 1) {
        _finish();
      }
      _reportAnswer(correct: true);
    } else {
      _wrongAttempts += 1;
      _recordReview(seedFromDialogue(
        node: widget.node,
        stage: stage,
        beatIndex: _beatIndex,
        now: _academy.now,
      ));
      setState(() {
        _beatWrongChoices.add(index);
        _dialogueGood = false;
        _dialogueFeedback = reply.feedback;
      });
      _reportAnswer(
        correct: false,
        hint: reply.feedback.trim().isNotEmpty
            ? reply.feedback.trim()
            : stage.explanation,
      );
    }
  }

  void _nextBeat() {
    if (_finished || !_beatSolved) return;
    setState(() {
      _beatIndex += 1;
      _beatSolved = false;
      _beatWrongChoices.clear();
      _dialogueFeedback = '';
      _dialogueGood = false;
    });
    _reportQuestionContext();
  }

  // ---------------------------------------------------------------------------
  // 语音挑战
  // ---------------------------------------------------------------------------
  void _onSpoken(int seconds) {
    if (_finished) return;
    setState(() {
      _hasRecording = true;
      _recordedSeconds = seconds;
      _score = null;
    });
  }

  void _onTranscript(String text) {
    if (!mounted || _finished) return;
    final String trimmed = text.trim();
    if (trimmed == _transcript) return;
    setState(() => _transcript = trimmed);
  }

  List<String> _coveredKeywords() {
    final SpeakingTask? task = stage.speaking;
    if (task == null || _transcript.isEmpty) return const <String>[];
    return task.keywords.where(_transcript.contains).toList(growable: false);
  }

  void _selfAssess({required bool full}) {
    if (_finished) return;
    if (!full) {
      _recordReview(
          seedFromSpeaking(node: widget.node, stage: stage, now: _academy.now));
      _finish(2);
      _reportAnswer(
        correct: false,
        hint: _stageUi(
          context,
          '先听清示范的节奏，再把关键词说全；说慢一点没关系。',
          'Listen for the rhythm in the demo, then include every key word; speaking slowly is fine.',
          'Dengar rentak pada demo, kemudian sebut semua kata kunci; bercakap perlahan tidak mengapa.',
        ),
      );
    } else {
      _finish(3);
      _reportAnswer(correct: true);
    }
  }

  void _practiceAgain() {
    setState(() {
      _hasRecording = false;
      _recordedSeconds = 0;
      _transcript = '';
      _score = null;
      _recorderEpoch += 1;
    });
  }

  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = academyAccent(p, widget.node.accentIndex);
    return AcademyPageScaffold(
      title: journeyStageTitle(stage, context.language),
      eyebrow:
          '${journeyNodeTitle(widget.node, context.language)} · ${journeyStageKindLabel(stage.kind, context.language)}',
      subtitle: journeyStageKindHint(stage.kind, context.language),
      bottomBar: _finished
          ? _DoneBar(
              stars: _stars,
              onDone: () => Navigator.of(context).pop(),
              onRetry: _resetForRetry)
          : null,
      children: <Widget>[
        _StageIntro(
          node: widget.node,
          stage: stage,
          accent: accent,
          stars: _finished ? _stars : _academy.starsFor(stage.id),
          wrongAttempts: _wrongAttempts,
        ),
        if (stage.kind == JourneyStageKind.speaking) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          const AsrModelReminder(),
        ],
        const SizedBox(height: AppSpace.lg),
        ..._buildBody(context, accent),
      ],
    );
  }

  List<Widget> _buildBody(BuildContext context, Color accent) {
    switch (stage.kind) {
      case JourneyStageKind.listening:
        return _buildListening(context, accent);
      case JourneyStageKind.vocab:
        return _buildVocab(context, accent);
      case JourneyStageKind.sentence:
        return _buildSentence(context, accent);
      case JourneyStageKind.dialogue:
      case JourneyStageKind.boss:
        return _buildDialogue(context, accent);
      case JourneyStageKind.speaking:
        return _buildSpeaking(context, accent);
    }
  }

  List<Widget> _buildListening(BuildContext context, Color accent) {
    final bool solved = _singleSolved;
    return <Widget>[
      AcademyPanel(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(journeyStagePrompt(stage, context.language),
                style: context.tt.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700, height: 1.5)),
            const SizedBox(height: AppSpace.lg),
            _ListenButton(
              text: stage.ttsText ?? '',
              label: _stageUi(context, '播放示范音', 'Play demo', 'Main demo'),
              mediaId: 'academy.${stage.id}',
            ),
            if (solved) ...<Widget>[
              const SizedBox(height: AppSpace.lg),
              Text(stage.ttsText ?? '',
                  style: context.tt.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700, height: 1.4)),
              if (stage.answerPinyin.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpace.xs),
                Text(stage.answerPinyin,
                    style: context.tt.bodySmall
                        ?.copyWith(color: context.palette.inkMuted)),
              ],
            ],
          ],
        ),
      ),
      const SizedBox(height: AppSpace.lg),
      for (final int originalIndex in _singleOrder)
        academyOption(
          key: ValueKey<String>('stage.option.$originalIndex'),
          label: stage.options[originalIndex].text,
          look: solved && stage.options[originalIndex].correct
              ? OptionLook.correct
              : (_wrongOptions.contains(originalIndex)
                  ? OptionLook.wrong
                  : OptionLook.idle),
          onTap: solved ? null : () => _chooseSingle(originalIndex),
        ),
      if (_singleFeedback.isNotEmpty)
        FeedbackCard(
          correct: _singleCorrect,
          title: _stageUi(
            context,
            _singleCorrect ? '答对了！+$_stars 星' : '还差一点，再试一次',
            _singleCorrect ? 'Correct! +$_stars stars' : 'Almost — try again',
            _singleCorrect
                ? 'Betul! +$_stars bintang'
                : 'Hampir betul — cuba lagi',
          ),
          message: _singleFeedback,
          explanation: _singleCorrect ? stage.explanation : '',
        ),
    ];
  }

  List<Widget> _buildVocab(BuildContext context, Color accent) {
    final AppPalette p = context.palette;
    final int n = stage.pairs.length;
    final List<int> rightOrder = _vocabRightOrder;
    return <Widget>[
      Text(journeyStagePrompt(stage, context.language),
          style: context.tt.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700, height: 1.5)),
      const SizedBox(height: AppSpace.md),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              children: <Widget>[
                for (int i = 0; i < n; i++)
                  _MatchTile(
                    key: ValueKey<String>('vocab.left.$i'),
                    text: stage.pairs[i].zh,
                    sub: stage.pairs[i].pinyin,
                    selected: _leftSelected == i,
                    matched: _matchedPairs.contains(i),
                    onTap: () => _tapLeft(i),
                    accent: accent,
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Column(
              children: <Widget>[
                for (final int rightIndex in rightOrder)
                  _MatchTile(
                    key: ValueKey<String>('vocab.right.$rightIndex'),
                    text: stage.pairs[rightIndex].en,
                    sub:
                        stage.pairs[rightIndex].ms != stage.pairs[rightIndex].en
                            ? stage.pairs[rightIndex].ms
                            : null,
                    selected: _rightSelected == rightIndex,
                    matched: _matchedPairs.contains(rightIndex),
                    onTap: () => _tapRight(rightIndex),
                    accent: accent,
                  ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpace.md),
      if (_vocabMessage.isNotEmpty)
        FeedbackCard(
          correct: _vocabMessageGood,
          title: _vocabMessageGood
              ? (_finished
                  ? _stageUi(
                      context,
                      '全部配对成功！+$_stars 星',
                      'All matched! +$_stars stars',
                      'Semua padan! +$_stars bintang',
                    )
                  : _stageUi(context, '配对成功', 'Matched', 'Padan'))
              : _stageUi(
                  context,
                  '这两张还不是一对',
                  'Not a pair yet',
                  'Belum sepadan',
                ),
          message: _vocabMessage,
          explanation: _finished ? _vocabSummary(context) : '',
        ),
      if (!_finished) ...<Widget>[
        const SizedBox(height: AppSpace.sm),
        Text(
            _stageUi(
              context,
              '已配对 ${_matchedPairs.length}/$n 对',
              'Matched ${_matchedPairs.length}/$n pairs',
              '${_matchedPairs.length}/$n pasangan dipadan',
            ),
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted)),
      ] else ...<Widget>[
        const SizedBox(height: AppSpace.md),
        _VocabSummary(pairs: stage.pairs),
      ],
    ];
  }

  String _vocabSummary(BuildContext context) {
    final String words = stage.pairs.map((VocabPair p) => p.zh).join('、');
    return _stageUi(
      context,
      '把四个词大声读一遍：$words。',
      'Read all four words aloud: $words.',
      'Baca kesemua empat perkataan dengan kuat: $words.',
    );
  }

  List<Widget> _buildSentence(BuildContext context, Color accent) {
    final AppPalette p = context.palette;
    return <Widget>[
      Text(journeyStagePrompt(stage, context.language),
          style: context.tt.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700, height: 1.5)),
      const SizedBox(height: AppSpace.md),
      Container(
        key: const ValueKey<String>('sentence.builtArea'),
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 92),
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: p.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: _sentenceGood ? p.success : p.line),
        ),
        child: _built.isEmpty
            ? Center(
                child: Text(
                    _stageUi(
                      context,
                      '点下面的词块，按顺序拼成一句话',
                      'Tap the chunks below in order to build the sentence',
                      'Ketik serpihan di bawah mengikut urutan untuk membina ayat',
                    ),
                    style: context.tt.bodySmall?.copyWith(color: p.inkMuted)),
              )
            : Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: <Widget>[
                  for (final int idx in _built)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: _sentenceGood
                            ? fade(p.success, 0.16)
                            : p.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(stage.chunks[idx],
                          style: context.tt.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
      ),
      const SizedBox(height: AppSpace.md),
      if (!_sentenceSolved)
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final int idx in _bankOrder)
              if (!_usedTokens.contains(idx))
                OutlinedButton(
                  key: ValueKey<String>('sentence.token.$idx'),
                  onPressed: () => _tapBank(idx),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.ink,
                    side: BorderSide(color: p.line),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md)),
                  ),
                  child: Text(stage.chunks[idx],
                      style: const TextStyle(fontSize: 15)),
                ),
          ],
        ),
      if (_sentenceSolved) ...<Widget>[
        Text(stage.answer,
            style: context.tt.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700, height: 1.5)),
        if (stage.answerPinyin.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpace.xs),
          Text(stage.answerPinyin,
              style: context.tt.bodySmall
                  ?.copyWith(color: p.inkMuted, height: 1.6)),
        ],
      ],
      const SizedBox(height: AppSpace.md),
      if (!_sentenceSolved)
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            OutlinedButton.icon(
              key: const ValueKey<String>('sentence.undo'),
              onPressed: _built.isEmpty ? null : _undoToken,
              icon: const Icon(Icons.backspace_outlined, size: 17),
              label: Text(_stageUi(
                context,
                '撤销一块',
                'Undo',
                'Batal satu',
              )),
            ),
            TextButton(
              key: const ValueKey<String>('sentence.reset'),
              onPressed: _built.isEmpty ? null : _resetSentence,
              child: Text(_stageUi(
                context,
                '重新排',
                'Reset',
                'Susun semula',
              )),
            ),
          ],
        ),
      if (_sentenceFeedback.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpace.lg),
        FeedbackCard(
          correct: _sentenceGood,
          title: _stageUi(
            context,
            _sentenceGood ? '拼对啦！+$_stars 星' : '顺序还不太对',
            _sentenceGood
                ? 'Sentence built! +$_stars stars'
                : 'Not quite in order yet',
            _sentenceGood
                ? 'Ayat lengkap! +$_stars bintang'
                : 'Urutannya belum betul',
          ),
          message: _sentenceGood ? stage.explanation : _sentenceFeedback,
        ),
      ],
      if (!_sentenceSolved) ...<Widget>[
        const SizedBox(height: AppSpace.lg),
        AppButton(
          key: const ValueKey<String>('sentence.submit'),
          label: _stageUi(
            context,
            '提交拼句',
            'Check sentence',
            'Semak ayat',
          ),
          expand: true,
          onPressed: _built.isEmpty ? null : _submitSentence,
        ),
      ],
    ];
  }

  List<Widget> _buildDialogue(BuildContext context, Color accent) {
    final AppPalette p = context.palette;
    final bool boss = stage.kind == JourneyStageKind.boss;
    final DialogueBeat beat = stage.beats[_beatIndex];
    return <Widget>[
      Row(
        children: <Widget>[
          AcademyTag(
              _stageUi(
                context,
                boss
                    ? 'Boss 关 · 第 ${_beatIndex + 1}/${stage.beats.length} 轮'
                    : '第 ${_beatIndex + 1}/${stage.beats.length} 轮',
                boss
                    ? 'Boss · Round ${_beatIndex + 1}/${stage.beats.length}'
                    : 'Round ${_beatIndex + 1}/${stage.beats.length}',
                boss
                    ? 'Boss · Pusingan ${_beatIndex + 1}/${stage.beats.length}'
                    : 'Pusingan ${_beatIndex + 1}/${stage.beats.length}',
              ),
              tone: boss ? AppTagTone.clay : AppTagTone.primary),
          const Spacer(),
          if (_wrongAttempts > 0)
            Text(
                _stageUi(
                  context,
                  '已尝试 $_wrongAttempts 次，完成仍可得星',
                  'Attempts: $_wrongAttempts — you can still earn stars',
                  'Cubaan: $_wrongAttempts — anda masih boleh dapat bintang',
                ),
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted)),
        ],
      ),
      const SizedBox(height: AppSpace.md),
      if (boss)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpace.md),
          margin: const EdgeInsets.only(bottom: AppSpace.md),
          decoration: BoxDecoration(
              color: fade(p.clay, 0.08),
              borderRadius: BorderRadius.circular(AppRadius.md)),
          child: Text(journeyStagePrompt(stage, context.language),
              style: context.tt.bodySmall
                  ?.copyWith(height: 1.6, color: p.inkSecondary)),
        ),
      ..._buildChat(context),
      _GuestBubble(
          text: beat.guest,
          accent: accent,
          guestName: _stageUi(
            context,
            boss ? '着急的客人' : '客人',
            boss ? 'Anxious guest' : 'Guest',
            boss ? 'Tetamu cemas' : 'Tetamu',
          )),
      const SizedBox(height: AppSpace.md),
      if (!_beatSolved) ...<Widget>[
        Text(
            _stageUi(
              context,
              '你来回应：',
              'Your reply:',
              'Jawapan anda:',
            ),
            style: context.tt.labelMedium
                ?.copyWith(color: p.inkMuted, fontWeight: FontWeight.w600)),
        const SizedBox(height: AppSpace.sm),
        for (final int originalIndex in _replyOrders[_beatIndex])
          academyOption(
            key: ValueKey<String>('beat.$_beatIndex.reply.$originalIndex'),
            label: beat.replies[originalIndex].text,
            look: _beatWrongChoices.contains(originalIndex)
                ? OptionLook.wrong
                : OptionLook.idle,
            onTap: _beatWrongChoices.contains(originalIndex)
                ? null
                : () => _chooseReply(originalIndex),
          ),
      ] else ...<Widget>[
        _LearnerBubble(
            text: beat.replies.firstWhere((StageOption o) => o.correct).text,
            accent: accent),
      ],
      if (_dialogueFeedback.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpace.sm),
        FeedbackCard(
          correct: _dialogueGood,
          title: _dialogueGood
              ? (_finished
                  ? _stageUi(
                      context,
                      '稳住了！+$_stars 星',
                      'Handled! +$_stars stars',
                      'Terkawal! +$_stars bintang',
                    )
                  : _stageUi(
                      context,
                      '接得好！',
                      'Good reply!',
                      'Jawapan bagus!',
                    ))
              : _stageUi(
                  context,
                  '再想想：这样说会怎样？',
                  'Think again: how would that sound?',
                  'Fikir semula: bagaimana bunyinya?',
                ),
          message: _dialogueFeedback,
          explanation: _finished && _dialogueGood ? stage.explanation : '',
        ),
      ],
      if (_beatSolved && !_finished) ...<Widget>[
        const SizedBox(height: AppSpace.lg),
        AppButton(
          key: const ValueKey<String>('beat.next'),
          label: _stageUi(
            context,
            '继续 · 下一轮',
            'Continue · Next round',
            'Teruskan · Pusingan seterusnya',
          ),
          expand: true,
          icon: Icons.arrow_forward_rounded,
          onPressed: _nextBeat,
        ),
      ],
    ];
  }

  List<Widget> _buildChat(BuildContext context) {
    if (_chat.isEmpty) return const <Widget>[];
    // 已完成轮次的气泡留在页面上，让学习者看到对话怎么一步步被自己带向解决。
    final List<Widget> out = <Widget>[];
    for (int i = 0; i + 1 < _chat.length; i += 2) {
      final _ChatLine guest = _chat[i];
      final _ChatLine mine = _chat[i + 1];
      out.add(Text(
          _stageUi(
            context,
            '第 ${i ~/ 2 + 1} 轮',
            'Round ${i ~/ 2 + 1}',
            'Pusingan ${i ~/ 2 + 1}',
          ),
          style: context.tt.labelSmall
              ?.copyWith(color: context.palette.inkMuted)));
      out.add(const SizedBox(height: 4));
      out.add(_GuestBubble(
          text: guest.text,
          accent: Colors.transparent,
          guestName: _stageUi(context, '客人', 'Guest', 'Tetamu'),
          compact: true));
      out.add(const SizedBox(height: 6));
      out.add(_LearnerBubble(
          text: mine.text, accent: Colors.transparent, compact: true));
      out.add(const SizedBox(height: AppSpace.md));
    }
    return out;
  }

  List<Widget> _buildSpeaking(BuildContext context, Color accent) {
    final AppPalette p = context.palette;
    final SpeakingTask task = stage.speaking!;
    final String covered = _coveredKeywords().join(
      _stageUi(context, '、', ', ', ', '),
    );
    final String keywordsJoined = task.keywords.join(
      _stageUi(context, '、', ', ', ', '),
    );
    return <Widget>[
      AcademyPanel(
        tone: AppCardTone.primary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(journeyStagePrompt(stage, context.language),
                style: context.tt.labelMedium
                    ?.copyWith(color: p.inkSecondary, height: 1.5)),
            const SizedBox(height: AppSpace.md),
            Text(task.targetZh,
                style: context.tt.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700, height: 1.6)),
            const SizedBox(height: AppSpace.sm),
            Text(task.pinyin,
                style: context.tt.bodySmall
                    ?.copyWith(color: p.inkSecondary, height: 1.7)),
            const SizedBox(height: AppSpace.md),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: <Widget>[
                for (final String word in task.keywords)
                  AcademyTag(word, tone: AppTagTone.sand),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Row(
              children: <Widget>[
                _ListenButton(
                  text: task.targetZh,
                  label: _stageUi(context, '听示范', 'Listen', 'Dengar'),
                  compact: true,
                  mediaId: 'academy.${stage.id}',
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                    child: Text(
                        _stageUi(
                          context,
                          '参考 ${task.targetSeconds} 秒',
                          'About ${task.targetSeconds} sec',
                          'Kira-kira ${task.targetSeconds} saat',
                        ),
                        style: context.tt.labelSmall
                            ?.copyWith(color: p.inkMuted))),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.lg),
      InfoNote(
          text: journeySpeakingTip(stage, task, context.language),
          icon: Icons.lightbulb_outline_rounded,
          color: accent),
      const SizedBox(height: AppSpace.lg),
      if (!_finished) ...<Widget>[
        AcademyPanel(
          child: Column(
            children: <Widget>[
              Text(
                  _stageUi(
                    context,
                    '轮到你开口',
                    'Your turn to speak',
                    'Giliran anda bertutur',
                  ),
                  style: context.tt.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpace.md),
              PracticeRecorder(
                key: ValueKey<String>('stage.recorder.$_recorderEpoch'),
                targetSeconds: task.targetSeconds,
                referenceText: task.targetZh,
                scoringKeywords: task.keywords,
                scoringTargetSeconds: task.targetSeconds,
                scoreKindLabel: _stageUi(
                  context,
                  '语音挑战 · 本机参考分',
                  'Voice challenge · On-device reference',
                  'Cabaran bertutur · Rujukan peranti',
                ),
                scoreNoScoreKindLabel: _stageUi(
                  context,
                  '语音挑战 · 本次未出分',
                  'Voice challenge · No score this time',
                  'Cabaran bertutur · Tiada markah kali ini',
                ),
                onStopped: _onSpoken,
                onTranscript: _onTranscript,
                onScore: (OralScore? score) {
                  if (!mounted) {
                    return;
                  }
                  setState(() => _score = score);
                  final int? overall = score?.overall;
                  if (score != null && score.isScored && overall != null) {
                    context.learning.recordFollowScore(stage.id, overall);
                  }
                },
              ),
            ],
          ),
        ),
        if (_hasRecording) ...<Widget>[
          if (_transcript.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            InfoNote(
              text: _coveredKeywords().isEmpty
                  ? _stageUi(
                      context,
                      '识别到的文字：$_transcript。暂时没匹配到要点关键词，可能是识别偏差或还没说全，可以再录一次；识别文字只作参考，不参与星级。',
                      'Recognised text: $_transcript. No key words matched yet—recognition may be off or the line is incomplete. You can record again; the transcript is reference only and does not affect stars.',
                      'Teks dikenali: $_transcript. Belum ada kata kunci yang sepadan—mungkin pengenalan tersasar atau ayat belum lengkap. Anda boleh rakam semula; teks hanya rujukan dan tidak mempengaruhi bintang.',
                    )
                  : _stageUi(
                      context,
                      '识别到的文字：$_transcript。已听到要点：$covered（${_coveredKeywords().length}/${task.keywords.length}）。识别文字只作参考，不参与星级。',
                      'Recognised text: $_transcript. Key words heard: $covered (${_coveredKeywords().length}/${task.keywords.length}). The transcript is reference only and does not affect stars.',
                      'Teks dikenali: $_transcript. Kata kunci didengar: $covered (${_coveredKeywords().length}/${task.keywords.length}). Teks hanya rujukan dan tidak mempengaruhi bintang.',
                    ),
              icon: Icons.record_voice_over_rounded,
              color: accent,
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          Text(
              _stageUi(
                context,
                '对照目标句自评：要点（$keywordsJoined）说到了吗？',
                'Self-check against the target: did you include the key points ($keywordsJoined)?',
                'Semak sendiri dengan ayat sasaran: adakah anda menyebut perkara penting ($keywordsJoined)?',
              ),
              style: context.tt.bodyMedium?.copyWith(height: 1.6)),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: <Widget>[
              AppButton(
                key: const ValueKey<String>('speaking.full'),
                label: _stageUi(
                  context,
                  '都说到了 · 3 星',
                  'Got them all · 3 stars',
                  'Semua disebut · 3 bintang',
                ),
                size: AppButtonSize.sm,
                variant: AppButtonVariant.primary,
                onPressed: () => _selfAssess(full: true),
              ),
              AppButton(
                key: const ValueKey<String>('speaking.partial'),
                label: _stageUi(
                  context,
                  '还不太熟 · 2 星并回炉',
                  'Still unsure · 2 stars + review',
                  'Masih belum lancar · 2 bintang + ulang kaji',
                ),
                size: AppButtonSize.sm,
                variant: AppButtonVariant.tonal,
                onPressed: () => _selfAssess(full: false),
              ),
              AppButton(
                key: const ValueKey<String>('speaking.again'),
                label: _stageUi(
                  context,
                  '再录一次',
                  'Record again',
                  'Rakam semula',
                ),
                size: AppButtonSize.sm,
                variant: AppButtonVariant.ghost,
                onPressed: _practiceAgain,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            _stageUi(
              context,
              '${_score?.isScored == true ? '本机参考分对照目标句、要点与节奏，仅供练习；' : '识别文字只作参考，'}星级仍由你对照目标自评。${_recordedSeconds > 0 ? '本次录音 $_recordedSeconds 秒。' : ''}',
              '${_score?.isScored == true ? 'The on-device reference compares your line, key points and rhythm for practice only; ' : 'The transcript is reference only; '}stars come from your self-check.${_recordedSeconds > 0 ? ' This recording: $_recordedSeconds s.' : ''}',
              '${_score?.isScored == true ? 'Rujukan peranti membandingkan ayat, kata kunci dan rentak untuk latihan sahaja; ' : 'Teks hanya rujukan; '}bintang berdasarkan penilaian sendiri.${_recordedSeconds > 0 ? ' Rakaman ini: $_recordedSeconds saat.' : ''}',
            ),
            style:
                context.tt.labelSmall?.copyWith(color: p.inkMuted, height: 1.5),
          ),
        ],
      ] else ...<Widget>[
        FeedbackCard(
          correct: true,
          title: _stageUi(
            context,
            '语音打卡完成！+$_stars 星',
            'Voice challenge complete! +$_stars stars',
            'Cabaran bertutur selesai! +$_stars bintang',
          ),
          message: _stageUi(
            context,
            '${_score?.isScored == true ? '本次本机参考分 ${_score!.overall}/100（仅供练习）。' : ''}回到本关可以再练一次；如果选了「还不太熟」，这句已进入错题回炉，明天再见。',
            '${_score?.isScored == true ? 'On-device reference this time: ${_score!.overall}/100 (practice only). ' : ''}You can practise again from this stage; if you chose "Still unsure", this line has been added to your review queue for tomorrow.',
            '${_score?.isScored == true ? 'Rujukan peranti kali ini: ${_score!.overall}/100 (latihan sahaja). ' : ''}Anda boleh berlatih semula dari peringkat ini; jika memilih "Masih belum lancar", ayat ini masuk senarai ulang kaji esok.',
          ),
          explanation: journeySpeakingTip(stage, task, context.language),
        ),
      ],
    ];
  }
}

class _ChatLine {
  const _ChatLine({required this.text, required this.guest});
  final String text;
  final bool guest;
}

class _StageIntro extends StatelessWidget {
  const _StageIntro(
      {required this.node,
      required this.stage,
      required this.accent,
      required this.stars,
      required this.wrongAttempts});
  final JourneyNode node;
  final JourneyStage stage;
  final Color accent;
  final int stars;
  final int wrongAttempts;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        AcademyIconBadge(
            icon: stageKindIcon(stage.kind), color: accent, size: 44),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                  '${journeyNodeTitle(node, context.language)} · '
                  '${journeyStageKindLabel(stage.kind, context.language)}',
                  style: context.tt.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4)),
              const SizedBox(height: 2),
              Text(journeyStageTitle(stage, context.language),
                  style: context.tt.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        StarRow(stars: stars, size: 17),
      ],
    );
  }
}

class _DoneBar extends StatelessWidget {
  const _DoneBar(
      {required this.stars, required this.onDone, required this.onRetry});
  final int stars;
  final VoidCallback onDone;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        border: Border(top: BorderSide(color: p.lineSoft)),
        boxShadow: AppShadow.of(context, level: 2),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpace.page, AppSpace.md, AppSpace.page, AppSpace.md),
          child: Row(
            children: <Widget>[
              StarRow(stars: stars, size: 20),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  _stageUi(
                    context,
                    stars == 3
                        ? '满星通过！'
                        : (stars == 2 ? '通过！再练一次可冲三星' : '完成就是进步，回炉后再来冲星'),
                    stars == 3
                        ? 'Full marks!'
                        : (stars == 2
                            ? 'Passed! Try again for three stars'
                            : 'Progress counts—review and try for more stars'),
                    stars == 3
                        ? 'Markah penuh!'
                        : (stars == 2
                            ? 'Lulus! Cuba lagi untuk tiga bintang'
                            : 'Kemajuan tetap bermakna—ulang kaji dan cuba lagi'),
                  ),
                  style: context.tt.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton(
                onPressed: onRetry,
                child: Text(_stageUi(context, '再练', 'Retry', 'Ulang')),
              ),
              const SizedBox(width: AppSpace.xs),
              AppButton(
                key: const ValueKey<String>('stage.done'),
                label: _stageUi(context, '完成', 'Done', 'Selesai'),
                size: AppButtonSize.sm,
                onPressed: onDone,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListenButton extends StatelessWidget {
  const _ListenButton({
    required this.text,
    required this.label,
    this.compact = false,
    this.mediaId,
  });
  final String text;
  final String label;
  final bool compact;
  final String? mediaId;

  Future<void> _start(BuildContext context) async {
    if (text.isEmpty) {
      return;
    }
    final SpeechPlayer speech = context.speech;
    final String? asset = mediaId == null
        ? null
        : ContentScope.maybeOf(context)?.bundle.media.audioFor(mediaId!);
    final double rate = context.settings.speechRate;
    try {
      if (asset != null && await speech.playAsset(asset)) {
        return;
      }
      await speech.speak(text, rate: rate);
    } on Object {
      // 设备不支持朗读时仍可看文字提示继续练习。
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SpeechPlaybackToggle(
      player: context.speech,
      onStart: () => _start(context),
      builder: (
        BuildContext context,
        SpeechPlaybackVisual visual,
        VoidCallback toggle,
      ) {
        return SizedBox(
          width: compact ? 132 : 172,
          child: FilledButton.icon(
            key: const ValueKey<String>('stage.listen'),
            onPressed: toggle,
            style: FilledButton.styleFrom(
              backgroundColor: p.primary,
              foregroundColor: p.onPrimary,
              padding: EdgeInsets.symmetric(
                  horizontal: compact ? 12 : 18, vertical: compact ? 8 : 12),
            ),
            icon: SpeechPlaybackStateIcon(
              visual: visual,
              size: 18,
              color: p.onPrimary,
            ),
            label: Text(
              speechPlaybackLabel(
                context,
                visual,
                idleLabel: label,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GuestBubble extends StatelessWidget {
  const _GuestBubble(
      {required this.text,
      required this.accent,
      required this.guestName,
      this.compact = false});
  final String text;
  final Color accent;
  final String guestName;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: EdgeInsets.only(bottom: compact ? 0 : AppSpace.md),
        padding: EdgeInsets.all(compact ? AppSpace.sm : AppSpace.md),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(AppRadius.md),
            bottomLeft: Radius.circular(AppRadius.md),
            bottomRight: Radius.circular(AppRadius.md),
          ),
          border: Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (!compact)
              Text(guestName,
                  style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted, fontWeight: FontWeight.w600)),
            if (!compact) const SizedBox(height: 3),
            Text(text,
                style: context.tt.bodyMedium?.copyWith(
                    height: 1.6,
                    fontWeight: compact ? FontWeight.w400 : FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _LearnerBubble extends StatelessWidget {
  const _LearnerBubble(
      {required this.text, required this.accent, this.compact = false});
  final String text;
  final Color accent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: EdgeInsets.only(bottom: compact ? 0 : AppSpace.sm),
        padding: EdgeInsets.all(compact ? AppSpace.sm : AppSpace.md),
        decoration: BoxDecoration(
          color:
              compact ? p.primarySoft : fade(p.primary, p.isDark ? 0.24 : 0.12),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AppRadius.md),
            topRight: Radius.circular(4),
            bottomLeft: Radius.circular(AppRadius.md),
            bottomRight: Radius.circular(AppRadius.md),
          ),
        ),
        child: Text(text,
            style: context.tt.bodyMedium?.copyWith(height: 1.6, color: p.ink)),
      ),
    );
  }
}

class _MatchTile extends StatelessWidget {
  const _MatchTile({
    super.key,
    required this.text,
    required this.selected,
    required this.matched,
    required this.onTap,
    required this.accent,
    this.sub,
  });

  final String text;
  final String? sub;
  final bool selected;
  final bool matched;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    Color bg = p.surface;
    Color border = p.line;
    if (selected) {
      bg = p.primarySoft;
      border = p.primary;
    } else if (matched) {
      bg = fade(p.success, p.isDark ? 0.18 : 0.10);
      border = fade(p.success, 0.6);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: AppHoverScale(
        enabled: !matched,
        hoverScale: 1.012,
        pressedScale: 0.992,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            onTap: matched ? null : onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            focusColor: Colors.transparent,
            hoverColor: fade(p.primary, 0.045),
            splashColor: fade(p.primary, 0.08),
            highlightColor: fade(p.primary, 0.05),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md, vertical: AppSpace.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: border, width: AppStroke.thick),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          text,
                          style: context.tt.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                            color: matched ? p.inkSecondary : p.ink,
                          ),
                        ),
                      ),
                      if (matched)
                        Icon(Icons.check_circle_rounded,
                            size: 18, color: p.success),
                    ],
                  ),
                  if (sub != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(sub!,
                        style: context.tt.labelSmall
                            ?.copyWith(color: p.inkMuted, height: 1.4)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VocabSummary extends StatelessWidget {
  const _VocabSummary({required this.pairs});
  final List<VocabPair> pairs;

  @override
  Widget build(BuildContext context) {
    return AcademyPanel(
      tone: AppCardTone.muted,
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
              _stageUi(
                context,
                '这四个词收进你的工具箱',
                'Four words for your toolkit',
                'Empat perkataan untuk kotak alat anda',
              ),
              style: context.tt.labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpace.sm),
          for (final VocabPair pair in pairs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text('${pair.zh}（${pair.pinyin}）＝ ${pair.en}',
                  style: context.tt.bodySmall?.copyWith(height: 1.6)),
            ),
        ],
      ),
    );
  }
}
