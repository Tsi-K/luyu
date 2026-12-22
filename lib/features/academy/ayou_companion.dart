import '../../core/app_language.dart';
import 'academy_catalog.dart';
import 'academy_controller.dart';
import 'academy_l10n.dart';
import 'academy_models.dart';

/// 阿游的引导动作：桌宠与首页卡片共用。
enum AyouAction { journey, review, roleplay, culture, foundation }

class AyouDailyItem {
  const AyouDailyItem({
    required this.key,
    required this.zh,
    required this.en,
    required this.ms,
    required this.shortZh,
    required this.shortEn,
    required this.shortMs,
    required this.done,
    required this.action,
  });

  final String key;
  final String zh;
  final String en;
  final String ms;
  final String shortZh;
  final String shortEn;
  final String shortMs;
  final bool done;
  final AyouAction action;
}

class AyouAdvice {
  const AyouAdvice({
    required this.zh,
    required this.en,
    required this.ms,
    required this.action,
    required this.actionZh,
    required this.actionEn,
    required this.actionMs,
  });

  final String zh;
  final String en;
  final String ms;
  final AyouAction action;
  final String actionZh;
  final String actionEn;
  final String actionMs;

  /// 按当前界面语言取阿游的提醒；三种语言一一对应，不拿中文兜底英文界面。
  String messageFor(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return zh;
      case AppLanguage.en:
        return en;
      case AppLanguage.ms:
        return ms;
    }
  }

  /// 与 [messageFor] 配对的主行动按钮文案。
  String actionLabelFor(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return actionZh;
      case AppLanguage.en:
        return actionEn;
      case AppLanguage.ms:
        return actionMs;
    }
  }
}

String ayouDailyLabel(AyouDailyItem item, String languageCode) {
  if (languageCode == 'en') return item.en;
  if (languageCode == 'ms') return item.ms;
  return item.zh;
}

String ayouDailyShortLabel(AyouDailyItem item, String languageCode) {
  if (languageCode == 'en') return item.shortEn;
  if (languageCode == 'ms') return item.shortMs;
  return item.shortZh;
}

List<AyouDailyItem> ayouDailyItems(AcademyController c) {
  return <AyouDailyItem>[
    AyouDailyItem(
      key: 'vocab',
      zh: '3 分钟词汇：过一次词汇桥或回炉词汇错题',
      en: '3 min vocabulary: clear a word bridge or review word mistakes',
      ms: '3 minit kosa kata: selesaikan jambatan perkataan atau ulang kaji kesilapan',
      shortZh: '词汇',
      shortEn: 'Vocabulary',
      shortMs: 'Kosa kata',
      done: c.dailyDone('vocab'),
      action: AyouAction.journey,
    ),
    AyouDailyItem(
      key: 'dialogue',
      zh: '1 个情景对话：角色对话、Boss 关或「游客来了」',
      en: 'One dialogue: role-play a turn, a boss stage or a visitor mission',
      ms: 'Satu dialog: dialog watak, peringkat bos atau misi pelawat',
      shortZh: '情景对话',
      shortEn: 'Dialogue',
      shortMs: 'Dialog',
      done: c.dailyDone('dialogue'),
      action: AyouAction.roleplay,
    ),
    AyouDailyItem(
      key: 'speaking',
      zh: '1 次语音打卡：完成任意一关的语音挑战',
      en: 'One speaking check-in: finish any speaking challenge',
      ms: 'Satu daftar bertutur: selesaikan cabaran bertutur mana-mana',
      shortZh: '语音打卡',
      shortEn: 'Speaking check-in',
      shortMs: 'Daftar bertutur',
      done: c.dailyDone('speaking'),
      action: AyouAction.journey,
    ),
  ];
}

AyouAdvice ayouAdvice(AcademyController c) {
  final int due = c.dueReviewCount();
  if (due > 0) {
    return AyouAdvice(
      zh: '有 $due 道错题到点回炉啦。别怕错，把它们变成你的拿手题。',
      en: '$due review item(s) are due. Mistakes are just questions waiting to become strengths.',
      ms: '$due soalan ulang kaji sudah tiba masanya. Kesilapan akan menjadi kekuatan anda.',
      action: AyouAction.review,
      actionZh: '去回炉',
      actionEn: 'Review now',
      actionMs: 'Ulang kaji',
    );
  }
  if (c.allDailyDone) {
    return AyouAdvice(
      zh: '今天的词汇、对话、语音打卡都完成啦！要不要挑一站文化桥，或者去地点线逛逛？',
      en: 'All three daily check-ins are done! Try a Culture Bridge case or explore a place route.',
      ms: 'Ketiga-tiga daftar harian selesai! Cuba jambatan budaya atau terokai laluan tempat.',
      action: AyouAction.culture,
      actionZh: '去文化桥',
      actionEn: 'Culture Bridge',
      actionMs: 'Jambatan Budaya',
    );
  }
  if (c.foundationCleared == 0 && c.totalStars == 0) {
    return AyouAdvice(
      zh: '完全零基础也没关系。先跟我读拼音、练四声，十分钟就敢开口。',
      en: 'Starting from zero is fine. Learn pinyin and four tones with me first — ten minutes and you can speak.',
      ms: 'Mula dari sifar tidak mengapa. Belajar pinyin dan empat nada dengan saya dahulu.',
      action: AyouAction.foundation,
      actionZh: '去启蒙营',
      actionEn: 'Start camp',
      actionMs: 'Kem permulaan',
    );
  }
  final JourneyNode? node = c.recommendedNode;
  final String titleZh = node?.title ?? '岗位线';
  final String titleEn =
      node == null ? 'Job track' : journeyNodeTitle(node, AppLanguage.en);
  final String titleMs =
      node == null ? 'Laluan kerja' : journeyNodeTitle(node, AppLanguage.ms);
  final int done = c.dailyDoneCount;
  return AyouAdvice(
    zh: '今天已完成 $done/3 项打卡。下一站推荐「$titleZh」，我陪你一句一句来。',
    en: '$done/3 check-ins done today. Next stop: $titleEn. I will go one line at a time with you.',
    ms: '$done/3 daftar selesai hari ini. Perhentian seterusnya: $titleMs. Saya temani anda ayat demi ayat.',
    action: AyouAction.journey,
    actionZh: '继续闯关',
    actionEn: 'Continue',
    actionMs: 'Teruskan',
  );
}

class AyouReport {
  const AyouReport({
    required this.clearedStages,
    required this.speakingStars,
    required this.rolePlayCleared,
    required this.cultureCorrect,
    required this.reviewSessions,
    required this.weakestNodeTitle,
    required this.suggestion,
    required this.suggestionEn,
    required this.suggestionMs,
  });

  final int clearedStages;
  final int speakingStars;
  final int rolePlayCleared;
  final int cultureCorrect;
  final int reviewSessions;
  final String weakestNodeTitle;
  final String suggestion;
  final String suggestionEn;
  final String suggestionMs;

  String suggestionFor(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return suggestion;
      case AppLanguage.en:
        return suggestionEn;
      case AppLanguage.ms:
        return suggestionMs;
    }
  }
}

AyouReport ayouReport(AcademyController c) {
  int clearedStages = 0;
  int speakingStars = 0;
  int totalStages = 0;
  for (final JourneyNode n in kJourneyNodes) {
    for (final JourneyStage s in n.stages) {
      totalStages += 1;
      final int stars = c.starsFor(s.id);
      if (stars > 0) {
        clearedStages += 1;
        if (s.kind == JourneyStageKind.speaking) {
          speakingStars += stars;
        }
      }
    }
  }
  final JourneyNode? weak = c.weakestNode;
  final ReviewCategory? weakCat = c.weakestCategory;
  final JourneyStage? next = c.nextStage;
  final JourneyNode? nextNode = next == null ? null : nodeOfStage(next.id);
  String suggestion;
  String suggestionEn;
  String suggestionMs;
  if (weak != null) {
    suggestion = '薄弱场景：${weak.title}。阿游建议先回炉错题，再去「${weak.title}」重拿三星。';
    suggestionEn =
        'Weak area: ${journeyNodeTitle(weak, AppLanguage.en)}. Ayou suggests clearing review mistakes first, then returning for three stars.';
    suggestionMs =
        'Kawasan lemah: ${journeyNodeTitle(weak, AppLanguage.ms)}. Ayou mencadangkan ulang kaji kesilapan dahulu, kemudian kembali untuk tiga bintang.';
  } else if (weakCat != null) {
    suggestion = '最近「${weakCat.label}」错得较多，先到错题回炉把这类题清掉。';
    suggestionEn =
        'Recent mistakes are mostly in ${reviewCategoryLabel(weakCat, AppLanguage.en)}. Clear that category in the review queue first.';
    suggestionMs =
        'Kesilapan terkini banyak dalam ${reviewCategoryLabel(weakCat, AppLanguage.ms)}. Selesaikan kategori itu dalam senarai ulang kaji dahulu.';
  } else if (clearedStages < totalStages && nextNode != null && next != null) {
    suggestion = '下一步推荐「${nextNode.title}」的${next.kind.label}，约 2 分钟。';
    suggestionEn =
        'Next up: ${journeyStageKindLabel(next.kind, AppLanguage.en)} in ${journeyNodeTitle(nextNode, AppLanguage.en)}, about 2 minutes.';
    suggestionMs =
        'Seterusnya: ${journeyStageKindLabel(next.kind, AppLanguage.ms)} di ${journeyNodeTitle(nextNode, AppLanguage.ms)}, kira-kira 2 minit.';
  } else {
    suggestion = '全部关卡都练过了，挑一站拿满三星，或者去「游客来了」稳一次现场。';
    suggestionEn =
        'Every stage has been practised. Pick a stop for three stars, or revisit Visitors are here to sharpen your floor skills.';
    suggestionMs =
        'Semua peringkat telah dilatih. Pilih satu perhentian untuk tiga bintang, atau kunjungi semula Tetamu tiba untuk mengasah kemahiran di medan.';
  }
  return AyouReport(
    clearedStages: clearedStages,
    speakingStars: speakingStars,
    rolePlayCleared: c.rolePlayClearedCount,
    cultureCorrect: c.cultureCorrect,
    reviewSessions: c.reviewSessions,
    weakestNodeTitle: weak?.title ?? '暂无',
    suggestion: suggestion,
    suggestionEn: suggestionEn,
    suggestionMs: suggestionMs,
  );
}
