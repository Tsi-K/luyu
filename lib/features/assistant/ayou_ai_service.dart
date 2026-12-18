import 'package:flutter/foundation.dart';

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
  });

  final String message;

  /// 本次提问之前的历史消息（旧 → 新，不含本次用户输入）。
  final List<AyouAiTurn> history;
  final AppLanguage language;

  /// 本机真实学习进度快照，供规则提示或模型提示词落地使用。
  final AyouStudySnapshot snapshot;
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
