/// 内容契约：所有内容层代码只认这里的常量。
///
/// 规则集中在此处的理由：模型、校验器、构建脚本三处都要用到「什么是合法的
/// 一条内容」，分散定义必然漂移。
class ContentSchema {
  ContentSchema._();

  static const int version = 1;

  /// CEFR 三级任务难度：A1 入门 / A2 基础 / B1 进阶。定级依据见
  /// docs/LEVEL_FRAMEWORK.md；零基础启蒙内容在 A1 入门营内，不另设等级。
  static const Set<String> levels = <String>{'A1', 'A2', 'B1'};

  static const Set<String> boardIds = <String>{
    'expressions',
    'guide',
    'dialogue',
    'oral',
  };

  static const Set<String> dialogueTopics = <String>{
    'directions',
    'payment',
    'time',
    'food',
    'checkin',
    'room',
    'dining',
    'shopping',
    'pickup',
    'taxi',
    'clinic',
    'bank',
    'luggage',
    'ticket',
    'tour',
    'facilities',
    'laundry',
    'maintenance',
    'recommend',
    'allergy',
    'bargain',
    'refund',
    'lost',
    'weather',
  };

  static const Set<String> guideKinds = <String>{
    'attraction',
    'specialty',
    'food',
    'craft',
    'service',
  };

  /// 口语练习的三种题型。
  static const Set<String> oralTypes = <String>{
    'randomQa',
    'guidePractice',
    'itinerary',
  };

  static const Set<String> translationStatuses = <String>{
    'ready',
    'pending',
    'draft',
  };

  /// 允许的前缀：exp 常用表达 / gd 讲解 / dlg 对话 / qa 随机问答
  /// gp 讲解练习 / itin 行程 / vocab 词条。
  static final RegExp _id = RegExp(
    r'^(exp|gd|dlg|qa|gp|itin|vocab)\.[a-z0-9_]+(\.[a-z0-9_]+)*$',
  );

  /// 音频路径必须落在 assets/audio 下，扩展名只允许 mp3/m4a。
  static final RegExp audioPath = RegExp(
    r'^assets/audio/[a-z0-9_/]+\.(mp3|m4a)$',
  );

  /// 图片路径必须落在 assets/images 下。
  static final RegExp imagePath = RegExp(
    r'^assets/images/[a-z0-9_/]+\.(png|jpg|jpeg|webp)$',
  );

  /// 含汉字即视为「拼音里混入了汉字」。
  static final RegExp hanzi = RegExp(r'[\u4e00-\u9fff]');

  /// 资料里混用的旧货币写法，用于生成告警。
  ///
  /// 不含单独的「块」：沙爹那段有「切成小块」，会误报。
  static final RegExp legacyCurrency = RegExp(r'人民币|元|块钱');

  static bool isValidId(String value) => _id.hasMatch(value);

  static bool isValidLevel(String value) => levels.contains(value);

  static bool isValidAudioPath(String value) => audioPath.hasMatch(value);

  static bool isValidImagePath(String value) => imagePath.hasMatch(value);
}

/// 四大板块。页面、统计、路由都以它为主键，不用字符串到处传。
enum BoardId { expressions, guide, dialogue, oral }

extension BoardIdX on BoardId {
  /// 本地化键，文案在 [Strings] 里。
  String get l10nKey => 'board.$name';

  /// JSON 里的字符串值，与 [ContentSchema.boardIds] 一致。
  String get wireName => name;

  static BoardId? fromWire(String value) {
    for (final BoardId board in BoardId.values) {
      if (board.name == value) {
        return board;
      }
    }
    return null;
  }
}

/// 内容格式错误。带 path 是为了能直接告诉编辑者「哪个文件哪个字段错了」。
class ContentFormatException implements Exception {
  const ContentFormatException(this.path, this.message);

  final String path;
  final String message;

  @override
  String toString() => 'ContentFormatException($path): $message';
}
