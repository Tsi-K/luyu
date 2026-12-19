import 'content_schema.dart';
import 'content_taxonomy.dart';

/// 三语文本。允许 en/ms 为空（未翻译），但 zh 必填。
class L10n {
  const L10n({required this.zh, this.pinyin = '', this.en = '', this.ms = ''});

  final String zh;
  final String pinyin;
  final String en;
  final String ms;

  factory L10n.fromJson(Object? json, String path) {
    if (json is! Map<String, dynamic>) {
      throw ContentFormatException(path, '应为对象，实际是 ${json.runtimeType}');
    }
    final Object? zh = json['zh'];
    if (zh is! String || zh.trim().isEmpty) {
      throw ContentFormatException('$path.zh', '中文原文不能为空');
    }
    return L10n(
      zh: zh.trim(),
      pinyin: _str(json['pinyin']),
      en: _str(json['en']),
      ms: _str(json['ms']),
    );
  }

  bool get hasTranslation => en.isNotEmpty && ms.isNotEmpty;

  L10n copyWith({String? zh, String? pinyin, String? en, String? ms}) => L10n(
        zh: zh ?? this.zh,
        pinyin: pinyin ?? this.pinyin,
        en: en ?? this.en,
        ms: ms ?? this.ms,
      );
}

/// 一条可朗读的内容（一句话）。
class ContentItem {
  const ContentItem({
    required this.id,
    required this.order,
    required this.text,
    this.level = 'A1',
    this.translationStatus = 'pending',
    this.sourceRef = '',
  });

  final String id;
  final int order;
  final L10n text;
  final String level;
  final String translationStatus;
  final String sourceRef;

  String get idPath => id;

  factory ContentItem.fromJson(Object? json, String path) {
    final Map<String, dynamic> map = _obj(json, path);
    return ContentItem(
      id: _requireId(map, path),
      order: _requireInt(map, 'order', path),
      text: L10n.fromJson(map, path),
      level: _str(map['level'], fallback: 'A1'),
      translationStatus: _str(map['translationStatus'], fallback: 'pending'),
      sourceRef: _str(map['sourceRef']),
    );
  }
}

// ---------------------------------------------------------------------------
// 常用表达
// ---------------------------------------------------------------------------

class ExpressionGroup {
  const ExpressionGroup({
    required this.id,
    required this.title,
    required this.order,
    required this.items,
    this.level = 'A1',
    this.roleId,
    this.audience = ContentAudience.general,
  });

  final String id;
  final L10n title;
  final int order;
  final List<ContentItem> items;
  final String level;

  /// 岗位专属短句所属的岗位 id；通用表达为空。
  final String? roleId;

  /// 通用 / 职业 / 其他：由内容包提供，界面据此着色、排序与筛选。
  final ContentAudience audience;

  factory ExpressionGroup.fromJson(Object? json, String path) {
    final Map<String, dynamic> map = _obj(json, path);
    final List<dynamic> rawItems = _list(map, 'items', path);
    return ExpressionGroup(
      id: _requireId(map, path),
      title: L10n.fromJson(map['title'], '$path.title'),
      order: _requireInt(map, 'order', path),
      level: _str(map['level'], fallback: 'A1'),
      roleId: ((map['roleId'] as String?)?.trim().isEmpty ?? true)
          ? null
          : (map['roleId'] as String).trim(),
      audience: ContentAudienceX.fromWire(
        map['audience'],
        roleId: map['roleId'] is String ? map['roleId'] as String : null,
      ),
      items: <ContentItem>[
        for (int i = 0; i < rawItems.length; i++)
          ContentItem.fromJson(rawItems[i], '$path.items[$i]'),
      ],
    );
  }
}

class ExpressionModule {
  const ExpressionModule({required this.groups, this.schemaVersion = 1});

  final int schemaVersion;
  final List<ExpressionGroup> groups;

  factory ExpressionModule.fromJson(Object? json,
      [String path = 'expressions']) {
    final Map<String, dynamic> map = _obj(json, path);
    final List<dynamic> raw = _list(map, 'groups', path);
    return ExpressionModule(
      schemaVersion: _int(map['schemaVersion'], 1),
      groups: <ExpressionGroup>[
        for (int i = 0; i < raw.length; i++)
          ExpressionGroup.fromJson(raw[i], '$path.groups[$i]'),
      ],
    );
  }

  int get itemCount =>
      groups.fold(0, (int sum, ExpressionGroup g) => sum + g.items.length);
}

// ---------------------------------------------------------------------------
// 导览讲解
// ---------------------------------------------------------------------------

class GuideScript {
  const GuideScript({
    required this.id,
    required this.kind,
    required this.city,
    required this.title,
    required this.order,
    required this.sentences,
    this.keywords = const <String>[],
    this.level = 'B1',
    this.mediaId = '',
    this.roleId,
    this.audience = ContentAudience.general,
  });

  final String id;
  final String kind; // attraction / specialty
  final String city;
  final L10n title;
  final int order;
  final List<ContentItem> sentences;
  final List<String> keywords;
  final String level;
  final String mediaId;
  final String? roleId;
  final ContentAudience audience;

  int get charCount =>
      sentences.fold(0, (int s, ContentItem i) => s + i.text.zh.length);

  factory GuideScript.fromJson(Object? json, String path) {
    final Map<String, dynamic> map = _obj(json, path);
    final List<dynamic> raw = _list(map, 'sentences', path);
    return GuideScript(
      id: _requireId(map, path),
      kind: _str(map['kind'], fallback: 'attraction'),
      city: _str(map['city']),
      title: L10n.fromJson(map['title'], '$path.title'),
      order: _requireInt(map, 'order', path),
      level: _str(map['level'], fallback: 'B1'),
      mediaId: _str(map['mediaId']),
      roleId: _str(map['roleId']).isEmpty ? null : _str(map['roleId']),
      audience: ContentAudienceX.fromWire(
        map['audience'],
        roleId: _str(map['roleId']),
      ),
      keywords: <String>[
        for (final Object? k in _rawList(map['keywords']))
          if (k is String && k.trim().isNotEmpty) k.trim(),
      ],
      sentences: <ContentItem>[
        for (int i = 0; i < raw.length; i++)
          ContentItem.fromJson(raw[i], '$path.sentences[$i]'),
      ],
    );
  }
}

class GuideModule {
  const GuideModule({required this.scripts, this.schemaVersion = 1});

  final int schemaVersion;
  final List<GuideScript> scripts;

  factory GuideModule.fromJson(Object? json, [String path = 'guide']) {
    final Map<String, dynamic> map = _obj(json, path);
    final List<dynamic> raw = _list(map, 'scripts', path);
    return GuideModule(
      schemaVersion: _int(map['schemaVersion'], 1),
      scripts: <GuideScript>[
        for (int i = 0; i < raw.length; i++)
          GuideScript.fromJson(raw[i], '$path.scripts[$i]'),
      ],
    );
  }

  int get sentenceCount =>
      scripts.fold(0, (int sum, GuideScript s) => sum + s.sentences.length);
}

// ---------------------------------------------------------------------------
// 情景对话
// ---------------------------------------------------------------------------

class DialogueExchange {
  const DialogueExchange({
    required this.id,
    required this.order,
    required this.prompt,
    required this.answers,
  });

  final String id;
  final int order;
  final ContentItem prompt;
  final List<ContentItem> answers;

  bool get hasMultipleAnswers => answers.length > 1;

  factory DialogueExchange.fromJson(Object? json, String path) {
    final Map<String, dynamic> map = _obj(json, path);
    final List<dynamic> raw = _list(map, 'answers', path);
    return DialogueExchange(
      id: _requireId(map, path),
      order: _requireInt(map, 'order', path),
      prompt: ContentItem.fromJson(map['prompt'], '$path.prompt'),
      answers: <ContentItem>[
        for (int i = 0; i < raw.length; i++)
          ContentItem.fromJson(raw[i], '$path.answers[$i]'),
      ],
    );
  }
}

class DialogueScene {
  const DialogueScene({
    required this.id,
    required this.topic,
    required this.title,
    required this.order,
    required this.exchanges,
    this.level = 'A1',
    this.roleId,
    this.audience = ContentAudience.general,
  });

  final String id;
  final String topic; // directions / payment / time / food
  final L10n title;
  final int order;
  final List<DialogueExchange> exchanges;
  final String level;
  final String? roleId;
  final ContentAudience audience;

  factory DialogueScene.fromJson(Object? json, String path) {
    final Map<String, dynamic> map = _obj(json, path);
    final List<dynamic> raw = _list(map, 'exchanges', path);
    return DialogueScene(
      id: _requireId(map, path),
      topic: _str(map['topic'], fallback: 'directions'),
      title: L10n.fromJson(map['title'], '$path.title'),
      order: _requireInt(map, 'order', path),
      level: _str(map['level'], fallback: 'A1'),
      roleId: _str(map['roleId']).isEmpty ? null : _str(map['roleId']),
      audience: ContentAudienceX.fromWire(
        map['audience'],
        roleId: _str(map['roleId']),
      ),
      exchanges: <DialogueExchange>[
        for (int i = 0; i < raw.length; i++)
          DialogueExchange.fromJson(raw[i], '$path.exchanges[$i]'),
      ],
    );
  }
}

class DialogueModule {
  const DialogueModule({required this.scenes, this.schemaVersion = 1});

  final int schemaVersion;
  final List<DialogueScene> scenes;

  factory DialogueModule.fromJson(Object? json, [String path = 'dialogue']) {
    final Map<String, dynamic> map = _obj(json, path);
    final List<dynamic> raw = _list(map, 'scenes', path);
    return DialogueModule(
      schemaVersion: _int(map['schemaVersion'], 1),
      scenes: <DialogueScene>[
        for (int i = 0; i < raw.length; i++)
          DialogueScene.fromJson(raw[i], '$path.scenes[$i]'),
      ],
    );
  }

  int get exchangeCount =>
      scenes.fold(0, (int sum, DialogueScene s) => sum + s.exchanges.length);
}

// ---------------------------------------------------------------------------
// 口语练习
// ---------------------------------------------------------------------------

/// 评分要点：内容覆盖 / 语言准确 / 流利度，各 0–2 分。
class Rubric {
  const Rubric({
    this.content = '',
    this.language = '',
    this.fluency = '',
    this.maxScore = 6,
    this.passScore = 4,
  });

  final String content;
  final String language;
  final String fluency;
  final int maxScore;
  final int passScore;

  bool get isComplete =>
      content.isNotEmpty && language.isNotEmpty && fluency.isNotEmpty;

  factory Rubric.fromJson(Object? json, String path) {
    if (json == null) {
      return const Rubric();
    }
    final Map<String, dynamic> map = _obj(json, path);
    return Rubric(
      content: _str(map['content']),
      language: _str(map['language']),
      fluency: _str(map['fluency']),
      maxScore: _int(map['maxScore'], 6),
      passScore: _int(map['passScore'], 4),
    );
  }
}

/// 游客画像的结构化约束。资料原文是「图片+语音」，此处改为可回看的六个槽位。
class ProfileConstraints {
  const ProfileConstraints({
    this.days = 0,
    this.pax = 0,
    this.startCity = '',
    this.interests = const <String>[],
    this.diet = const <String>[],
    this.budget = '',
  });

  final int days;
  final int pax;
  final String startCity;
  final List<String> interests;
  final List<String> diet;
  final String budget;

  bool get isEmpty =>
      days == 0 &&
      pax == 0 &&
      startCity.isEmpty &&
      interests.isEmpty &&
      diet.isEmpty &&
      budget.isEmpty;

  factory ProfileConstraints.fromJson(Object? json, String path) {
    if (json == null) {
      return const ProfileConstraints();
    }
    final Map<String, dynamic> map = _obj(json, path);
    return ProfileConstraints(
      days: _int(map['days'], 0),
      pax: _int(map['pax'], 0),
      startCity: _str(map['startCity']),
      budget: _str(map['budget']),
      interests: _stringList(map['interests']),
      diet: _stringList(map['diet']),
    );
  }
}

class OralTask {
  const OralTask({
    required this.id,
    required this.type,
    required this.order,
    required this.prompt,
    this.level = 'A1',
    this.sampleAnswer = '',
    this.mustInclude = const <String>[],
    this.targetSec = 60,
    this.draft = true,
    this.rubric = const Rubric(),
    this.keywords = const <String>[],
    this.constraints = const ProfileConstraints(),
    this.sourceRef = '',
    this.roleId,
    this.audience = ContentAudience.general,
  });

  final String id;

  /// randomQa / guidePractice / itinerary
  final String type;
  final int order;
  final L10n prompt;
  final String level;
  final String sampleAnswer;
  final List<String> mustInclude;
  final int targetSec;

  /// draft 为 true 时学生端不显示答案，避免把未审校的稿子当标准答案。
  final bool draft;
  final Rubric rubric;
  final List<String> keywords;
  final ProfileConstraints constraints;
  final String sourceRef;
  final String? roleId;
  final ContentAudience audience;

  String get displayAnswer => draft ? '' : sampleAnswer;

  String get groupLabel {
    switch (type) {
      case 'randomQa':
        return '随机问答';
      case 'guidePractice':
        return '讲解练习';
      case 'itinerary':
        return '行程推荐';
      default:
        return type;
    }
  }

  factory OralTask.fromJson(Object? json, String path) {
    final Map<String, dynamic> map = _obj(json, path);
    return OralTask(
      id: _requireId(map, path),
      type: _str(map['type'], fallback: 'randomQa'),
      order: _requireInt(map, 'order', path),
      prompt: L10n.fromJson(map['prompt'], '$path.prompt'),
      level: _str(map['level'], fallback: 'A1'),
      sampleAnswer: _str(map['sampleAnswer']),
      targetSec: _int(map['targetSec'], 60),
      draft: map['draft'] is bool ? map['draft'] as bool : true,
      mustInclude: _stringList(map['mustInclude']),
      keywords: _stringList(map['keywords']),
      rubric: Rubric.fromJson(map['rubric'], '$path.rubric'),
      constraints:
          ProfileConstraints.fromJson(map['constraints'], '$path.constraints'),
      sourceRef: _str(map['sourceRef']),
      roleId: _str(map['roleId']).isEmpty ? null : _str(map['roleId']),
      audience: ContentAudienceX.fromWire(
        map['audience'],
        roleId: _str(map['roleId']),
      ),
    );
  }
}

class OralModule {
  const OralModule({required this.tasks, this.schemaVersion = 1});

  final int schemaVersion;
  final List<OralTask> tasks;

  factory OralModule.fromJson(Object? json, [String path = 'oral']) {
    final Map<String, dynamic> map = _obj(json, path);
    final List<dynamic> raw = _list(map, 'tasks', path);
    return OralModule(
      schemaVersion: _int(map['schemaVersion'], 1),
      tasks: <OralTask>[
        for (int i = 0; i < raw.length; i++)
          OralTask.fromJson(raw[i], '$path.tasks[$i]'),
      ],
    );
  }

  List<OralTask> byType(String type) =>
      tasks.where((OralTask t) => t.type == type).toList(growable: false);
}

// ---------------------------------------------------------------------------
// 词表
// ---------------------------------------------------------------------------

class LexiconEntry {
  const LexiconEntry({
    required this.id,
    required this.zh,
    this.pinyin = '',
    this.pos = '',
    this.en = '',
    this.ms = '',
    this.example = '',
    this.refId = '',
  });

  final String id;
  final String zh;
  final String pinyin;
  final String pos;
  final String en;
  final String ms;
  final String example;
  final String refId;

  factory LexiconEntry.fromJson(Object? json, String path) {
    final Map<String, dynamic> map = _obj(json, path);
    final Object? zh = map['zh'];
    if (zh is! String || zh.trim().isEmpty) {
      throw ContentFormatException('$path.zh', '词条中文不能为空');
    }
    return LexiconEntry(
      id: _requireId(map, path),
      zh: zh.trim(),
      pinyin: _str(map['pinyin']),
      pos: _str(map['pos']),
      en: _str(map['en']),
      ms: _str(map['ms']),
      example: _str(map['example']),
      refId: _str(map['refId']),
    );
  }
}

class LexiconModule {
  const LexiconModule({required this.entries, this.schemaVersion = 1});

  final int schemaVersion;
  final List<LexiconEntry> entries;

  factory LexiconModule.fromJson(Object? json, [String path = 'lexicon']) {
    final Map<String, dynamic> map = _obj(json, path);
    final List<dynamic> raw = _list(map, 'entries', path);
    return LexiconModule(
      schemaVersion: _int(map['schemaVersion'], 1),
      entries: <LexiconEntry>[
        for (int i = 0; i < raw.length; i++)
          LexiconEntry.fromJson(raw[i], '$path.entries[$i]'),
      ],
    );
  }

  LexiconEntry? byId(String id) {
    for (final LexiconEntry e in entries) {
      if (e.id == id) {
        return e;
      }
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// 素材清单
// ---------------------------------------------------------------------------

/// 素材单独一个文件：录音棚交一批音频，只改这里就能点亮，不必碰内容 JSON。
class MediaManifest {
  const MediaManifest({
    this.audio = const <String, String>{},
    this.images = const <String, String>{},
  });

  final Map<String, String> audio;
  final Map<String, String> images;

  bool get isEmpty => audio.isEmpty && images.isEmpty;

  String? audioFor(String itemId) => audio[itemId];

  String? imageFor(String key) => images[key];

  factory MediaManifest.fromJson(Object? json, [String path = 'media']) {
    if (json == null) {
      return const MediaManifest();
    }
    final Map<String, dynamic> map = _obj(json, path);
    return MediaManifest(
      audio: _stringMap(map['audio'], '$path.audio'),
      images: _stringMap(map['images'], '$path.images'),
    );
  }
}

// ---------------------------------------------------------------------------
// 汇总
// ---------------------------------------------------------------------------

class ContentBundle {
  const ContentBundle({
    required this.expressions,
    required this.guide,
    required this.dialogue,
    required this.oral,
    required this.lexicon,
    required this.media,
    this.version = ContentSchema.version,
  });

  final ExpressionModule expressions;
  final GuideModule guide;
  final DialogueModule dialogue;
  final OralModule oral;
  final LexiconModule lexicon;
  final MediaManifest media;
  final int version;

  factory ContentBundle.fromJson({
    required Object? expressions,
    required Object? guide,
    required Object? dialogue,
    required Object? oral,
    required Object? lexicon,
    Object? media,
  }) {
    return ContentBundle(
      expressions: ExpressionModule.fromJson(expressions),
      guide: GuideModule.fromJson(guide),
      dialogue: DialogueModule.fromJson(dialogue),
      oral: OralModule.fromJson(oral),
      lexicon: LexiconModule.fromJson(lexicon),
      media: MediaManifest.fromJson(media),
    );
  }

  int get itemCount =>
      expressions.itemCount +
      guide.sentenceCount +
      dialogue.exchangeCount +
      oral.tasks.length;

  int get audioMissingCount {
    int missing = 0;
    for (final ExpressionGroup g in expressions.groups) {
      for (final ContentItem item in g.items) {
        if (media.audioFor(item.id) == null) {
          missing++;
        }
      }
    }
    for (final GuideScript s in guide.scripts) {
      for (final ContentItem item in s.sentences) {
        if (media.audioFor(item.id) == null) {
          missing++;
        }
      }
    }
    return missing;
  }
}

// ---------------------------------------------------------------------------
// 解析辅助
// ---------------------------------------------------------------------------

Map<String, dynamic> _obj(Object? json, String path) {
  if (json is! Map<String, dynamic>) {
    throw ContentFormatException(path, '应为对象，实际是 ${json.runtimeType}');
  }
  return json;
}

List<dynamic> _list(Map<String, dynamic> map, String key, String path) {
  final Object? value = map[key];
  if (value is! List) {
    throw ContentFormatException('$path.$key', '应为数组');
  }
  return value;
}

List<Object?> _rawList(Object? value) =>
    value is List ? value : const <Object?>[];

int _requireInt(Map<String, dynamic> map, String key, String path) {
  final Object? value = map[key];
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw ContentFormatException('$path.$key', '应为整数');
}

int _int(Object? value, int fallback) =>
    value is num ? value.toInt() : fallback;

String _str(Object? value, {String fallback = ''}) {
  if (value is String) {
    return value.trim();
  }
  return fallback;
}

List<String> _stringList(Object? value) {
  if (value is! List) {
    return const <String>[];
  }
  return <String>[
    for (final Object? e in value)
      if (e is String && e.trim().isNotEmpty) e.trim(),
  ];
}

Map<String, String> _stringMap(Object? value, String path) {
  if (value == null) {
    return const <String, String>{};
  }
  if (value is! Map) {
    throw ContentFormatException(path, '应为对象');
  }
  final Map<String, String> out = <String, String>{};
  value.forEach((Object? k, Object? v) {
    if (k is String && v is String) {
      out[k] = v;
    }
  });
  return out;
}

String _requireId(Map<String, dynamic> map, String path) {
  final Object? id = map['id'];
  if (id is! String || id.trim().isEmpty) {
    throw ContentFormatException('$path.id', 'id 不能为空');
  }
  if (!ContentSchema.isValidId(id)) {
    throw ContentFormatException('$path.id', 'id 不合规：$id');
  }
  return id;
}
