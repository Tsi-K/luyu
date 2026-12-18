import '../core/app_language.dart';
import '../core/strings.dart';

/// ============================================================================
/// 数据模型
/// ============================================================================
/// 这一层刻意保持「纯数据 + 少量派生 getter」，不依赖任何 UI。
/// 后续接入真实内容（CMS / JSON / 远程接口）时，只需替换 lib/data 下的
/// 数据源，模型和页面都不用改。
/// ============================================================================

/// 听说读写——与需求文档中的四个功能板块一一对应。
enum SkillArea { listening, speaking, reading, writing }

extension SkillAreaX on SkillArea {
  String get label {
    switch (this) {
      case SkillArea.listening:
        return '听力';
      case SkillArea.speaking:
        return '口语';
      case SkillArea.reading:
        return '阅读';
      case SkillArea.writing:
        return '写作';
    }
  }

  String get iconKey {
    switch (this) {
      case SkillArea.listening:
        return 'headphones';
      case SkillArea.speaking:
        return 'mic';
      case SkillArea.reading:
        return 'book';
      case SkillArea.writing:
        return 'edit';
    }
  }
}

/// 内容主题：景点讲解 / 饮食推荐 / 行程安排 / 参观礼仪 / 接待服务
enum LessonTheme { siteStory, food, itinerary, etiquette, service }

extension LessonThemeX on LessonTheme {
  String get label {
    switch (this) {
      case LessonTheme.siteStory:
        return '景点讲解';
      case LessonTheme.food:
        return '饮食推荐';
      case LessonTheme.itinerary:
        return '行程安排';
      case LessonTheme.etiquette:
        return '参观礼仪';
      case LessonTheme.service:
        return '接待服务';
    }
  }

  String get labelEn {
    switch (this) {
      case LessonTheme.siteStory:
        return 'Site storytelling';
      case LessonTheme.food:
        return 'Food';
      case LessonTheme.itinerary:
        return 'Itinerary';
      case LessonTheme.etiquette:
        return 'Etiquette';
      case LessonTheme.service:
        return 'Service';
    }
  }
}

/// 课程里的三档水平，对应 CEFR A1 / A2 / B1。
enum Level { starter, basic, confident }

extension LevelX on Level {
  String get label {
    switch (this) {
      case Level.starter:
        return '入门';
      case Level.basic:
        return '基础';
      case Level.confident:
        return '进阶';
    }
  }

  String get code {
    switch (this) {
      case Level.starter:
        return 'A1';
      case Level.basic:
        return 'A2';
      case Level.confident:
        return 'B1';
    }
  }
}

/// 岗位。文案三语，图标记为语义 key，由 UI 映射成 IconData。
class Role {
  const Role({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.toneIndex,
  });

  final String id;
  final L10nText name;
  final String iconKey;
  final int toneIndex;
}

/// 一句情景对话。
class DialogueLine {
  const DialogueLine({
    required this.speakerId,
    required this.speaker,
    required this.zh,
    required this.pinyin,
    required this.en,
    required this.ms,
    this.note,
  });

  final String speakerId;

  /// 说话人显示名（中文，例如「导游（你）」「游客」）
  final String speaker;
  final String zh;
  final String pinyin;
  final String en;
  final String ms;

  /// 可选的中文提示（文化背景 / 语气说明）
  final String? note;

  String translation(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return en;
      case AppLanguage.en:
        return en;
      case AppLanguage.ms:
        return ms;
    }
  }

  bool get isSelf => speakerId == 'self';
}

/// 常用表达（可直接背下来的整句）。
class Phrase {
  const Phrase({
    required this.zh,
    required this.pinyin,
    required this.en,
    required this.ms,
  });

  final String zh;
  final String pinyin;
  final String en;
  final String ms;
}

/// 场景课。
class Scene {
  const Scene({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.roleId,
    required this.theme,
    required this.level,
    required this.minutes,
    required this.toneIndex,
    required this.artVariant,
    required this.skills,
    required this.objectives,
    required this.dialogue,
    required this.phrases,
    required this.vocabIds,
  });

  final String id;
  final L10nText title;
  final L10nText subtitle;
  final String roleId;
  final LessonTheme theme;
  final Level level;
  final int minutes;

  /// 占位封面的色阶索引（见 CoverPalette）
  final int toneIndex;

  /// 占位封面的几何母题编号 0~5
  final int artVariant;
  final List<SkillArea> skills;
  final List<L10nText> objectives;
  final List<DialogueLine> dialogue;
  final List<Phrase> phrases;
  final List<String> vocabIds;

  String titleOf(AppLanguage l) => title.of(l);
  String subtitleOf(AppLanguage l) => subtitle.of(l);
}

/// 生词。
class Vocab {
  const Vocab({
    required this.id,
    required this.zh,
    required this.pinyin,
    required this.pos,
    required this.en,
    required this.ms,
    required this.exampleZh,
    required this.exampleEn,
    required this.exampleMs,
    required this.sceneId,
  });

  final String id;
  final String zh;
  final String pinyin;

  /// 词性（n. / v. / adj. / phr.）
  final String pos;
  final String en;
  final String ms;
  final String exampleZh;
  final String exampleEn;
  final String exampleMs;
  final String sceneId;

  String meaning(AppLanguage l) {
    switch (l) {
      case AppLanguage.zh:
        return en.isNotEmpty ? en : ms;
      case AppLanguage.en:
        return en.isNotEmpty ? en : (ms.isNotEmpty ? ms : zh);
      case AppLanguage.ms:
        return ms.isNotEmpty ? ms : (en.isNotEmpty ? en : zh);
    }
  }

  String example(AppLanguage l) {
    switch (l) {
      case AppLanguage.zh:
        return exampleZh;
      case AppLanguage.en:
        return exampleEn.isNotEmpty ? exampleEn : exampleZh;
      case AppLanguage.ms:
        return exampleMs.isNotEmpty
            ? exampleMs
            : (exampleEn.isNotEmpty ? exampleEn : exampleZh);
    }
  }
}

/// 小测题目。
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.sceneId,
    required this.prompt,
    required this.promptSub,
    required this.options,
    required this.answerIndex,
    required this.explain,
  });

  final String id;
  final String sceneId;
  final String prompt;

  /// 题干的辅助说明（拼音或译文）
  final String promptSub;
  final List<String> options;
  final int answerIndex;
  final String explain;
}

/// 今日任务条目。
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.meta,
    required this.minutes,
    required this.iconKey,
  });

  final String id;
  final String title;
  final String meta;
  final int minutes;
  final String iconKey;
}

/// 一次测验的结果。
class QuizResult {
  const QuizResult({
    required this.sceneId,
    required this.correct,
    required this.total,
    required this.at,
  });

  final String sceneId;
  final int correct;
  final int total;
  final DateTime at;

  double get ratio => total == 0 ? 0 : correct / total;
}
