import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/answer_shuffle.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/strings.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_tag.dart';
import 'academy_catalog.dart';
import 'academy_controller.dart';
import 'academy_l10n.dart';
import 'academy_models.dart';
import 'academy_review.dart';
import 'academy_widgets.dart';
import '../assistant/ayou_assistant_scope.dart';
import 'roleplay_catalog.dart';

/// 「游客来了」情景角色扮演舱：剧本列表 + 筛选。
class RolePlayPage extends StatefulWidget {
  const RolePlayPage({super.key});

  @override
  State<RolePlayPage> createState() => _RolePlayPageState();
}

class _RolePlayPageState extends State<RolePlayPage> {
  String? _type;
  String? _incident;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AcademyController c = context.academy;
    final List<RolePlayMission> missions =
        kRolePlayMissions.where((RolePlayMission m) {
      return (_type == null || m.touristType == _type) &&
          (_incident == null || m.incident == _incident);
    }).toList(growable: false);
    final List<String> incidentsPresent = kRolePlayMissions
        .map((RolePlayMission m) => m.incident)
        .toSet()
        .toList();
    final AppLanguage language = context.language;
    return AcademyPageScaffold(
      title: academyText(context, '游客来了',
          en: 'Visitors are here', ms: 'Tetamu tiba'),
      eyebrow: academyText(context, '情景角色扮演舱',
          en: 'Role-play cabin', ms: 'Kabin main peranan'),
      subtitle: academyText(context, '阿游扮演游客，你来接住现场',
          en: 'Ayou plays the visitor; you handle the moment',
          ms: 'Ayou berperanan sebagai tetamu; anda uruskan situasi'),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[fade(p.clay, p.isDark ? 0.32 : 0.2), p.surface],
            ),
            border: Border.all(color: fade(p.clay, 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AcademyIconBadge(
                      icon: Icons.theater_comedy_rounded,
                      color: p.clay,
                      size: 48),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Text(
                        academyText(
                          context,
                          '不同的游客，不同的突发，同一套服务底线',
                          en: 'Different visitors, different surprises, one service standard',
                          ms: 'Pelawat berbeza, kejutan berbeza, satu piawaian perkhidmatan',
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
                  '每张卡三轮对话：阿游会扮演对应类型的游客抛出状况，你从三个回应中选出最合适的一句，立刻看到信息、语法、礼貌、连贯与跨文化五个维度的反馈。通关后生成一张可以直接复制使用的话术卡。',
                  en: 'Each card runs three rounds: Ayou plays that type of visitor and raises a situation. Choose the most fitting reply from three options and get immediate feedback across information, grammar, politeness, coherence and cross-cultural awareness. Clear the card to generate a ready-to-copy phrase card.',
                  ms: 'Setiap kad mempunyai tiga pusingan: Ayou memainkan jenis pelawat itu dan mengemukakan situasi. Pilih jawapan paling sesuai daripada tiga pilihan dan terus dapatkan maklum balas tentang maklumat, tatabahasa, kesopanan, koheren dan kesedaran rentas budaya. Selesaikan kad untuk menjana kad frasa sedia disalin.',
                ),
                style: context.tt.bodyMedium
                    ?.copyWith(height: 1.7, color: p.inkSecondary),
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                academyText(
                  context,
                  '已通关 ${c.rolePlayClearedCount}/${kRolePlayMissions.length} · 发音与语调请到各关「语音挑战」单独练。',
                  en: 'Cleared ${c.rolePlayClearedCount}/${kRolePlayMissions.length} · For pronunciation and intonation, practise the Voice challenge in each stop.',
                  ms: 'Selesai ${c.rolePlayClearedCount}/${kRolePlayMissions.length} · Untuk sebutan dan intonasi, berlatih Cabaran bertutur di setiap perhentian.',
                ),
                style: context.tt.labelSmall
                    ?.copyWith(color: p.inkMuted, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Text(
            academyText(context, '游客类型',
                en: 'Visitor type', ms: 'Jenis pelawat'),
            style: context.tt.labelMedium
                ?.copyWith(fontWeight: FontWeight.w700, color: p.inkSecondary)),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final String type in kTouristTypes)
              ChoiceChip(
                label: Text(rolePlayTouristTypeLabel(type, language)),
                selected: _type == type,
                onSelected: (_) =>
                    setState(() => _type = _type == type ? null : type),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Text(
            academyText(context, '突发任务', en: 'Incident', ms: 'Situasi kejutan'),
            style: context.tt.labelMedium
                ?.copyWith(fontWeight: FontWeight.w700, color: p.inkSecondary)),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final String inc in incidentsPresent)
              ChoiceChip(
                label: Text(rolePlayIncidentLabel(inc, language)),
                selected: _incident == inc,
                onSelected: (_) =>
                    setState(() => _incident = _incident == inc ? null : inc),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.lg),
        if (missions.isEmpty)
          InfoNote(
            text: academyText(
              context,
              '这个组合暂时没有剧本。换一个游客类型或突发任务试试；每一张卡都写明了它覆盖的类型与状况。',
              en: 'No script matches this combination yet. Try another visitor type or incident; each card lists the type and situation it covers.',
              ms: 'Tiada skrip sepadan untuk gabungan ini. Cuba jenis pelawat atau situasi lain; setiap kad menyenaraikan jenis dan keadaan yang diliputi.',
            ),
          )
        else
          for (final RolePlayMission m in missions)
            _MissionCard(mission: m, best: c.rolePlayBest(m.id)),
      ],
    );
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({required this.mission, required this.best});
  final RolePlayMission mission;
  final int best;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool cleared = best > 0;
    final AppLanguage language = context.language;
    final String guest = rolePlayGuestName(mission, language);
    return AcademyPanel(
      keyValue: 'roleplay.mission.${mission.id}',
      margin: const EdgeInsets.only(bottom: AppSpace.md),
      tone: cleared ? AppCardTone.primary : AppCardTone.surface,
      onTap: () => Routes.openRolePlayMission(context, mission),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            children: <Widget>[
              AcademyTag(rolePlaySceneLabel(mission.scene, language),
                  tone: AppTagTone.primary),
              AcademyTag(
                  rolePlayTouristTypeLabel(mission.touristType, language),
                  tone: AppTagTone.sand),
              AcademyTag(rolePlayIncidentLabel(mission.incident, language),
                  tone: AppTagTone.clay),
              if (cleared)
                AcademyTag(
                    academyText(context, '已通关', en: 'Cleared', ms: 'Selesai'),
                    tone: AppTagTone.success,
                    icon: Icons.verified_rounded),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(rolePlayMissionTitle(mission, language),
                    style: context.tt.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              if (cleared)
                Text(
                    academyText(context, '最佳 $best/${mission.maxScore}',
                        en: 'Best $best/${mission.maxScore}',
                        ms: 'Terbaik $best/${mission.maxScore}'),
                    style: context.tt.labelMedium?.copyWith(
                        color: p.primary, fontWeight: FontWeight.w700))
              else
                Icon(Icons.arrow_forward_rounded, size: 19, color: p.inkMuted),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(rolePlayMissionSummary(mission, language),
              style: context.tt.bodySmall
                  ?.copyWith(color: p.inkSecondary, height: 1.6)),
          const SizedBox(height: AppSpace.sm),
          Text(
              academyText(
                context,
                '${mission.rounds.length} 轮回应 · 游客：$guest',
                en: '${mission.rounds.length} reply rounds · Visitor: $guest',
                ms: '${mission.rounds.length} pusingan jawapan · Tetamu: $guest',
              ),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted)),
        ],
      ),
    );
  }
}

/// 单个情景角色扮演剧本。
class RolePlayMissionPage extends StatefulWidget {
  const RolePlayMissionPage({super.key, required this.mission});
  final RolePlayMission mission;

  @override
  State<RolePlayMissionPage> createState() => _RolePlayMissionPageState();
}

class _RolePlayMissionPageState extends State<RolePlayMissionPage> {
  int _round = 0;
  bool _answered = false;
  bool _finished = false;
  final Map<RolePlayDimension, int> _totals = <RolePlayDimension, int>{
    for (final RolePlayDimension d in RolePlayDimension.values) d: 0,
  };
  final List<_RpBubble> _bubbles = <_RpBubble>[];
  final Set<String> _recorded = <String>{};
  int _lastReplyScore = 0;
  String _lastFeedback = '';
  int _bestScore = 0;
  List<List<int>> _replyOrders = const <List<int>>[];
  bool _answersPrepared = false;

  RolePlayMission get mission => widget.mission;
  int get _total => _totals.values.fold<int>(0, (int a, int b) => a + b);
  int get _maxScore => mission.maxScore;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_answersPrepared) return;
    _answersPrepared = true;
    _shuffleReplies();
    _reportContext();
  }

  void _reportContext() {
    final RolePlayRound round = mission.rounds[_round];
    RolePlayReply? best;
    for (final RolePlayReply reply in round.replies) {
      if (best == null || reply.total > best.total) {
        best = reply;
      }
    }
    final String tip = best != null && best.feedback.trim().isNotEmpty
        ? best.feedback.trim()
        : round.guest;
    AyouAssistantScope.read(context)?.reportQuestionContext(
      pageId: 'roleplay:${mission.id}:round$_round',
      hint: L10nText(zh: tip, en: tip, ms: tip),
      question: round.guest,
    );
  }

  void _shuffleReplies() {
    final AnswerShuffler shuffler = context.answerShuffler;
    _replyOrders = <List<int>>[
      for (final RolePlayRound round in mission.rounds)
        shuffler.permutation(round.replies.length),
    ];
  }

  void _choose(int index) {
    if (_answered || _finished) return;
    final RolePlayRound round = mission.rounds[_round];
    final RolePlayReply reply = round.replies[index];
    final int bestTotal = round.replies
        .map((RolePlayReply r) => r.total)
        .reduce((int a, int b) => a > b ? a : b);
    reply.scores.forEach((RolePlayDimension d, int v) {
      _totals[d] = (_totals[d] ?? 0) + v;
    });
    if (reply.total < bestTotal) {
      final String key = '${mission.id}:$_round';
      if (_recorded.add(key)) {
        context.academy.recordMistake(seedFromRolePlay(
            mission: mission, roundIndex: _round, now: context.academy.now));
      }
    }
    setState(() {
      _answered = true;
      _lastReplyScore = reply.total;
      _lastFeedback = reply.feedback;
      _bubbles
        ..add(_RpBubble(text: round.guest, guest: true))
        ..add(_RpBubble(text: reply.text, guest: false));
    });
    AyouAssistantScope.read(context)?.reportAnswer(
      correct: reply.total >= bestTotal,
      hint: reply.feedback.trim().isNotEmpty ? reply.feedback.trim() : null,
    );
  }

  void _next() {
    if (!_answered) return;
    if (_round >= mission.rounds.length - 1) {
      _bestScore = context.academy.recordRolePlay(mission.id, _total);
      setState(() {
        _finished = true;
        _bestScore = _bestScore < _total ? _total : _bestScore;
      });
      return;
    }
    setState(() {
      _round += 1;
      _answered = false;
      _lastFeedback = '';
      _lastReplyScore = 0;
    });
    _reportContext();
  }

  int _starsFor(int total, int max) {
    final double ratio = max == 0 ? 0 : total / max;
    if (ratio >= 0.85) return 3;
    if (ratio >= 0.65) return 2;
    return 1;
  }

  void _restart() {
    setState(() {
      _shuffleReplies();
      _round = 0;
      _answered = false;
      _finished = false;
      _bubbles.clear();
      _recorded.clear();
      _lastReplyScore = 0;
      _lastFeedback = '';
      for (final RolePlayDimension d in RolePlayDimension.values) {
        _totals[d] = 0;
      }
    });
    _reportContext();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final RolePlayRound round = mission.rounds[_round];
    final AppLanguage language = context.language;
    final String title = rolePlayMissionTitle(mission, language);
    final String scene = rolePlaySceneLabel(mission.scene, language);
    final String touristType =
        rolePlayTouristTypeLabel(mission.touristType, language);
    final String incident = rolePlayIncidentLabel(mission.incident, language);
    final String guest = rolePlayGuestName(mission, language);
    return AcademyPageScaffold(
      title: title,
      eyebrow: academyText(context, '游客来了 · $scene',
          en: 'Visitors are here · $scene', ms: 'Tetamu tiba · $scene'),
      subtitle: '$touristType · $incident',
      children: <Widget>[
        if (!_finished) ...<Widget>[
          AcademyPanel(
            tone: AppCardTone.muted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.xs,
                  children: <Widget>[
                    AcademyTag(touristType, tone: AppTagTone.sand),
                    AcademyTag(incident, tone: AppTagTone.clay),
                    AcademyTag(
                        academyText(
                          context,
                          '第 ${_round + 1}/${mission.rounds.length} 轮',
                          en: 'Round ${_round + 1}/${mission.rounds.length}',
                          ms: 'Pusingan ${_round + 1}/${mission.rounds.length}',
                        ),
                        tone: AppTagTone.primary),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Text(rolePlayMissionSummary(mission, language),
                    style: context.tt.bodySmall
                        ?.copyWith(height: 1.65, color: p.inkSecondary)),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Text(
              academyText(context, '现场回放',
                  en: 'Scene replay', ms: 'Main semula situasi'),
              style: context.tt.labelMedium
                  ?.copyWith(color: p.inkMuted, fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpace.sm),
          for (final _RpBubble b in _bubbles)
            _Bubble(bubble: b, guestName: guest),
          _Bubble(
              bubble: _RpBubble(text: round.guest, guest: true),
              guestName: guest),
          const SizedBox(height: AppSpace.md),
          if (!_answered) ...<Widget>[
            Text(
                academyText(
                  context,
                  '你来回应 $guest：',
                  en: 'Your reply to $guest:',
                  ms: 'Jawapan anda kepada $guest:',
                ),
                style: context.tt.labelMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpace.sm),
            for (final int originalIndex in _replyOrders[_round])
              academyOption(
                key: ValueKey<String>('roleplay.reply.$_round.$originalIndex'),
                label: round.replies[originalIndex].text,
                look: OptionLook.idle,
                onTap: () => _choose(originalIndex),
              ),
          ] else ...<Widget>[
            FeedbackCard(
              correct: _lastReplyScore >= 8,
              title: academyText(
                context,
                '本轮反馈 · $_lastReplyScore/10',
                en: 'Round feedback · $_lastReplyScore/10',
                ms: 'Maklum balas pusingan · $_lastReplyScore/10',
              ),
              message: _lastFeedback,
            ),
            const SizedBox(height: AppSpace.lg),
            AppButton(
              key: const ValueKey<String>('roleplay.next'),
              label: _round >= mission.rounds.length - 1
                  ? academyText(
                      context,
                      '完成剧本 · 生成话术卡',
                      en: 'Finish script · Get phrase card',
                      ms: 'Tamat skrip · Dapatkan kad frasa',
                    )
                  : academyText(
                      context,
                      '继续 · 下一轮',
                      en: 'Continue · Next round',
                      ms: 'Teruskan · Pusingan seterusnya',
                    ),
              expand: true,
              icon: Icons.arrow_forward_rounded,
              onPressed: _next,
            ),
          ],
        ] else ...<Widget>[
          _RolePlayResult(
            mission: mission,
            totals: _totals,
            total: _total,
            maxScore: _maxScore,
            best: _bestScore,
            stars: _starsFor(_total, _maxScore),
            onRestart: _restart,
          ),
        ],
      ],
    );
  }
}

class _RpBubble {
  const _RpBubble({required this.text, required this.guest});
  final String text;
  final bool guest;
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.bubble, required this.guestName});
  final _RpBubble bubble;
  final String guestName;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool guest = bubble.guest;
    return Align(
      alignment: guest ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 580),
        margin: const EdgeInsets.only(bottom: AppSpace.sm),
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: guest ? p.surface : fade(p.primary, p.isDark ? 0.24 : 0.12),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: guest ? Border.all(color: p.line) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
                guest
                    ? guestName
                    : academyText(context, '我', en: 'Me', ms: 'Saya'),
                style: context.tt.labelSmall
                    ?.copyWith(color: p.inkMuted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Text(bubble.text,
                style: context.tt.bodyMedium?.copyWith(height: 1.6)),
          ],
        ),
      ),
    );
  }
}

class _RolePlayResult extends StatelessWidget {
  const _RolePlayResult({
    required this.mission,
    required this.totals,
    required this.total,
    required this.maxScore,
    required this.best,
    required this.stars,
    required this.onRestart,
  });

  final RolePlayMission mission;
  final Map<RolePlayDimension, int> totals;
  final int total;
  final int maxScore;
  final int best;
  final int stars;
  final VoidCallback onRestart;

  Future<void> _copyCard(BuildContext context) async {
    final AppLanguage language = context.language;
    final String title = rolePlayMissionTitle(mission, language);
    final String scene = rolePlaySceneLabel(mission.scene, language);
    final String touristType =
        rolePlayTouristTypeLabel(mission.touristType, language);
    final String incident = rolePlayIncidentLabel(mission.incident, language);
    final String header = academyText(
      context,
      '【旅语 · 游客来了话术卡】',
      en: '[Luyu · Visitors are here phrase card]',
      ms: '[Luyu · Kad frasa Tetamu tiba]',
    );
    final String text =
        '$header\n$title ($scene · $touristType · $incident)\n${mission.phraseCard.map((String s) => '· $s').join('\n')}';
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          academyText(
            context,
            '话术卡已复制，可以发给同事或存进备忘录。',
            en: 'Phrase card copied — send it to a colleague or save it in your notes.',
            ms: 'Kad frasa disalin — hantar kepada rakan sekerja atau simpan dalam nota.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final RolePlayMission? next = rolePlayById(mission.nextMissionId);
    final JourneyNode? node = mission.recommendedNodeId.isEmpty
        ? null
        : nodeById(mission.recommendedNodeId);
    final AppLanguage language = context.language;
    final String title = rolePlayMissionTitle(mission, language);
    final String scene = rolePlaySceneLabel(mission.scene, language);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          key: const ValueKey<String>('roleplay.result'),
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[fade(p.clay, p.isDark ? 0.32 : 0.2), p.surface],
            ),
            border: Border.all(color: fade(p.clay, 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.emoji_events_rounded, size: 28, color: p.clay),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                      child: Text(
                          academyText(
                            context,
                            '本轮现场处理完成',
                            en: 'Scene handled',
                            ms: 'Situasi diuruskan',
                          ),
                          style: context.tt.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700))),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              Wrap(
                spacing: AppSpace.lg,
                runSpacing: AppSpace.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text('$total',
                          style: context.tt.displaySmall?.copyWith(
                              fontWeight: FontWeight.w800, color: p.clay)),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5, left: 4),
                        child: Text(
                            academyText(
                              context,
                              '/ $maxScore 分',
                              en: '/ $maxScore pts',
                              ms: '/ $maxScore markah',
                            ),
                            style: context.tt.bodySmall
                                ?.copyWith(color: p.inkSecondary)),
                      ),
                    ],
                  ),
                  StarRow(stars: stars, size: 22),
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                  academyText(
                    context,
                    '历史最佳 $best 分',
                    en: 'Personal best: $best',
                    ms: 'Terbaik peribadi: $best',
                  ),
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted)),
              const SizedBox(height: AppSpace.lg),
              for (final RolePlayDimension d
                  in RolePlayDimension.values) ...<Widget>[
                _DimensionBar(
                    label: rolePlayDimensionLabel(d, language),
                    value: totals[d] ?? 0,
                    max: mission.rounds.length * 2),
                const SizedBox(height: AppSpace.sm),
              ],
              const SizedBox(height: AppSpace.xs),
              Text(
                  academyText(
                    context,
                    '发音与语调：请在「语音挑战」中结合录音回放单独练习。本剧本的得分来自五维现场回应。',
                    en: 'Pronunciation and intonation: practise separately with playback in Voice challenge. This script’s score comes from the five response dimensions.',
                    ms: 'Sebutan dan intonasi: berlatih secara berasingan dengan main semula dalam Cabaran bertutur. Skor skrip ini datang daripada lima dimensi jawapan.',
                  ),
                  style: context.tt.labelSmall
                      ?.copyWith(color: p.inkMuted, height: 1.55)),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        Row(
          children: <Widget>[
            Icon(Icons.style_rounded, size: 20, color: p.primary),
            const SizedBox(width: AppSpace.sm),
            Text(
                academyText(context, '可复制话术卡',
                    en: 'Copyable phrase card', ms: 'Kad frasa boleh disalin'),
                style: context.tt.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        AcademyPanel(
          tone: AppCardTone.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('$title · $scene',
                  style: context.tt.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700, color: p.primary)),
              const SizedBox(height: AppSpace.sm),
              for (final String line in mission.phraseCard)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                          padding: const EdgeInsets.only(top: 7),
                          child: Icon(Icons.circle, size: 5, color: p.primary)),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                          child: Text(line,
                              style: context.tt.bodyMedium
                                  ?.copyWith(height: 1.65))),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpace.md),
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: <Widget>[
                  AppButton(
                    key: const ValueKey<String>('roleplay.copy'),
                    label: academyText(context, '复制话术卡',
                        en: 'Copy phrase card', ms: 'Salin kad frasa'),
                    size: AppButtonSize.sm,
                    icon: Icons.copy_rounded,
                    onPressed: () => _copyCard(context),
                  ),
                  AppButton(
                    label: academyText(context, '再演一次',
                        en: 'Play again', ms: 'Main semula'),
                    size: AppButtonSize.sm,
                    variant: AppButtonVariant.outline,
                    icon: Icons.replay_rounded,
                    onPressed: onRestart,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        if (node != null) ...<Widget>[
          AcademyPanel(
            keyValue: 'roleplay.recommendedNode',
            onTap: () => Routes.openJourneyNode(context, node),
            child: Row(
              children: <Widget>[
                AcademyIconBadge(
                    icon: journeyIcon(node.iconKey),
                    color: academyAccent(p, node.accentIndex),
                    size: 42),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                          academyText(
                            context,
                            '下一关推荐 · 回到相关关卡',
                            en: 'Next stop · Revisit the related challenge',
                            ms: 'Perhentian seterusnya · Ulang cabaran berkaitan',
                          ),
                          style: context.tt.labelSmall
                              ?.copyWith(color: p.inkMuted)),
                      const SizedBox(height: 2),
                      Text(
                          '${journeyNodeTitle(node, language)} · ${node.place}',
                          style: context.tt.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.inkMuted),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.md),
        ],
        if (next != null)
          AcademyPanel(
            keyValue: 'roleplay.nextMission',
            onTap: () => Routes.openRolePlayMission(context, next),
            child: Row(
              children: <Widget>[
                Icon(Icons.theater_comedy_rounded, size: 22, color: p.clay),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                          academyText(
                            context,
                            '下一关推荐 · 另一个现场',
                            en: 'Next stop · Another scene',
                            ms: 'Perhentian seterusnya · Situasi lain',
                          ),
                          style: context.tt.labelSmall
                              ?.copyWith(color: p.inkMuted)),
                      const SizedBox(height: 2),
                      Text(
                          '${rolePlayMissionTitle(next, language)} · '
                          '${rolePlaySceneLabel(next.scene, language)} '
                          '(${rolePlayIncidentLabel(next.incident, language)})',
                          style: context.tt.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.inkMuted),
              ],
            ),
          ),
      ],
    );
  }
}

class _DimensionBar extends StatelessWidget {
  const _DimensionBar(
      {required this.label, required this.value, required this.max});
  final String label;
  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double ratio = max == 0 ? 0 : value / max;
    return Row(
      children: <Widget>[
        SizedBox(
            width: 118,
            child: Text(label,
                style: context.tt.labelSmall
                    ?.copyWith(fontWeight: FontWeight.w600))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: fade(p.ink, 0.08),
              color: ratio >= 0.75
                  ? p.success
                  : (ratio >= 0.5 ? p.warning : p.danger),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        SizedBox(
            width: 42,
            child: Text('$value/$max',
                textAlign: TextAlign.right,
                style: context.tt.labelSmall?.copyWith(color: p.inkSecondary))),
      ],
    );
  }
}
