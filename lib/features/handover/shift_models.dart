/// 交班台的数据模型。
///
/// 数据刻意保持纯 Dart：一轮回应由「带功能标签的短句块」组成，对方的反应、
/// 写入便笺的事实和最终交班条都由这些标签推导，不依赖语音识别或自由文本评分。
library;

enum ShiftLevel {
  a0('A0'),
  a1('A1'),
  a2('A2');

  const ShiftLevel(this.code);

  final String code;

  /// 0.8.0 起界面对外显示 CEFR 三级：起步版→A1 入门、标准版→A2 基础、
  /// 挑战版→B1 进阶。`.code` 仍是旧档案 `lvyu.shifts.v1` 里的存储代码，
  /// 不改写历史记录，只在界面层换算成统一标尺。
  String get cefrCode {
    switch (this) {
      case ShiftLevel.a0:
        return 'A1';
      case ShiftLevel.a1:
        return 'A2';
      case ShiftLevel.a2:
        return 'B1';
    }
  }

  static ShiftLevel fromCode(String? code) {
    switch ((code ?? '').toUpperCase()) {
      case 'A0':
        return ShiftLevel.a0;
      case 'A2':
        return ShiftLevel.a2;
      case 'A1':
      default:
        return ShiftLevel.a1;
    }
  }

  /// 一次最多能组合几句。Pre-A1 用完整句，少选一句就够。
  int get maxPicks => this == ShiftLevel.a0 ? 2 : 3;

  /// A2 不再展示「安抚 / 问清 / 解释条件」这些拐杖标签。
  bool get showsTags => this != ShiftLevel.a2;

  /// 三档使用同一套任务事实，只换话块粒度：
  /// A0 只用完整句，A1 加半句与干扰项，A2 用压缩句与干扰项。
  bool allowsTier(int tier) {
    switch (this) {
      case ShiftLevel.a0:
        return tier == 0;
      case ShiftLevel.a1:
        return tier <= 1;
      case ShiftLevel.a2:
        return tier >= 1;
    }
  }
}

class ShiftMaterial {
  const ShiftMaterial({required this.title, required this.lines});

  final String title;
  final List<String> lines;
}

class ShiftRequirement {
  const ShiftRequirement(this.tag, this.label);

  final String tag;
  final String label;
}

class ShiftChunk {
  const ShiftChunk({
    required this.id,
    required this.label,
    required this.text,
    required this.tags,
    required this.tier,
    this.note,
  });

  final String id;
  final String label;
  final String text;
  final Set<String> tags;
  final int tier;

  /// 选择这块并过关后写进班次便笺的事实。
  final String? note;
}

class ShiftRound {
  const ShiftRound({
    required this.guestText,
    required this.requiredTags,
    required this.chunks,
    required this.guestReply,
    this.guestReplyByTag = const <String, String>{},
    this.blockedTags = const <String, String>{},
    this.notes = const <String>[],
    this.notesWhenAbsent = const <String, String>{},
  });

  final String guestText;

  /// 满足这些功能，客人才会接受这次回应并进入下一轮。
  final List<ShiftRequirement> requiredTags;
  final List<ShiftChunk> chunks;

  /// 缺少标签时，保持在同一轮并给出明确提示。
  final String guestReply;

  /// 选中了某个可选标签时，客人的反应替换成更具体的那一句。
  final Map<String, String> guestReplyByTag;

  /// 这些标签不能出现：选中后本次回应不被接受，并说明原因。
  final Map<String, String> blockedTags;

  /// 过关后固定写入便笺的事实。
  final List<String> notes;

  /// 当某个可选标签没有被选中时，写入对应的「未做」事实。
  final Map<String, String> notesWhenAbsent;
}

class ShiftHandoverOption {
  const ShiftHandoverOption({
    required this.id,
    required this.text,
    this.correct = false,
    this.whenTags = const <String>{},
    this.unlessTags = const <String>{},
  });

  final String id;
  final String text;

  /// 是否是正确答案（还要满足下面的标签条件）。
  final bool correct;
  final Set<String> whenTags;
  final Set<String> unlessTags;

  bool matches(Set<String> pathTags) =>
      correct &&
      whenTags.every(pathTags.contains) &&
      unlessTags.every((String tag) => !pathTags.contains(tag));
}

class ShiftHandoverField {
  const ShiftHandoverField({
    required this.id,
    required this.label,
    required this.hint,
    required this.options,
  });

  final String id;
  final String label;
  final String hint;
  final List<ShiftHandoverOption> options;
}

class ShiftTask {
  const ShiftTask({
    required this.id,
    required this.roleId,
    required this.roleName,
    required this.title,
    required this.hook,
    required this.teaser,
    required this.shiftLine,
    required this.place,
    required this.guestName,
    required this.materials,
    required this.rounds,
    required this.handoverFields,
    required this.completionLine,
  });

  final String id;
  final String roleId;
  final String roleName;
  final String title;

  /// 首页值班卡上的一句现场感钩子。
  final String hook;
  final String teaser;
  final String shiftLine;
  final String place;
  final String guestName;
  final List<ShiftMaterial> materials;
  final List<ShiftRound> rounds;
  final List<ShiftHandoverField> handoverFields;
  final String completionLine;

  ShiftLevel get defaultLevel => ShiftLevel.a1;
}
