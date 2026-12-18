import 'academy_catalog.dart';
import 'academy_models.dart';
import 'roleplay_catalog.dart';

/// 错题种子工厂：把各模块的错误现场转成之后可以离线重练的题型。
/// 间隔排期由 [AcademyController.recordMistake] 负责（首次 1 天后）。
ReviewItem seedFromListening({
  required JourneyNode node,
  required JourneyStage stage,
  required DateTime now,
}) {
  final String spoken = stage.ttsText ?? '';
  final int correct = stage.options.indexWhere((StageOption o) => o.correct);
  return ReviewItem(
    id: '${stage.id}:listening',
    category: node.id == 'job.emergency' ? ReviewCategory.emergency : ReviewCategory.vocabulary,
    format: ReviewFormat.listeningMeaning,
    prompt: '听发音，选出这句话在现场的意思。',
    answer: spoken,
    options: stage.options.map((StageOption o) => o.text).toList(growable: false),
    correctIndex: correct < 0 ? 0 : correct,
    explanation: stage.explanation.isNotEmpty
        ? stage.explanation
        : (correct >= 0 ? stage.options[correct].feedback : ''),
    dueAt: now,
    createdAt: now,
    sourceNodeId: node.id,
  );
}

ReviewItem seedFromVocab({
  required JourneyNode node,
  required JourneyStage stage,
  required int pairIndex,
  required DateTime now,
}) {
  final VocabPair pair = stage.pairs[pairIndex];
  return ReviewItem(
    id: '${stage.id}:vocab:${pair.zh}',
    category: ReviewCategory.vocabulary,
    format: ReviewFormat.listeningMeaning,
    prompt: '听发音，选出这个词的意思。',
    answer: pair.zh,
    pinyin: pair.pinyin,
    options: stage.pairs
        .map((VocabPair p) => '${p.en} / ${p.ms}')
        .toList(growable: false),
    correctIndex: stage.pairs.indexOf(pair),
    explanation: '${pair.zh}（${pair.pinyin}）＝ ${pair.en} / ${pair.ms}',
    dueAt: now,
    createdAt: now,
    sourceNodeId: node.id,
  );
}

ReviewItem seedFromSentence({
  required JourneyNode node,
  required JourneyStage stage,
  required DateTime now,
}) {
  return ReviewItem(
    id: '${stage.id}:sentence',
    category: ReviewCategory.sentence,
    format: ReviewFormat.sentenceOrder,
    prompt: '把词块拼回刚才没拼对的句子。',
    answer: stage.answer,
    pinyin: stage.answerPinyin,
    chunks: stage.chunks,
    options: const <String>[],
    correctIndex: 0,
    explanation: stage.explanation,
    dueAt: now,
    createdAt: now,
    sourceNodeId: node.id,
  );
}

ReviewItem seedFromDialogue({
  required JourneyNode node,
  required JourneyStage stage,
  required int beatIndex,
  required DateTime now,
}) {
  final DialogueBeat beat = stage.beats[beatIndex];
  final int correct = beat.replies.indexWhere((StageOption o) => o.correct);
  final String kind = node.id == 'job.emergency'
      ? '紧急求助'
      : (node.id == 'job.complaint' ? '投诉处理' : '现场沟通');
  return ReviewItem(
    id: '${stage.id}:beat:$beatIndex',
    category: node.id == 'job.emergency'
        ? ReviewCategory.emergency
        : (node.id == 'job.complaint' ? ReviewCategory.culture : ReviewCategory.sentence),
    format: ReviewFormat.scenarioChoice,
    prompt: '【$kind】客人说：「${beat.guest}」怎样回应更合适？',
    options: beat.replies.map((StageOption o) => o.text).toList(growable: false),
    correctIndex: correct < 0 ? 0 : correct,
    explanation: correct >= 0 ? beat.replies[correct].feedback : stage.explanation,
    dueAt: now,
    createdAt: now,
    sourceNodeId: node.id,
  );
}

ReviewItem seedFromSpeaking({
  required JourneyNode node,
  required JourneyStage stage,
  required DateTime now,
}) {
  final SpeakingTask task = stage.speaking!;
  final List<String> distractors = <String>[];
  for (final JourneyNode n in kJourneyNodes) {
    if (n.id == node.id) {
      continue;
    }
    for (final JourneyStage s in n.stages) {
      final SpeakingTask? other = s.speaking;
      if (other != null && other.targetZh != task.targetZh) {
        distractors.add(other.targetZh);
      }
    }
  }
  distractors.sort();
  final List<String> options = <String>[task.targetZh];
  for (final String d in distractors) {
    if (options.length >= 3) {
      break;
    }
    if (!options.contains(d)) {
      options.add(d);
    }
  }
  final int insertAt = options.length > 1 ? options.length - 1 : 0;
  final String swap = options[0];
  options[0] = options[insertAt];
  options[insertAt] = swap;
  return ReviewItem(
    id: '${stage.id}:pronunciation',
    category: ReviewCategory.pronunciation,
    format: ReviewFormat.listeningMeaning,
    prompt: '听示范，选出刚才语音挑战要说的那句话。',
    answer: task.targetZh,
    pinyin: task.pinyin,
    options: options,
    correctIndex: options.indexOf(task.targetZh),
    explanation: '${task.tip}\n目标句：${task.targetZh}',
    dueAt: now,
    createdAt: now,
    sourceNodeId: node.id,
  );
}

ReviewItem seedFromCulture({
  required CultureCase c,
  required DateTime now,
}) {
  final int correct = c.options.indexWhere((StageOption o) => o.correct);
  return ReviewItem(
    id: 'culture:${c.id}',
    category: ReviewCategory.culture,
    format: ReviewFormat.scenarioChoice,
    prompt: '【${c.category}】${c.title}\n${c.scenario}',
    options: c.options.map((StageOption o) => o.text).toList(growable: false),
    correctIndex: correct < 0 ? 0 : correct,
    explanation: '${c.explanation}\n记住：${c.takeaway}',
    dueAt: now,
    createdAt: now,
  );
}

ReviewItem seedFromRolePlay({
  required RolePlayMission mission,
  required int roundIndex,
  required DateTime now,
}) {
  final RolePlayRound round = mission.rounds[roundIndex];
  int correct = 0;
  for (int i = 1; i < round.replies.length; i++) {
    if (round.replies[i].total > round.replies[correct].total) {
      correct = i;
    }
  }
  final bool urgent = mission.incident == '行李丢失' ||
      mission.incident == '游客迷路' ||
      mission.incident == '游客投诉' ||
      mission.incident == '天气变化';
  return ReviewItem(
    id: 'roleplay:${mission.id}:$roundIndex',
    category: urgent ? ReviewCategory.emergency : ReviewCategory.culture,
    format: ReviewFormat.scenarioChoice,
    prompt: '【${mission.scene} · ${mission.incident}】${mission.guestName}说：「${round.guest}」',
    options: round.replies.map((RolePlayReply r) => r.text).toList(growable: false),
    correctIndex: correct,
    explanation: round.replies[correct].feedback,
    dueAt: now,
    createdAt: now,
  );
}

ReviewItem? reviewSeedForCulture(CultureCase c, DateTime now) =>
    seedFromCulture(c: c, now: now);

RolePlayMission? missionForReview(String missionId) => rolePlayById(missionId);
