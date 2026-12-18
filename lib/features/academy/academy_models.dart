import 'package:flutter/foundation.dart';

/// 南洋通关的两条路线：岗位线（按服务流程）与地点线（按目的地文化）。
enum JourneyTrack { job, place }

extension JourneyTrackX on JourneyTrack {
  String get label => this == JourneyTrack.job ? '岗位线' : '地点线';
  String get wireName => name;
}

/// 一关里的六种练习。地点线可以只用其中几种，不强行凑满。
enum JourneyStageKind { listening, vocab, sentence, dialogue, speaking, boss }

extension JourneyStageKindX on JourneyStageKind {
  String get label {
    switch (this) {
      case JourneyStageKind.listening:
        return '听辨门';
      case JourneyStageKind.vocab:
        return '词汇桥';
      case JourneyStageKind.sentence:
        return '句型拼图';
      case JourneyStageKind.dialogue:
        return '角色对话';
      case JourneyStageKind.speaking:
        return '语音挑战';
      case JourneyStageKind.boss:
        return 'Boss 关';
    }
  }

  String get hint {
    switch (this) {
      case JourneyStageKind.listening:
        return '听一句，选出它在现场的意思';
      case JourneyStageKind.vocab:
        return '把词和意思配成对';
      case JourneyStageKind.sentence:
        return '把词块拼成地道的句子';
      case JourneyStageKind.dialogue:
        return '选一句接得住客人的回应';
      case JourneyStageKind.speaking:
        return '开口说完整，录音回放再调整';
      case JourneyStageKind.boss:
        return '突发状况连环来袭，稳住现场';
    }
  }
}

/// 错题归类：与间隔复习、薄弱场景推荐共用。
enum ReviewCategory { vocabulary, sentence, pronunciation, culture, emergency }

extension ReviewCategoryX on ReviewCategory {
  String get label {
    switch (this) {
      case ReviewCategory.vocabulary:
        return '词汇';
      case ReviewCategory.sentence:
        return '句型';
      case ReviewCategory.pronunciation:
        return '发音';
      case ReviewCategory.culture:
        return '文化';
      case ReviewCategory.emergency:
        return '应急';
    }
  }
}

/// 错题回炉时的三种题型。
enum ReviewFormat { listeningMeaning, sentenceOrder, scenarioChoice }

class StageOption {
  const StageOption(this.text, {this.correct = false, this.feedback = ''});

  final String text;
  final bool correct;
  final String feedback;
}

class VocabPair {
  const VocabPair(this.zh, this.pinyin, this.en, this.ms);

  final String zh;
  final String pinyin;
  final String en;
  final String ms;
}

class DialogueBeat {
  const DialogueBeat({required this.guest, required this.replies});

  final String guest;
  final List<StageOption> replies;
}

class SpeakingTask {
  const SpeakingTask({
    required this.targetZh,
    required this.pinyin,
    required this.keywords,
    required this.tip,
    this.targetSeconds = 15,
  });

  final String targetZh;
  final String pinyin;

  /// 识别或自评时用来判断是否说到要点；不要求一字不差。
  final List<String> keywords;
  final String tip;
  final int targetSeconds;
}

class JourneyStage {
  const JourneyStage({
    required this.id,
    required this.kind,
    required this.title,
    required this.prompt,
    this.ttsText,
    this.options = const <StageOption>[],
    this.pairs = const <VocabPair>[],
    this.chunks = const <String>[],
    this.answer = '',
    this.answerPinyin = '',
    this.beats = const <DialogueBeat>[],
    this.speaking,
    this.explanation = '',
  });

  final String id;
  final JourneyStageKind kind;
  final String title;
  final String prompt;

  /// 听辨门要朗读的句子（听辨门必填）。
  final String? ttsText;
  final List<StageOption> options;
  final List<VocabPair> pairs;

  /// 句型拼图：按正确顺序给出的词块；界面上会打乱显示。
  final List<String> chunks;
  final String answer;
  final String answerPinyin;
  final List<DialogueBeat> beats;
  final SpeakingTask? speaking;
  final String explanation;
}

class JourneyNode {
  const JourneyNode({
    required this.id,
    required this.track,
    required this.title,
    required this.subtitle,
    required this.place,
    required this.role,
    required this.iconKey,
    required this.accentIndex,
    required this.stages,
    this.hook = '',
  });

  final String id;
  final JourneyTrack track;
  final String title;
  final String subtitle;
  final String place;
  final String role;
  final String iconKey;
  final int accentIndex;
  final List<JourneyStage> stages;
  final String hook;
}

class AcademyBadge {
  const AcademyBadge({
    required this.id,
    required this.title,
    required this.description,
  });

  final String id;
  final String title;
  final String description;
}

/// 情景角色扮演的五个可观察维度（发音单列在语音挑战中评估）。
enum RolePlayDimension { information, grammar, politeness, coherence, culture }

extension RolePlayDimensionX on RolePlayDimension {
  String get label {
    switch (this) {
      case RolePlayDimension.information:
        return '信息完整';
      case RolePlayDimension.grammar:
        return '语法用词';
      case RolePlayDimension.politeness:
        return '礼貌得体';
      case RolePlayDimension.coherence:
        return '流利连贯';
      case RolePlayDimension.culture:
        return '跨文化意识';
    }
  }
}

class RolePlayReply {
  const RolePlayReply({
    required this.text,
    required this.scores,
    required this.feedback,
  });

  final String text;

  /// 每项 0–2 分，五项合计 10 分。
  final Map<RolePlayDimension, int> scores;
  final String feedback;

  int get total => scores.values.fold<int>(0, (int sum, int v) => sum + v);
}

class RolePlayRound {
  const RolePlayRound({required this.guest, required this.replies});

  final String guest;
  final List<RolePlayReply> replies;
}

class RolePlayMission {
  const RolePlayMission({
    required this.id,
    required this.title,
    required this.scene,
    required this.touristType,
    required this.incident,
    required this.summary,
    required this.guestName,
    required this.rounds,
    required this.phraseCard,
    required this.nextMissionId,
    this.recommendedNodeId = '',
  });

  final String id;
  final String title;
  final String scene;
  final String touristType;
  final String incident;
  final String summary;
  final String guestName;
  final List<RolePlayRound> rounds;

  /// 通关后生成的可复制话术卡。
  final List<String> phraseCard;
  final String nextMissionId;
  final String recommendedNodeId;

  /// 每一轮最高可得分之和（不同剧本的最优回应不一定都是满分）。
  int get maxScore {
    int total = 0;
    for (final RolePlayRound round in rounds) {
      int best = 0;
      for (final RolePlayReply reply in round.replies) {
        if (reply.total > best) best = reply.total;
      }
      total += best;
    }
    return total;
  }
}

class CultureCase {
  const CultureCase({
    required this.id,
    required this.category,
    required this.kind,
    required this.title,
    required this.scenario,
    required this.options,
    required this.explanation,
    required this.takeaway,
    this.ttsText,
  });

  final String id;

  /// 称呼礼貌 / 游客习惯 / 宗教饮食 / 本地礼仪 / 常见误解。
  final String category;

  /// 判断 / 情景选择 / 错误示范纠偏。
  final String kind;
  final String title;
  final String scenario;
  final List<StageOption> options;
  final String explanation;
  final String takeaway;
  final String? ttsText;
}

/// 错题的“可复习形态”：记录错误当时就保存足够信息，之后离线也能重练。
class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.category,
    required this.format,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.dueAt,
    required this.createdAt,
    this.step = 0,
    this.lapses = 1,
    this.sourceNodeId = '',
    this.answer = '',
    this.pinyin = '',
    this.chunks = const <String>[],
  });

  final String id;
  final ReviewCategory category;
  final ReviewFormat format;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final DateTime dueAt;
  final DateTime createdAt;

  /// 0 → 1 天后；1 → 3 天后；2 → 7 天后；3 表示已掌握，不再进入队列。
  final int step;
  final int lapses;
  final String sourceNodeId;
  final String answer;
  final String pinyin;
  final List<String> chunks;

  bool get mastered => step >= 3;

  /// 下一次间隔（当前阶段复习成功后）。
  int get nextIntervalDays {
    switch (step) {
      case 0:
        return 3;
      case 1:
        return 7;
      default:
        return 0;
    }
  }

  int get lastIntervalDays => step == 0 ? 1 : (step == 1 ? 3 : 7);

  bool isDue(DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    return !mastered && !dueAt.isAfter(today);
  }

  ReviewItem copyWith({
    DateTime? dueAt,
    int? step,
    int? lapses,
    ReviewCategory? category,
    DateTime? createdAt,
  }) {
    return ReviewItem(
      id: id,
      category: category ?? this.category,
      format: format,
      prompt: prompt,
      options: options,
      correctIndex: correctIndex,
      explanation: explanation,
      dueAt: dueAt ?? this.dueAt,
      createdAt: createdAt ?? this.createdAt,
      step: step ?? this.step,
      lapses: lapses ?? this.lapses,
      sourceNodeId: sourceNodeId,
      answer: answer,
      pinyin: pinyin,
      chunks: chunks,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'category': category.name,
        'format': format.name,
        'prompt': prompt,
        'options': options,
        'correctIndex': correctIndex,
        'explanation': explanation,
        'dueAt': dueAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'step': step,
        'lapses': lapses,
        'sourceNodeId': sourceNodeId,
        'answer': answer,
        'pinyin': pinyin,
        'chunks': chunks,
      };

  factory ReviewItem.fromJson(Map<String, dynamic> json) {
    final List<String> parsedOptions = (json['options'] is List)
        ? (json['options'] as List<dynamic>).map((dynamic e) => '$e').toList()
        : <String>[];
    final List<String> parsedChunks = (json['chunks'] is List)
        ? (json['chunks'] as List<dynamic>).map((dynamic e) => '$e').toList()
        : <String>[];
    ReviewCategory category = ReviewCategory.vocabulary;
    for (final ReviewCategory c in ReviewCategory.values) {
      if (c.name == json['category']) category = c;
    }
    ReviewFormat format = ReviewFormat.scenarioChoice;
    for (final ReviewFormat f in ReviewFormat.values) {
      if (f.name == json['format']) format = f;
    }
    return ReviewItem(
      id: '${json['id'] ?? ''}',
      category: category,
      format: format,
      prompt: '${json['prompt'] ?? ''}',
      options: parsedOptions,
      correctIndex: (json['correctIndex'] is num)
          ? (json['correctIndex'] as num).toInt()
          : 0,
      explanation: '${json['explanation'] ?? ''}',
      dueAt: DateTime.tryParse('${json['dueAt'] ?? ''}') ??
          DateTime(2000, 1, 1),
      createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}') ??
          DateTime(2000, 1, 1),
      step: (json['step'] is num)
          ? (json['step'] as num).toInt().clamp(0, 3)
          : 0,
      lapses: (json['lapses'] is num) ? (json['lapses'] as num).toInt() : 1,
      sourceNodeId: '${json['sourceNodeId'] ?? ''}',
      answer: '${json['answer'] ?? ''}',
      pinyin: '${json['pinyin'] ?? ''}',
      chunks: parsedChunks,
    );
  }
}

/// 轻量的每日任务完成记录（按天重置）。
class DailyAcademyProgress {
  DailyAcademyProgress({required this.dayKey, required this.done});

  final String dayKey;
  final Set<String> done;
}

/// 复习结果：答对推进到下个间隔，答错回到 1 天后再见。
class ReviewOutcome {
  const ReviewOutcome({required this.correct, required this.item});
  final bool correct;
  final ReviewItem item;
}

/// 只读的应用内提示，供调试/测试断言。
@immutable
class AcademySnapshot {
  const AcademySnapshot({
    required this.xp,
    required this.streakDays,
    required this.clearedJobs,
    required this.clearedPlaces,
    required this.dueReviews,
  });

  final int xp;
  final int streakDays;
  final int clearedJobs;
  final int clearedPlaces;
  final int dueReviews;
}
