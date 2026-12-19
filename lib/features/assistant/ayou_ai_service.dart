import 'package:flutter/foundation.dart';

import '../../ai/ayou_chat_models.dart';
import '../../core/app_language.dart';
import 'ayou_assistant_models.dart';

/// 阿游助手与本机 AI 服务之间的最小端口。
///
/// 0.8.3 的助手 UI 只依赖这里定义的能力，不关心底层是规则还是模型：
///   - [status]：本机模型当前是否就绪（未下载 / 加载中 / 就绪 / 错误）；
///   - [reply]：根据用户问题、最近对话、界面语言与学习快照生成回复；
///   - [downloadModel]：用户点「去下载模型」时的入口。
///
/// 语音 AI 工程师的真实模型服务只需实现这三个成员（ChangeNotifier 的
/// 状态变化会驱动界面刷新）；测试可注入 Fake，默认使用
/// [LocalRuleAyouAiService]：状态永远是「未下载」，回复是诚实的规则提示，
/// 不会冒充模型生成。
class AyouAiStatus {
  const AyouAiStatus({
    required this.state,
    this.modelName,
    this.detail,
    this.progress,
  });

  const AyouAiStatus.ready({this.modelName, this.detail})
      : state = AyouAiModelState.ready,
        progress = null;

  const AyouAiStatus.notDownloaded({this.detail})
      : state = AyouAiModelState.notDownloaded,
        modelName = null,
        progress = null;

  const AyouAiStatus.loading({this.modelName, this.detail, this.progress})
      : state = AyouAiModelState.loading;

  const AyouAiStatus.error({this.detail, this.modelName})
      : state = AyouAiModelState.error,
        progress = null;

  final AyouAiModelState state;
  final String? modelName;
  final String? detail;
  final double? progress;
}

/// 发给 AI 服务的一次请求。
class AyouAiRequest {
  const AyouAiRequest({
    required this.message,
    required this.history,
    required this.language,
    required this.snapshot,
    this.quickPlayId,
  });

  final String message;

  /// 本次提问之前的历史消息（旧 → 新，不含本次用户输入）。
  final List<AyouAiTurn> history;
  final AppLanguage language;

  /// 本机真实学习进度快照，供规则提示或模型提示词落地使用。
  final AyouStudySnapshot snapshot;

  /// 当前进行的互动玩法 id（`quiz` / `rolePlay` / `rephrase` / `cheer`）。
  /// 它是给模型看的结构化活动状态，不会替换用户实际说的短标签。
  final String? quickPlayId;
}

class AyouAiTurn {
  const AyouAiTurn({required this.fromUser, required this.text});

  final bool fromUser;
  final String text;
}

class AyouAiReply {
  const AyouAiReply({
    required this.text,
    this.fromModel = false,
    this.suggestions = const <String>[],
  });

  final String text;

  /// 必须如实标记：false 表示这是规则提示，不是模型生成。
  final bool fromModel;
  final List<String> suggestions;
}

/// 学习快照：全部来自本机真实记录，不伪造任何进度。
class AyouStudySnapshot {
  const AyouStudySnapshot({
    this.doneTaskKeys = const <String>{},
    this.dueReviews = 0,
    this.streakDays = 0,
    this.totalStars = 0,
    this.roleName = '',
    this.nextNodeTitle,
    this.nextStageTitle,
    this.nextStageKind,
    this.weakestNodeTitle,
    this.pageTitle,
    this.pageHint,
    this.currentQuestion,
    this.dueMistakePrompts = const <String>[],
  });

  /// 今天已完成的三项打卡 key：`vocab` / `dialogue` / `speaking`。
  final Set<String> doneTaskKeys;
  final int dueReviews;
  final int streakDays;
  final int totalStars;
  final String roleName;
  final String? nextNodeTitle;
  final String? nextStageTitle;
  final String? nextStageKind;
  final String? weakestNodeTitle;
  final String? pageTitle;
  final String? pageHint;

  /// 当前题目题干（关卡/回炉卡片上报，供模型或规则提示落地）。
  final String? currentQuestion;

  /// 到期错题摘要（最多 3 条，来自本机真实错题本）。
  final List<String> dueMistakePrompts;

  int get dailyDoneCount => doneTaskKeys.length;
  bool get allDailyDone => dailyDoneCount >= 3;
}

/// 本机 AI 服务的抽象端口。真实实现继承它并在状态变化时 `notifyListeners()`。
abstract class AyouAiService extends ChangeNotifier {
  AyouAiStatus get status;

  Future<AyouAiReply> reply(AyouAiRequest request);

  /// 打开/触发模型下载。返回 true 表示服务已接手（开始下载/打开下载页）；
  /// 返回 false 表示当前实现没有可下载的对话模型，由界面回退到设置入口。
  Future<bool> downloadModel() async => false;

  /// 加载失败后的重试入口（真实模型服务可覆写，例如重新加载本机模型）。
  /// 默认什么也不做：规则服务永远可用，不需要重试模型。
  Future<void> retryLoad() async {}

  /// 设置页可列出的本机模型。规则服务默认没有可切换模型。
  List<AyouChatModelSpec> get modelChoices => const <AyouChatModelSpec>[];

  /// 当前选中（可能尚未下载）的模型；没有可选模型时为 null。
  AyouChatModelSpec? get selectedModelChoice => null;

  /// 查询某个模型是否已下载且通过本地清单检查。失败按未安装处理。
  Future<bool> isModelInstalled(String modelId) async => false;

  /// 切换选中模型。返回 false 表示服务暂忙、ID 未知或当前不可切换。
  Future<bool> switchModel(String modelId) async => false;
}

/// 默认服务：本机没有对话模型时，用可解释的规则提示回答。
///
/// 它诚实地把自己标成 `fromModel: false`，不假装理解开放问题；
/// 所有回答只引用 [AyouStudySnapshot] 里的真实进度。
class LocalRuleAyouAiService extends AyouAiService {
  LocalRuleAyouAiService({AyouAiStatus? status})
      : _status = status ?? const AyouAiStatus.notDownloaded();

  AyouAiStatus _status;

  @override
  AyouAiStatus get status => _status;

  /// 供外部（例如设置页下载完成后）更新状态并通知界面。
  void updateStatus(AyouAiStatus value) {
    _status = value;
    notifyListeners();
  }

  @override
  Future<AyouAiReply> reply(AyouAiRequest request) async {
    return AyouAiReply(
      text: ayouRuleReply(request),
      fromModel: false,
      suggestions: ayouDefaultSuggestions(request.language),
    );
  }
}

const List<String> kAyouTaskKeys = <String>['vocab', 'dialogue', 'speaking'];

/// 建议问题（按界面语言）。
List<String> ayouDefaultSuggestions(AppLanguage language) {
  switch (language) {
    case AppLanguage.zh:
      return const <String>[
        '今天还剩什么任务？',
        '下一步学什么？',
        '给我一个答题提示',
      ];
    case AppLanguage.en:
      return const <String>[
        'What tasks are left today?',
        'What should I practise next?',
        'Give me a hint',
      ];
    case AppLanguage.ms:
      return const <String>[
        'Apakah tugasan yang tinggal hari ini?',
        'Apa yang perlu saya latih seterusnya?',
        'Berikan saya petunjuk',
      ];
  }
}

/// 阿游的四种互动玩法。界面与用户消息只显示短标签；[prompt] 是模型侧
/// 的活动指令，由提示词构建器放进 system 消息，绝不当作学员原话发给模型。
class AyouQuickPlay {
  const AyouQuickPlay({
    required this.id,
    required this.label,
    required this.prompt,
  });

  final String id;
  final String label;
  final String prompt;
}

List<AyouQuickPlay> ayouQuickPlays(AppLanguage language) {
  switch (language) {
    case AppLanguage.zh:
      return const <AyouQuickPlay>[
        AyouQuickPlay(
          id: 'quiz',
          label: '考考我',
          prompt: '请和我玩“考考我”：结合我当前页面或推荐关卡，只出一道适合我难度的简短文旅中文题。'
              '先只出题，不要给答案；等我回答后再点评，并只出下一题。',
        ),
        AyouQuickPlay(
          id: 'rolePlay',
          label: '情景陪练',
          prompt: '请和我玩“情景陪练”：你扮演我岗位现场的一位中国游客，结合我当前页面或推荐关卡，'
              '先用一句自然的中文开场，然后等我的回应。每次只推进一轮，不要替我回答。',
        ),
        AyouQuickPlay(
          id: 'rephrase',
          label: '换个说法',
          prompt: '请帮我“换个说法”：结合我当前页面或推荐关卡，挑一句我可能会用到的岗位中文，'
              '给出一个更礼貌、自然、简短的版本，并用一句话说明什么时候说。',
        ),
        AyouQuickPlay(
          id: 'cheer',
          label: '给我打气',
          prompt: '请“给我打气”：根据我的学习进度、连续学习天数和学习记录，用两三句真诚、简短的话鼓励我，'
              '并告诉我接下来只做哪一小步。',
        ),
      ];
    case AppLanguage.en:
      return const <AyouQuickPlay>[
        AyouQuickPlay(
          id: 'quiz',
          label: 'Quiz me',
          prompt:
              'Let\'s play "Quiz me": based on my current page or recommended stage, '
              'ask one short vocational Chinese question at my level. Only ask the question first; '
              'after I reply, respond briefly and ask one new question.',
        ),
        AyouQuickPlay(
          id: 'rolePlay',
          label: 'Role-play practice',
          prompt:
              'Let\'s play "Role-play practice": you are a Chinese tourist at my workplace. '
              'Using my current page or recommended stage, open with one natural Chinese line '
              'and wait for me to reply. Move one turn at a time and do not answer for me.',
        ),
        AyouQuickPlay(
          id: 'rephrase',
          label: 'Say it another way',
          prompt:
              'Help me "Say it another way": choose one line of workplace Chinese from my '
              'current page or recommended stage. Give me a more polite, natural and shorter '
              'version, then explain in one sentence when to use it.',
        ),
        AyouQuickPlay(
          id: 'cheer',
          label: 'Cheer me on',
          prompt:
              'Cheer me on: based on my learning progress, streak and completed check-ins, '
              'give me two or three sincere, short sentences of encouragement, then name just '
              'one tiny step to take.',
        ),
      ];
    case AppLanguage.ms:
      return const <AyouQuickPlay>[
        AyouQuickPlay(
          id: 'quiz',
          label: 'Uji saya',
          prompt:
              'Mari main "Uji saya": berdasarkan halaman semasa atau peringkat cadangan, '
              'tanya saya satu soalan pendek bahasa Cina untuk kerja. Tanya soalan itu sahaja '
              'dahulu; selepas saya jawab, beri respons ringkas dan tanya satu soalan baharu.',
        ),
        AyouQuickPlay(
          id: 'rolePlay',
          label: 'Latihan main peranan',
          prompt:
              'Mari buat "Latihan main peranan": kamu seorang pelancong China di tempat kerja saya. '
              'Berdasarkan halaman semasa atau peringkat cadangan, buka dengan satu ayat bahasa Cina '
              'yang natural dan tunggu jawapan saya. Satu pusingan setiap kali; jangan jawab untuk saya.',
        ),
        AyouQuickPlay(
          id: 'rephrase',
          label: 'Cakap dengan cara lain',
          prompt:
              'Tolong "Cakap dengan cara lain": pilih satu ayat bahasa Cina untuk kerja daripada '
              'halaman semasa atau peringkat cadangan. Beri versi yang lebih sopan, natural dan ringkas, '
              'kemudian jelaskan dalam satu ayat bila hendak menggunakannya.',
        ),
        AyouQuickPlay(
          id: 'cheer',
          label: 'Beri saya semangat',
          prompt:
              'Beri saya semangat: berdasarkan kemajuan belajar dan bilangan hari berturut-turut saya, '
              'berikan dua atau tiga ayat galakan yang ikhlas dan ringkas, kemudian sebut satu langkah '
              'kecil sahaja untuk saya buat.',
        ),
      ];
  }
}

String _normalizeQuickLabel(String text) =>
    text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// 用户点击（或原样输入）某个玩法标签时，找到对应玩法。
AyouQuickPlay? ayouQuickPlayForLabel(String text, AppLanguage language) {
  final String target = _normalizeQuickLabel(text);
  if (target.isEmpty) {
    return null;
  }
  for (final AyouQuickPlay play in ayouQuickPlays(language)) {
    if (_normalizeQuickLabel(play.label) == target) {
      return play;
    }
  }
  return null;
}

/// 按玩法 id 取当前界面语言的活动指令。
AyouQuickPlay? ayouQuickPlayById(String? id, AppLanguage language) {
  if (id == null || id.isEmpty) {
    return null;
  }
  for (final AyouQuickPlay play in ayouQuickPlays(language)) {
    if (play.id == id) {
      return play;
    }
  }
  return null;
}

/// 互动玩法的模型输出是否足够像一条可以直接给学员看的回复。
///
/// 0.3B / 0.5B 小模型在「考考我」「情景陪练」上容易复述要求、解释自己无法
/// 出题、先写一大段元说明或把角色说反；与其把这类草稿当成本机模型回答，
/// 不如如实回退到规则给出的干净开头（`fromModel=false`）。校验只用于互动
/// 玩法，不限制普通开放问答；合格的真实模型输出仍原样透传。
bool ayouQuickPlayReplyUsable({
  required String playId,
  required String text,
  required bool firstTurn,
}) {
  final String value = text.trim();
  if (value.runes.length < 4) {
    return false;
  }
  final String lower = value.toLowerCase();
  final RegExp meta = RegExp(
    r'我理解您的|根据当前信息|我无法提供|无法提供符合|我可以为您生成|需要说明：|'
    r'i cannot provide|cannot provide|as an ai|saya tidak dapat menyediakan|'
    r'当前互动任务|请和我玩|结合我当前页面|只出一道适合|先只出题|'
    r'等我回答后|活动指令|active practice task|jangan ulang atau petik',
    caseSensitive: false,
  );
  if (meta.hasMatch(lower)) {
    return false;
  }
  // 系统要求纯文本；夹着 Markdown 星号 / 代码块的小模型草稿通常还带元说明。
  if (value.contains('**') || value.contains('```')) {
    return false;
  }
  switch (playId) {
    case 'quiz':
      final int marks = RegExp(r'[？?]').allMatches(value).length;
      if (marks < 1 || marks > 2) {
        return false;
      }
      if (firstTurn && value.runes.length > 160) {
        return false;
      }
    case 'rolePlay':
      if (RegExp(
        r'我扮演|我是一名|我是一位|我作为|i am playing|i play the role|saya berperanan',
        caseSensitive: false,
      ).hasMatch(value)) {
        return false;
      }
      if (firstTurn && value.runes.length > 120) {
        return false;
      }
    case 'rephrase':
      if (!const <String>[
        '请',
        '麻烦',
        '您好',
        '谢谢',
        '可以吗',
        '请问',
        '能不能',
        '不好意思',
      ].any(value.contains)) {
        return false;
      }
      if (firstTurn && value.runes.length > 240) {
        return false;
      }
    case 'cheer':
      if (RegExp(
        r'谢谢你的鼓励|谢谢您的鼓励|我正在努力|我会努力|我会加油|我来听你说|我也来试|'
        r"thank you for (your )?encouragement|i am trying|i will keep trying|i'll try",
        caseSensitive: false,
      ).hasMatch(value)) {
        return false;
      }
      final bool addressesLearner = value.contains('你') ||
          value.contains('您') ||
          lower.contains(' you ') ||
          lower.contains('your ') ||
          value.contains('awak') ||
          value.contains('anda');
      if (!addressesLearner) {
        return false;
      }
      if (firstTurn && value.runes.length > 220) {
        return false;
      }
  }
  return true;
}

String _taskLabel(String key, AppLanguage language) {
  switch (key) {
    case 'vocab':
      switch (language) {
        case AppLanguage.zh:
          return '词汇';
        case AppLanguage.en:
          return 'vocabulary';
        case AppLanguage.ms:
          return 'kosa kata';
      }
    case 'dialogue':
      switch (language) {
        case AppLanguage.zh:
          return '情景对话';
        case AppLanguage.en:
          return 'dialogue';
        case AppLanguage.ms:
          return 'dialog';
      }
    case 'speaking':
      switch (language) {
        case AppLanguage.zh:
          return '语音打卡';
        case AppLanguage.en:
          return 'speaking check-in';
        case AppLanguage.ms:
          return 'daftar bertutur';
      }
    default:
      return key;
  }
}

/// 规则回复：只依据本机真实快照，答案可解释、可预期。
String ayouRuleReply(AyouAiRequest request) {
  final AppLanguage lang = request.language;
  final AyouStudySnapshot s = request.snapshot;
  final String q = request.message.toLowerCase();
  bool hasAny(List<String> needles) => needles.any(q.contains);

  // 0. 互动玩法：规则模式先给出一个可马上使用的开头，并如实说明不能
  // 逐轮点评 / 连续角色扮演。下载并加载本机模型后由模型真正接续对话。
  final AyouQuickPlay? play = ayouQuickPlayForLabel(request.message, lang);
  if (play != null) {
    return _quickPlayRuleReply(play.id, s, lang);
  }

  // 1. 问模型/AI 本身：如实说明当前是规则模式。
  if (hasAny(<String>[
    '模型',
    'ai',
    '你是谁',
    '离线',
    'model',
    'who are you',
    'offline',
    'siapa anda',
    'enjin',
  ])) {
    switch (lang) {
      case AppLanguage.zh:
        return '我是阿游，你的本地导游搭档。现在还没有加载本机对话模型，'
            '我是用规则提示在回答：每日任务、下一步、错题和当前页提示都来自你的本机记录。'
            '想自由聊天，可以点「去下载模型」。';
      case AppLanguage.en:
        return 'I am Ayou, your local guide partner. No on-device chat model is '
            'loaded yet, so I am answering with rule-based hints from your own '
            'records: daily tasks, next step, reviews and page tips. Tap '
            '“Download model” for open-ended chat.';
      case AppLanguage.ms:
        return 'Saya Ayou, rakan pemandu tempatan anda. Model sembang pada '
            'peranti belum dimuatkan, jadi saya menjawab dengan petunjuk '
            'berpandukan peraturan daripada rekod anda: tugasan harian, langkah '
            'seterusnya, ulang kaji dan petunjuk halaman. Ketik “Muat turun '
            'model” untuk sembang bebas.';
    }
  }

  // 2. 问任务/今天。
  if (hasAny(<String>[
    '任务',
    '打卡',
    '今天',
    '今日',
    'task',
    'today',
    'check-in',
    'check in',
    'tugasan',
    'hari ini',
  ])) {
    final List<String> pending = kAyouTaskKeys
        .where((String k) => !s.doneTaskKeys.contains(k))
        .map((String k) => _taskLabel(k, lang))
        .toList(growable: false);
    final String progress;
    switch (lang) {
      case AppLanguage.zh:
        progress = s.allDailyDone
            ? '今天的 3 项打卡都完成了！'
            : '今天已完成 ${s.dailyDoneCount}/3 项打卡，还没完成：${pending.join('、')}。';
      case AppLanguage.en:
        progress = s.allDailyDone
            ? 'All 3 check-ins for today are done!'
            : 'Today: ${s.dailyDoneCount}/3 check-ins done. Still left: ${pending.join(', ')}.';
      case AppLanguage.ms:
        progress = s.allDailyDone
            ? 'Ketiga-tiga daftar harian hari ini sudah selesai!'
            : 'Hari ini: ${s.dailyDoneCount}/3 daftar selesai. Belum selesai: ${pending.join(', ')}.';
    }
    if (s.dueReviews > 0) {
      switch (lang) {
        case AppLanguage.zh:
          return '$progress 另外有 ${s.dueReviews} 道错题到点回炉，先清掉它们更稳。';
        case AppLanguage.en:
          return '$progress Also, ${s.dueReviews} review item(s) are due — clearing them first keeps things solid.';
        case AppLanguage.ms:
          return '$progress Selain itu, ${s.dueReviews} soalan ulang kaji sudah tiba masanya — selesaikan dahulu.';
      }
    }
    if (s.allDailyDone) {
      switch (lang) {
        case AppLanguage.zh:
          return '$progress 下一步可以挑一站文化桥或角色扮演，保持开口的手感。';
        case AppLanguage.en:
          return '$progress Next, try a Culture Bridge case or a role-play to keep speaking.';
        case AppLanguage.ms:
          return '$progress Seterusnya, cuba Jambatan Budaya atau main peranan untuk terus bertutur.';
      }
    }
    final String next = _nextStepText(s, lang);
    return '$progress $next';
  }

  // 3. 问下一步/推荐。
  if (hasAny(<String>[
    '下一步',
    '学什么',
    '推荐',
    '下一站',
    'next',
    'recommend',
    'what should',
    'seterusnya',
    'cadang',
  ])) {
    if (s.nextNodeTitle == null || s.nextStageTitle == null) {
      switch (lang) {
        case AppLanguage.zh:
          return '主线关卡都练过了。下一步可以挑一站回炉错题，或去文化桥换换脑子。';
        case AppLanguage.en:
          return 'You have practised the main stages. Next, review due mistakes or try a Culture Bridge case.';
        case AppLanguage.ms:
          return 'Anda sudah melatih semua peringkat utama. Seterusnya, ulang kaji kesilapan atau cuba Jambatan Budaya.';
      }
    }
    final String node = s.nextNodeTitle!;
    final String stage = s.nextStageTitle!;
    final String kind = s.nextStageKind ?? '';
    switch (lang) {
      case AppLanguage.zh:
        return '下一步推荐「$node」的$kind「$stage」，大约 2 分钟。先听清关键词，再动手选，不用一次全对。';
      case AppLanguage.en:
        return 'Next up: $kind “$stage” in “$node” — about 2 minutes. Catch the key words first; you do not have to get everything right at once.';
      case AppLanguage.ms:
        return 'Seterusnya: $kind “$stage” dalam “$node” — kira-kira 2 minit. Tangkap kata kunci dahulu; tidak perlu betul semuanya sekali gus.';
    }
  }

  // 4. 问错题/回炉/复习。
  if (hasAny(<String>[
    '错题',
    '回炉',
    '复习',
    '到期',
    'mistake',
    'review',
    'due',
    'ulang kaji',
    'kesilapan',
  ])) {
    if (s.dueReviews > 0) {
      switch (lang) {
        case AppLanguage.zh:
          return '有 ${s.dueReviews} 道错题到点回炉啦。答错的题会在 1、3、7 天后回来找你，现在去清掉最省力。';
        case AppLanguage.en:
          return '${s.dueReviews} review item(s) are due. Missed questions come back after 1, 3 and 7 days — clearing them now is easiest.';
        case AppLanguage.ms:
          return '${s.dueReviews} soalan ulang kaji sudah tiba masanya. Soalan yang tersilap kembali selepas 1, 3 dan 7 hari — lebih mudah selesaikan sekarang.';
      }
    }
    switch (lang) {
      case AppLanguage.zh:
        return '现在没有到期错题。答错的题会按 1、3、7 天回到回炉站，到时候阿游再提醒你。';
      case AppLanguage.en:
        return 'No reviews are due right now. Missed questions return after 1, 3 and 7 days, and I will remind you then.';
      case AppLanguage.ms:
        return 'Tiada ulang kaji yang perlu dibuat sekarang. Soalan yang tersilap kembali selepas 1, 3 dan 7 hari, dan saya akan ingatkan anda.';
    }
  }

  // 5. 要提示/不会/卡住。
  if (hasAny(<String>[
    '提示',
    '不会',
    '好难',
    '太难',
    '卡住',
    '怎么办',
    'hint',
    'stuck',
    'help',
    'how do i',
    'petunjuk',
    'bantu',
    'sukar',
  ])) {
    final String? hint = s.pageHint;
    if (hint != null && hint.trim().isNotEmpty) {
      switch (lang) {
        case AppLanguage.zh:
          return '给你一个上下文提示：$hint';
        case AppLanguage.en:
          return 'Here is a context hint: $hint';
        case AppLanguage.ms:
          return 'Ini petunjuk konteks: $hint';
      }
    }
    switch (lang) {
      case AppLanguage.zh:
        return '先别急着一次选对：听清客人话里的关键词，再想哪个回应最合场景，明显不合场合的可以先排除。';
      case AppLanguage.en:
        return 'Do not rush: catch the key words in what the guest said, pick the reply that fits the scene, and rule out anything clearly out of place first.';
      case AppLanguage.ms:
        return 'Jangan tergesa-gesa: tangkap kata kunci dalam ayat tetamu, pilih jawapan yang sesuai dengan situasi, dan buang pilihan yang jelas tidak kena dahulu.';
    }
  }

  // 6. 打招呼 / 道谢。
  if (hasAny(<String>['谢谢', '感谢', 'thanks', 'thank you', 'terima kasih'])) {
    switch (lang) {
      case AppLanguage.zh:
        return '不客气，我一直在。';
      case AppLanguage.en:
        return 'You are welcome — I am right here.';
      case AppLanguage.ms:
        return 'Sama-sama — saya sentiasa di sini.';
    }
  }
  if (hasAny(<String>['你好', '嗨', 'hello', 'hi ', 'hai'])) {
    switch (lang) {
      case AppLanguage.zh:
        return '你好，我是阿游。今天想练哪一句？';
      case AppLanguage.en:
        return 'Hello, I am Ayou. Which line shall we practise today?';
      case AppLanguage.ms:
        return 'Helo, saya Ayou. Ayat mana mahu kita latih hari ini?';
    }
  }

  // 7. 兜底：诚实说明规则模式能回答什么。
  final String next = _nextStepText(s, lang);
  switch (lang) {
    case AppLanguage.zh:
      return '我现在是规则提示模式（本机对话模型未就绪），可以直接回答每日任务、下一步、错题回炉和当前页提示。'
          '试试下面的建议问题。$next';
    case AppLanguage.en:
      return 'I am in rule-hint mode right now (no on-device chat model loaded). '
          'I can answer daily tasks, the next step, due reviews and page hints. '
          'Try a suggested question below. $next';
    case AppLanguage.ms:
      return 'Saya dalam mod petunjuk peraturan buat masa ini (model sembang '
          'peranti belum dimuatkan). Saya boleh menjawab tugasan harian, langkah '
          'seterusnya, ulang kaji dan petunjuk halaman. Cuba soalan cadangan di '
          'bawah. $next';
  }
}

String _quickPlayRuleReply(
  String id,
  AyouStudySnapshot s,
  AppLanguage lang,
) {
  switch (id) {
    case 'quiz':
      final String? current = s.currentQuestion?.trim();
      final String? quiz = current != null && current.isNotEmpty
          ? current
          : (s.dueMistakePrompts.isNotEmpty
              ? s.dueMistakePrompts.first.trim()
              : null);
      switch (lang) {
        case AppLanguage.zh:
          final String question =
              quiz ?? '一位中国游客在酒店前台问：“请问早餐几点开始？”请你用一句礼貌的中文回答。';
          return '考考你：$question\n先试着自己回答，再对照关键词检查。';
        case AppLanguage.en:
          final String question = quiz ??
              'A Chinese guest at a hotel front desk asks: “What time does breakfast start?” How would you answer politely in one Chinese sentence?';
          return 'Quiz me: $question\nTry answering it yourself, then check the key words.';
        case AppLanguage.ms:
          final String question = quiz ??
              'Seorang tetamu China di meja hadapan hotel bertanya: “Pukul berapa sarapan bermula?” Bagaimana anda menjawab dengan sopan dalam satu ayat bahasa Cina?';
          return 'Uji saya: $question\nCuba jawab sendiri dahulu, kemudian semak kata kunci.';
      }
    case 'rolePlay':
      final String? node = s.nextNodeTitle?.trim();
      switch (lang) {
        case AppLanguage.zh:
          final String place = node != null && node.isNotEmpty
              ? '假设你正在「$node」值班。'
              : '假设你正在岗位现场值班。';
          return '好，我来当游客。$place我走近说：“您好，我第一次来，有点不熟悉，能麻烦您帮我一下吗？”'
              ' 轮到你用一句中文回应我。';
        case AppLanguage.en:
          final String place = node != null && node.isNotEmpty
              ? 'Imagine you are on duty at “$node”. '
              : 'Imagine you are on duty at your workplace. ';
          return 'Okay, I am the tourist. ${place}I walk up and say: “Hello, it is my first time here and I am not familiar with the area. Could you help me, please?” '
              'Your turn — reply to me in one Chinese sentence.';
        case AppLanguage.ms:
          final String place = node != null && node.isNotEmpty
              ? 'Bayangkan anda bertugas di “$node”. '
              : 'Bayangkan anda bertugas di tempat kerja anda. ';
          return 'Baik, saya pelancongnya. ${place}Saya menghampiri dan berkata: “Helo, ini kali pertama saya datang dan saya kurang biasa dengan tempat ini. Boleh anda tolong saya?” '
              'Sekarang giliran anda — balas kepada saya dalam satu ayat bahasa Cina.';
      }
    case 'rephrase':
      switch (lang) {
        case AppLanguage.zh:
          return '换个说法：先称呼，再礼貌请求，最后确认。比如“我要这个”可以说成：'
              '“您好，麻烦您拿这个给我看看，可以吗？”';
        case AppLanguage.en:
          return 'For “Say it another way”, try greeting first, then a polite request, then a check. For example, “I want this” becomes: '
              '“Hello, could you show me this, please?”';
        case AppLanguage.ms:
          return 'Untuk “Cakap dengan cara lain”, cuba beri sapaan dahulu, kemudian permintaan sopan, dan akhir sekali pengesahan. Contohnya, “Saya mahu ini” menjadi: '
              '“Helo, boleh tunjukkan ini kepada saya?”';
      }
    case 'cheer':
      final String streakZh = s.streakDays > 0 ? '，连续学习 ${s.streakDays} 天' : '';
      final String streakEn =
          s.streakDays > 0 ? ' and a ${s.streakDays}-day streak' : '';
      final String streakMs =
          s.streakDays > 0 ? ' dan ${s.streakDays} hari berturut-turut' : '';
      switch (lang) {
        case AppLanguage.zh:
          if (s.allDailyDone) {
            return '今天 3 项打卡都完成了$streakZh。别急着加码，先挑一站文化桥轻松聊两分钟，保持开口的手感。';
          }
          return '你已经完成了 ${s.dailyDoneCount}/3 项打卡$streakZh。别急着一次全对，先打开还没完成的一项，只练 2 分钟也算向前一步。';
        case AppLanguage.en:
          if (s.allDailyDone) {
            return 'All 3 check-ins are done today$streakEn. Do not pile on more pressure; pick a two-minute Culture Bridge chat and keep your speaking warm.';
          }
          return 'You have completed ${s.dailyDoneCount}/3 check-ins$streakEn. You do not need to get everything right at once — open one unfinished task and practise for just 2 minutes.';
        case AppLanguage.ms:
          if (s.allDailyDone) {
            return 'Ketiga-tiga daftar hari ini sudah selesai$streakMs. Jangan terus menambah beban; pilih satu perbualan Jambatan Budaya dua minit untuk kekalkan kelancaran bertutur.';
          }
          return 'Anda sudah menyelesaikan ${s.dailyDoneCount}/3 daftar$streakMs. Tidak perlu betul semuanya sekali gus — buka satu tugasan yang belum selesai dan berlatih 2 minit sahaja.';
      }
  }
  return '';
}

String _nextStepText(AyouStudySnapshot s, AppLanguage lang) {
  if (s.nextNodeTitle == null || s.nextStageTitle == null) {
    return '';
  }
  final String node = s.nextNodeTitle!;
  final String stage = s.nextStageTitle!;
  final String kind = s.nextStageKind ?? '';
  switch (lang) {
    case AppLanguage.zh:
      return '下一步推荐「$node」的$kind「$stage」，约 2 分钟。';
    case AppLanguage.en:
      return 'Next: $kind “$stage” in “$node”, about 2 minutes.';
    case AppLanguage.ms:
      return 'Seterusnya: $kind “$stage” dalam “$node”, kira-kira 2 minit.';
  }
}
