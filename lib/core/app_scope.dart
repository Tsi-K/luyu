import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'account.dart';

import '../data/models.dart';
import '../design/app_fonts.dart';
import '../design/theme_presets.dart';
import '../features/academy/academy_controller.dart';
import 'answer_shuffle.dart';
import 'app_language.dart';
import 'json_store.dart';
import 'proficiency.dart';
import 'shift_controller.dart';
import 'strings.dart';

/// ============================================================================
/// 应用状态（轻量方案：ChangeNotifier + InheritedNotifier）
/// ============================================================================
/// 为什么不用 Riverpod / Bloc / Provider：
///   1. 首版状态只有「设置」和「学习进度」两块，全部是本地内存态，没有任何异步 IO；
///   2. 引进第三方状态库会让 pubspec 多出依赖、版本约束和迁移成本，
///      而本项目要求「依赖压到最少、只用稳定接口」；
///   3. InheritedNotifier 是 Flutter 框架自带能力，既能做到「状态变化 → 依赖组件重建」，
///      又不需要任何代码生成或 Provider 作用域仪式。
/// 后续接入后端 / 本地持久化时，只需在 Controller 里换成 repository 调用，
/// 组件层与页面层完全不用改。
/// ============================================================================

/// 设置：界面语言 + 主题模式。
/// 可选的正文字号倍率（小号 / 标准 / 大 / 特大）。
class AppTextScales {
  const AppTextScales._();

  static const double small = 0.9;
  static const double standard = 1.0;
  static const double large = 1.12;
  static const double xlarge = 1.25;

  static const List<double> options = <double>[
    small,
    standard,
    large,
    xlarge,
  ];

  static double clamp(double value) => value.clamp(0.9, 1.35).toDouble();
}

class SettingsController extends ChangeNotifier {
  SettingsController({
    JsonStore? store,
    AppLanguage language = AppLanguage.zh,
    ThemeMode themeMode = ThemeMode.system,
    String themePreset = AppThemePresets.defaultId,
    bool showPinyin = true,
    double speechRate = 0.9,
    double textScale = AppTextScales.standard,
    bool recognitionEnabled = true,
    String onboardingRoleId = 'guide',
    String onboardingLevel = 'A1',
    int dailyGoalMinutes = 10,
    Map<AppLanguage, String> fonts = const <AppLanguage, String>{},
  })  : _store = store,
        _language = language,
        _themeMode = themeMode,
        _themePreset = themePreset,
        _showPinyin = showPinyin,
        _speechRate = speechRate,
        _textScale = AppTextScales.clamp(textScale),
        _recognitionEnabled = recognitionEnabled,
        _onboardingRoleId = onboardingRoleId,
        _onboardingLevel = onboardingLevel,
        _dailyGoalMinutes = dailyGoalMinutes.clamp(5, 120),
        _fontIds = <AppLanguage, String>{
          for (final AppLanguage lang in AppLanguage.values)
            lang: AppFonts.normalize(lang, fonts[lang]),
        };

  final JsonStore? _store;
  Future<void> _writeChain = Future<void>.value();

  AppLanguage _language;
  ThemeMode _themeMode;
  String _themePreset;
  bool _showPinyin;
  double _speechRate;
  double _textScale;
  bool _recognitionEnabled;
  String _onboardingRoleId;
  String _onboardingLevel;
  int _dailyGoalMinutes;
  final Map<AppLanguage, String> _fontIds;

  AppLanguage get language => _language;
  ThemeMode get themeMode => _themeMode;

  /// 配色预设 id，见 [AppThemePresets]；未知值回退到默认绿松石。
  String get themePreset => _themePreset;

  /// 内容区是否显示拼音（阅读页、跟读条共用）。
  bool get showPinyin => _showPinyin;

  /// 示范音语速（0.8 / 0.9 / 1.0），只影响浏览器语音合成。
  double get speechRate => _speechRate;

  /// 全应用正文字号倍率（见 [AppTextScales]）。
  double get textScale => _textScale;

  /// 某语言当前选择的字体 id（见 [AppFonts]）。
  String fontIdFor(AppLanguage language) =>
      _fontIds[language] ?? AppFonts.systemId;

  /// 当前界面语言所选字体的字体族；null 表示跟随系统。
  String? get activeFontFamily =>
      AppFonts.familyFor(_language, fontIdFor(_language));

  /// 其他语言已选的内置字体作为缺字回退：例如英文界面里的中文句子
  /// 会用你在「中文」一栏选的字体，而不是千篇一律的系统字体。
  List<String> get activeFontFallbacks {
    final List<String> families = <String>[];
    for (final AppLanguage lang in AppLanguage.values) {
      if (lang == _language) {
        continue;
      }
      final String? family = AppFonts.familyFor(lang, fontIdFor(lang));
      if (family != null && !families.contains(family)) {
        families.add(family);
      }
    }
    return families;
  }

  /// 是否尝试把口头回答识别成文字（用于回显，以及口语 / 讲解 / 跟读的
  /// 内容对齐、要点与读音参考分；关闭后仍可录音回放，但本次不出分）。
  bool get recognitionEnabled => _recognitionEnabled;

  /// 引导页选择的岗位、自评水平与每日目标；未重新设置时保持不变。
  String get onboardingRoleId => _onboardingRoleId;
  String get onboardingLevel => _onboardingLevel;
  int get dailyGoalMinutes => _dailyGoalMinutes;

  Strings get strings => Strings(_language);

  /// 从本地存档读回设置；没有存档或损坏时保持默认值。
  Future<void> load() async {
    final JsonStore? store = _store;
    if (store == null) {
      return;
    }
    final String? raw = await store.read();
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      final String code = decoded['language'] as String? ?? _language.code;
      final String modeName =
          decoded['themeMode'] as String? ?? _themeMode.name;
      _language = AppLanguageX.fromCode(code);
      _themeMode = ThemeMode.values.firstWhere(
        (ThemeMode m) => m.name == modeName,
        orElse: () => ThemeMode.system,
      );
      _themePreset = AppThemePresets.byId(
        decoded['themePreset'] as String? ?? _themePreset,
      ).id;
      _showPinyin = decoded['showPinyin'] as bool? ?? _showPinyin;
      final Object? rate = decoded['speechRate'];
      if (rate is num) {
        _speechRate = rate.toDouble().clamp(0.6, 1.2);
      }
      final Object? scale = decoded['textScale'];
      if (scale is num) {
        _textScale = AppTextScales.clamp(scale.toDouble());
      }
      final Object? recognition = decoded['recognitionEnabled'];
      if (recognition is bool) {
        _recognitionEnabled = recognition;
      }
      final String role = decoded['onboardingRoleId'] as String? ?? '';
      if (role.isNotEmpty) {
        _onboardingRoleId = role;
      }
      final String level = decoded['onboardingLevel'] as String? ?? '';
      if (level.isNotEmpty) {
        _onboardingLevel = CefrLevel.migrateStoredCode(level);
      }
      final Object? goal = decoded['dailyGoalMinutes'];
      if (goal is num) {
        _dailyGoalMinutes = goal.toInt().clamp(5, 120);
      }
      final Object? fonts = decoded['fonts'];
      if (fonts is Map) {
        for (final AppLanguage lang in AppLanguage.values) {
          final Object? value = fonts[lang.code];
          if (value is String) {
            _fontIds[lang] = AppFonts.normalize(lang, value);
          }
        }
      }
      notifyListeners();
    } catch (_) {
      // 存档损坏就忽略，别让启动失败。
    }
  }

  void _persist() {
    final JsonStore? store = _store;
    if (store == null) {
      return;
    }
    final String encoded = jsonEncode(<String, Object>{
      'language': _language.code,
      'themeMode': _themeMode.name,
      'themePreset': _themePreset,
      'showPinyin': _showPinyin,
      'speechRate': _speechRate,
      'textScale': _textScale,
      'recognitionEnabled': _recognitionEnabled,
      'onboardingRoleId': _onboardingRoleId,
      'onboardingLevel': _onboardingLevel,
      'dailyGoalMinutes': _dailyGoalMinutes,
      'fonts': <String, String>{
        for (final AppLanguage lang in AppLanguage.values)
          lang.code: fontIdFor(lang),
      },
    });
    _writeChain =
        _writeChain.then((_) => store.write(encoded)).catchError((Object _) {});
  }

  void setShowPinyin(bool value) {
    if (_showPinyin == value) {
      return;
    }
    _showPinyin = value;
    notifyListeners();
    _persist();
  }

  void setSpeechRate(double value) {
    final double next = value.clamp(0.6, 1.2);
    if (_speechRate == next) {
      return;
    }
    _speechRate = next;
    notifyListeners();
    _persist();
  }

  /// 调整每日学习目标（5–120 分钟），与档案引导使用同一持久化字段。
  void setDailyGoalMinutes(int value) {
    final int next = value.clamp(5, 120);
    if (next == _dailyGoalMinutes) {
      return;
    }
    _dailyGoalMinutes = next;
    notifyListeners();
    _persist();
  }

  void setTextScale(double value) {
    final double next = AppTextScales.clamp(value);
    if (_textScale == next) {
      return;
    }
    _textScale = next;
    notifyListeners();
    _persist();
  }

  void setRecognitionEnabled(bool value) {
    if (_recognitionEnabled == value) {
      return;
    }
    _recognitionEnabled = value;
    notifyListeners();
    _persist();
  }

  /// 为单个语言切换字体；未知 id 回退到系统默认并立即全局生效。
  void setFont(AppLanguage language, String id) {
    final String next = AppFonts.normalize(language, id);
    if (fontIdFor(language) == next) {
      return;
    }
    _fontIds[language] = next;
    notifyListeners();
    _persist();
  }

  /// 引导页结束时的三项初始设置，和其余偏好一起存在本地。
  void saveOnboardingProfile({
    required String roleId,
    required String level,
    required int goalMinutes,
  }) {
    final String role = roleId.trim().isEmpty ? 'guide' : roleId.trim();
    final String safeLevel = CefrLevel.codes.contains(level) ? level : 'A1';
    final int goal = goalMinutes.clamp(5, 120);
    if (role == _onboardingRoleId &&
        safeLevel == _onboardingLevel &&
        goal == _dailyGoalMinutes) {
      return;
    }
    _onboardingRoleId = role;
    _onboardingLevel = safeLevel;
    _dailyGoalMinutes = goal;
    notifyListeners();
    _persist();
  }

  String t(String key) => Strings(_language).t(key);

  void setLanguage(AppLanguage value) {
    if (_language == value) {
      return;
    }
    _language = value;
    notifyListeners();
    _persist();
  }

  void setThemeMode(ThemeMode value) {
    if (_themeMode == value) {
      return;
    }
    _themeMode = value;
    notifyListeners();
    _persist();
  }

  /// 切换整套配色预设（亮 / 暗各自使用预设的对应色板）。
  void setThemePreset(String id) {
    final String next = AppThemePresets.byId(id).id;
    if (_themePreset == next) {
      return;
    }
    _themePreset = next;
    notifyListeners();
    _persist();
  }

  /// 明暗快速切换（我的页面的开关用）。
  void toggleBrightness() {
    setThemeMode(
      _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }
}

/// 生词在生词本里的状态。
///
/// * [uncollected]：未收藏，不在生词本或任何学习队列里。
/// * [learning]：已收藏、尚未掌握，进入待学队列，到期后进入复习队列。
/// * [mastered]：已收藏且已掌握，留在生词本里回看，但退出待学/到期队列。
enum VocabStatus { uncollected, learning, mastered }

/// 学习进度：任务完成、课程完成、生词收藏、小测成绩。
class LearningController extends ChangeNotifier {
  LearningController({JsonStore? store}) : _store = store;

  final JsonStore? _store;
  Future<void> _writeChain = Future<void>.value();

  final Set<String> _doneTasks = <String>{};
  final Set<String> _doneScenes = <String>{};
  final Set<String> _savedVocab = <String>{};
  final Map<String, int> _vocabBox = <String, int>{};
  final Map<String, DateTime> _vocabDue = <String, DateTime>{};
  final Map<String, QuizResult> _results = <String, QuizResult>{};

  /// 每个自然日（本地时区 `yyyy-MM-dd`）的学习分钟数与学习动作数。
  ///
  /// 首页连续天数、本周/近七日时长与进度页柱状图都从这两张表算出，
  /// 全部来自真实学习动作（打开内容、跟读、练习、复习生词…），并随存档落盘。
  final Map<String, int> _dailyMinutes = <String, int>{};
  final Map<String, int> _dailyActions = <String, int>{};

  static String _dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  /// 记一次学习动作；[minutes] 为这次动作折算的练习时长（至少 1 分钟计）。
  void _recordActivity({int minutes = 1}) {
    final String key = _dayKey(DateTime.now());
    _dailyActions.update(key, (int v) => v + 1, ifAbsent: () => 1);
    final int m = minutes < 1 ? 1 : minutes;
    _dailyMinutes.update(key, (int v) => v + m, ifAbsent: () => m);
  }

  // --- 任务 -----------------------------------------------------------------
  Set<String> get doneTasks => Set<String>.unmodifiable(_doneTasks);

  bool isTaskDone(String id) => _doneTasks.contains(id);

  void toggleTask(String id) {
    if (!_doneTasks.remove(id)) {
      _doneTasks.add(id);
    }
    notifyListeners();
    _persist();
  }

  // --- 课程 -----------------------------------------------------------------
  bool isSceneDone(String id) => _doneScenes.contains(id);

  int get completedSceneCount => _doneScenes.length;

  void markSceneDone(String id) {
    if (_doneScenes.add(id)) {
      _recordActivity(minutes: 2);
      notifyListeners();
      _persist();
    }
  }

  // --- 生词收藏与学习状态 ---------------------------------------------------
  //
  // 规则（唯一写入口）：
  //   * 未收藏（uncollected）：不在生词本里，没有到期日。浏览词库时点
  //     「认识了」只翻到下一张，不写入任何状态；点「还不熟，加入生词本」
  //     或「收藏」才真正收录。
  //   * 学习中（learning）：已收藏且熟练度 0–3 级，有到期日；到期日不晚于
  //     今天的进入「今日到期/复习队列」，全部学习中词按等级从低到高进入
  //     「从头学词」队列。新收录的词为 0 级、当天到期。
  //   * 已掌握（mastered）：熟练度达到 4 级，仍留在收藏里可回看，但退出
  //     待学/到期队列，不再被安排复习；只有用户主动点「还不熟」才退回
  //     0 级重新学习。
  //   * 任何自评都不会把未收藏的词自动塞进生词本；移出生词本会同时清掉
  //     该词的学习进度，重新收藏时从头开始。
  bool isSaved(String vocabId) => _savedVocab.contains(vocabId);

  int get savedCount => _savedVocab.length;

  Set<String> get savedVocabIds => Set<String>.unmodifiable(_savedVocab);

  /// 生词当前状态：未收藏 / 学习中 / 已掌握。
  VocabStatus vocabStatus(String vocabId) {
    if (!_savedVocab.contains(vocabId)) {
      return VocabStatus.uncollected;
    }
    return boxFor(vocabId) >= _masteredBox
        ? VocabStatus.mastered
        : VocabStatus.learning;
  }

  bool isVocabMastered(String vocabId) =>
      vocabStatus(vocabId) == VocabStatus.mastered;

  /// 主动收藏 / 取消收藏。收藏时新词从 0 级开始、当天到期；
  /// 取消收藏会清掉该词的熟练度与到期日。
  void toggleSaved(String vocabId) {
    if (_savedVocab.remove(vocabId)) {
      _vocabBox.remove(vocabId);
      _vocabDue.remove(vocabId);
      notifyListeners();
      _persist();
      return;
    }
    _collectVocab(vocabId);
  }

  /// 幂等收录（收录词语面板、卡片上的「收藏」/「还不熟」用）。
  /// 新词当天到期，进入学习中队列；已收藏的词不会重置进度。
  void saveVocab(String vocabId) {
    if (_savedVocab.contains(vocabId)) {
      return;
    }
    _collectVocab(vocabId);
  }

  void _collectVocab(String vocabId) {
    _savedVocab.add(vocabId);
    _vocabBox[vocabId] = 0;
    _vocabDue[vocabId] = _today;
    _recordActivity();
    notifyListeners();
    _persist();
  }

  // --- 生词间隔重复（SRS） ---------------------------------------------------
  /// 熟练度等级 0–5，对应复习间隔 0/1/2/4/7/15/30 天；0 级为「今天要复习」。
  static const List<int> _reviewIntervals = <int>[0, 1, 2, 4, 7, 15, 30];

  /// 达到 4 级即视为已掌握，退出待学与到期队列。
  static const int _masteredBox = 4;
  static const int _maxVocabBox = 5;

  static DateTime get _today {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  int boxFor(String vocabId) => _vocabBox[vocabId] ?? 0;

  DateTime? dueFor(String vocabId) => _vocabDue[vocabId];

  bool isDue(String vocabId) {
    if (vocabStatus(vocabId) != VocabStatus.learning) {
      return false;
    }
    final DateTime? due = _vocabDue[vocabId];
    if (due == null) {
      return false;
    }
    return !due.isAfter(_today);
  }

  int _compareLearningVocab(String a, String b) {
    final int byBox = boxFor(a).compareTo(boxFor(b));
    if (byBox != 0) {
      return byBox;
    }
    final DateTime? da = _vocabDue[a];
    final DateTime? db = _vocabDue[b];
    if (da != null && db != null) {
      final int byDue = da.compareTo(db);
      if (byDue != 0) {
        return byDue;
      }
    } else if (da != null) {
      return -1;
    } else if (db != null) {
      return 1;
    }
    return a.compareTo(b);
  }

  /// 今天该复习的生词（已收藏、未掌握且到期），按熟练度低者优先。
  List<String> get dueVocabIds {
    final List<String> ids =
        _savedVocab.where(isDue).toList(growable: false);
    ids.sort(_compareLearningVocab);
    return ids;
  }

  int get dueVocabCount => _savedVocab.where(isDue).length;

  /// 待学词：已收藏但还没掌握的词，按等级 / 到期日从急到缓排序。
  List<String> get learningVocabIds {
    final List<String> ids = _savedVocab
        .where((String id) => vocabStatus(id) == VocabStatus.learning)
        .toList(growable: false);
    ids.sort(_compareLearningVocab);
    return ids;
  }

  int get learningVocabCount =>
      _savedVocab.where((String id) => !isVocabMastered(id)).length;

  /// 「从头开始学习生词」的完整队列：先过全部待学词，再回看已掌握词。
  /// 空词库返回空列表，页面据此引导先收词，不空跑。
  List<String> get studyVocabIds {
    final List<String> learning = learningVocabIds;
    final List<String> mastered = _savedVocab
        .where((String id) => vocabStatus(id) == VocabStatus.mastered)
        .toList()
      ..sort();
    return <String>[...learning, ...mastered];
  }

  int get masteredVocabCount =>
      _savedVocab.where((String id) => boxFor(id) >= _masteredBox).length;

  /// 只对已收藏的词生效：未收藏的词不会被自动加入生词本。
  ///
  /// 记住了：学习中词熟练度 +1，间隔拉长；升到 4 级即掌握并退出待学/到期
  /// 队列。没记住：退回 0 级、当天重新到期。已掌握的词再点「认识了」只记
  /// 一次学习动作、维持已掌握；点「还不熟」才退回 0 级重新学习。
  void reviewVocab(String vocabId, {required bool known}) {
    if (!_savedVocab.contains(vocabId)) {
      return;
    }
    final int box = boxFor(vocabId);
    final bool mastered = box >= _masteredBox;
    if (!known) {
      _vocabBox[vocabId] = 0;
      _vocabDue[vocabId] = _today;
    } else if (!mastered) {
      final int next = (box + 1).clamp(0, _maxVocabBox).toInt();
      _vocabBox[vocabId] = next;
      if (next >= _masteredBox) {
        _vocabDue.remove(vocabId);
      } else {
        _vocabDue[vocabId] =
            _today.add(Duration(days: _reviewIntervals[next]));
      }
    }
    _recordActivity();
    notifyListeners();
    _persist();
  }

  /// 旧存档迁移：丢掉不在收藏里的进度；已收藏但缺进度（旧版 toggleSaved）
  /// 的词按 0 级、今天到期处理；已掌握的词不排期。
  void _normalizeVocabState() {
    _vocabBox.removeWhere((String id, int _) => !_savedVocab.contains(id));
    _vocabDue.removeWhere((String id, DateTime _) => !_savedVocab.contains(id));
    for (final String id in _savedVocab) {
      final int box = (_vocabBox[id] ?? 0).clamp(0, _maxVocabBox).toInt();
      _vocabBox[id] = box;
      if (box >= _masteredBox) {
        _vocabDue.remove(id);
      } else {
        _vocabDue[id] ??= _today;
      }
    }
  }

  // --- 小测 -----------------------------------------------------------------
  QuizResult? resultFor(String sceneId) => _results[sceneId];

  List<QuizResult> get results => _results.values.toList(growable: false);

  /// 保留同一课的最好成绩。
  void recordResult(QuizResult result) {
    final QuizResult? previous = _results[result.sceneId];
    if (previous == null || result.ratio >= previous.ratio) {
      _results[result.sceneId] = result;
    }
    _recordActivity(minutes: 2);
    notifyListeners();
    _persist();
  }

  // --- 口语练习 -------------------------------------------------------------
  final Set<String> _practised = <String>{};
  final Map<String, int> _selfScores = <String, int>{};
  int _recordedSeconds = 0;

  /// 练过的口语任务 id（qa.001 / gp.klcc / itin.a 混存）。
  int get practisedCount => _practised.length;

  bool isPractised(String id) => _practised.contains(id);

  /// 累计录音秒数（本次会话内存态，刷新即清零）。
  int get recordedSeconds => _recordedSeconds;

  int? selfScoreFor(String id) => _selfScores[id];

  /// 已打分的任务平均自评分（0–6，无评分时返回 null）。
  double? get averageSelfScore {
    if (_selfScores.isEmpty) {
      return null;
    }
    final int total =
        _selfScores.values.fold<int>(0, (int sum, int v) => sum + v);
    return total / _selfScores.length;
  }

  void markPractised(String id, {int? selfScore}) {
    if (_practised.add(id)) {
      _recordActivity(minutes: 2);
    }
    if (selfScore != null) {
      _selfScores[id] = selfScore;
    }
    notifyListeners();
    _persist();
  }

  void addRecordedSeconds(int seconds) {
    if (seconds <= 0) {
      return;
    }
    _recordedSeconds += seconds;
    notifyListeners();
    _persist();
  }

  // --- 板块完成度 -----------------------------------------------------------
  final Set<String> _doneItems = <String>{};

  /// 打开过详情页的内容 id（exp.* / gd.* / dlg.* / qa.* / gp.* / itin.*）。
  Set<String> get doneItems => Set<String>.unmodifiable(_doneItems);

  bool isItemDone(String id) => _doneItems.contains(id);

  /// 某一前缀下「看过」的条数，进度页按板块统计用。
  int doneItemsUnder(String prefix) =>
      _doneItems.where((String id) => id.startsWith(prefix)).length;

  void markItemDone(String id) {
    if (_doneItems.add(id)) {
      _recordActivity();
      notifyListeners();
      _persist();
    }
  }

  // --- 跟读 -----------------------------------------------------------------
  int _followReads = 0;
  final Map<int, int> _followGrades = <int, int>{};

  int get followReadCount => _followReads;

  /// 2 = 很流利，1 = 一般，0 = 再来一次。
  int followGradeCount(int grade) => _followGrades[grade] ?? 0;

  final Map<String, int> _bestScores = <String, int>{};

  /// 某句跟读的最高分（本机内存记录；只用来给已完成句打个标记）。
  int? bestScoreFor(String mediaId) => _bestScores[mediaId];

  void recordFollowScore(String mediaId, int score) {
    final int best = _bestScores[mediaId] ?? 0;
    if (score > best) {
      _bestScores[mediaId] = score;
      notifyListeners();
      _persist();
    }
  }

  void recordFollowRead({int seconds = 0, int? grade}) {
    _followReads += 1;
    if (seconds > 0) {
      _recordedSeconds += seconds;
    }
    if (grade != null) {
      _followGrades.update(grade, (int v) => v + 1, ifAbsent: () => 1);
    }
    // 跟读按实际录音时长折算分钟；最少记 1 分钟，跟读太短也不至于漏记。
    final int minutes = seconds > 0 ? (seconds + 59) ~/ 60 : 1;
    _recordActivity(minutes: minutes.clamp(1, 60));
    notifyListeners();
    _persist();
  }

  /// 只清录音与口语痕迹，保留内容阅读进度（设置页「清除我的录音」）。
  void clearRecordings() {
    _recordedSeconds = 0;
    _followReads = 0;
    _followGrades.clear();
    _bestScores.clear();
    _practised.clear();
    _selfScores.clear();
    notifyListeners();
    _persist();
  }

  /// 清空全部学习痕迹（同时清掉本地存档里的内容）。
  void resetAll() {
    _doneTasks.clear();
    _doneScenes.clear();
    _savedVocab.clear();
    _vocabBox.clear();
    _vocabDue.clear();
    _results.clear();
    _practised.clear();
    _selfScores.clear();
    _recordedSeconds = 0;
    _doneItems.clear();
    _followReads = 0;
    _followGrades.clear();
    _bestScores.clear();
    _dailyMinutes.clear();
    _dailyActions.clear();
    notifyListeners();
    _persist();
  }

  // --- 本地存档 -------------------------------------------------------------
  Map<String, Object?> toJson() => <String, Object?>{
        'doneTasks': _doneTasks.toList()..sort(),
        'doneScenes': _doneScenes.toList()..sort(),
        'savedVocab': _savedVocab.toList()..sort(),
        'vocabBox': _vocabBox,
        'vocabDue': <String, String>{
          for (final MapEntry<String, DateTime> e in _vocabDue.entries)
            e.key: e.value.toIso8601String(),
        },
        'results': <String, Object?>{
          for (final MapEntry<String, QuizResult> e in _results.entries)
            e.key: <String, Object?>{
              'sceneId': e.value.sceneId,
              'correct': e.value.correct,
              'total': e.value.total,
              'at': e.value.at.toIso8601String(),
            },
        },
        'practised': _practised.toList()..sort(),
        'selfScores': _selfScores,
        'recordedSeconds': _recordedSeconds,
        'doneItems': _doneItems.toList()..sort(),
        'followReads': _followReads,
        'followGrades': <String, int>{
          for (final MapEntry<int, int> e in _followGrades.entries)
            '${e.key}': e.value,
        },
        'bestScores': _bestScores,
        'dailyMinutes': _dailyMinutes,
        'dailyActions': _dailyActions,
      };

  /// 从本地存档恢复学习记录；字段缺失按空处理，存档损坏时保持内存现状。
  Future<void> load() async {
    final JsonStore? store = _store;
    if (store == null) {
      return;
    }
    final String? raw = await store.read();
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      final Map<String, dynamic> map = decoded;
      _doneTasks
        ..clear()
        ..addAll(_stringList(map['doneTasks']));
      _doneScenes
        ..clear()
        ..addAll(_stringList(map['doneScenes']));
      _savedVocab
        ..clear()
        ..addAll(_stringList(map['savedVocab']));
      _vocabBox
        ..clear()
        ..addAll(_intMap(map['vocabBox']));
      _vocabDue.clear();
      final Object? due = map['vocabDue'];
      if (due is Map) {
        for (final MapEntry<dynamic, dynamic> e in due.entries) {
          final DateTime? at = DateTime.tryParse('${e.value}');
          if (at != null) {
            _vocabDue['${e.key}'] = at;
          }
        }
      }
      _normalizeVocabState();
      _doneItems
        ..clear()
        ..addAll(_stringList(map['doneItems']));
      _practised
        ..clear()
        ..addAll(_stringList(map['practised']));
      _selfScores
        ..clear()
        ..addAll(_intMap(map['selfScores']));
      _bestScores
        ..clear()
        ..addAll(_intMap(map['bestScores']));
      _followGrades.clear();
      final Object? grades = map['followGrades'];
      if (grades is Map) {
        for (final MapEntry<dynamic, dynamic> e in grades.entries) {
          final int? key = int.tryParse('${e.key}');
          final Object? value = e.value;
          if (key != null && value is num) {
            _followGrades[key] = value.toInt();
          }
        }
      }
      _results.clear();
      final Object? results = map['results'];
      if (results is Map) {
        for (final MapEntry<dynamic, dynamic> e in results.entries) {
          final Object? value = e.value;
          if (value is Map) {
            final String sceneId = value['sceneId'] as String? ?? '${e.key}';
            final Object? correct = value['correct'];
            final Object? total = value['total'];
            _results[sceneId] = QuizResult(
              sceneId: sceneId,
              correct: correct is num ? correct.toInt() : 0,
              total: total is num ? total.toInt() : 0,
              at: DateTime.tryParse('${value['at'] ?? ''}') ??
                  DateTime.fromMillisecondsSinceEpoch(0),
            );
          }
        }
      }
      final Object? seconds = map['recordedSeconds'];
      _recordedSeconds = seconds is num ? seconds.toInt() : 0;
      final Object? reads = map['followReads'];
      _followReads = reads is num ? reads.toInt() : 0;
      _dailyMinutes
        ..clear()
        ..addAll(_intMap(map['dailyMinutes']));
      _dailyActions
        ..clear()
        ..addAll(_intMap(map['dailyActions']));
      notifyListeners();
    } catch (_) {
      // 存档损坏就忽略，别让启动失败。
    }
  }

  void _persist() {
    final JsonStore? store = _store;
    if (store == null) {
      return;
    }
    final String encoded = jsonEncode(toJson());
    _writeChain =
        _writeChain.then((_) => store.write(encoded)).catchError((Object _) {});
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) {
      return <String>[];
    }
    return value.map((dynamic e) => '$e').toList(growable: false);
  }

  static Map<String, int> _intMap(Object? value) {
    final Map<String, int> result = <String, int>{};
    if (value is Map) {
      for (final MapEntry<dynamic, dynamic> e in value.entries) {
        final Object? v = e.value;
        if (v is num) {
          result['${e.key}'] = v.toInt();
        }
      }
    }
    return result;
  }

  double get masteredRatio {
    if (_results.isEmpty) {
      return 0;
    }
    double sum = 0;
    for (final QuizResult r in _results.values) {
      sum += r.ratio;
    }
    return sum / _results.length;
  }

  // --- 每日学习记录（首页 / 进度页的真实数据） -------------------------------
  /// 今日学习分钟数（由真实动作折算，不是示例数据）。
  int get todayMinutes => _dailyMinutes[_dayKey(DateTime.now())] ?? 0;

  /// 今日学习动作数（打开内容、跟读、练习、复习生词都会记一次）。
  int get todayActions => _dailyActions[_dayKey(DateTime.now())] ?? 0;

  /// 累计学习分钟（全部历史）。
  int get totalMinutes =>
      _dailyMinutes.values.fold<int>(0, (int sum, int v) => sum + v);

  /// 连续学习天数：从今天（或今天还没学时的昨天）往前数连续有记录的日子。
  int get streakDays {
    DateTime day = _today;
    if ((_dailyMinutes[_dayKey(day)] ?? 0) <= 0) {
      day = DateTime(day.year, day.month, day.day - 1);
    }
    int streak = 0;
    while ((_dailyMinutes[_dayKey(day)] ?? 0) > 0) {
      streak += 1;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }

  /// 近七日学习分钟数（最早 → 今天，共 7 项）。
  List<int> get lastSevenDayMinutes {
    final DateTime today = _today;
    return <int>[
      for (int i = 6; i >= 0; i--)
        _dailyMinutes[_dayKey(
              DateTime(today.year, today.month, today.day - i),
            )] ??
            0,
    ];
  }

  int get weeklyMinutes =>
      lastSevenDayMinutes.fold<int>(0, (int sum, int v) => sum + v);

  int get totalVocabLearned => _savedVocab.length;
}

/// 依赖注入 + 变更通知。放在 MaterialApp 之上，Navigator 内的页面都能取到。
class AppScope extends InheritedNotifier<Listenable> {
  factory AppScope({
    Key? key,
    required SettingsController settings,
    required LearningController learning,
    AccountController? account,
    ShiftController? shifts,
    AcademyController? academy,
    AnswerShuffler? answerShuffler,
    required Widget child,
  }) {
    // 测试里多数场景不关心账号，省略时给一个空控制器，页面不会崩。
    final AccountController resolved = account ?? AccountController();
    final ShiftController resolvedShifts = shifts ?? ShiftController();
    final AcademyController resolvedAcademy = academy ?? AcademyController();
    final AnswerShuffler resolvedShuffler = answerShuffler ?? AnswerShuffler();
    return AppScope._(
      key: key,
      settings: settings,
      learning: learning,
      account: resolved,
      shifts: resolvedShifts,
      academy: resolvedAcademy,
      answerShuffler: resolvedShuffler,
      child: child,
    );
  }

  AppScope._({
    Key? key,
    required this.settings,
    required this.learning,
    required this.account,
    required this.shifts,
    required this.academy,
    required this.answerShuffler,
    required Widget child,
  }) : super(
          key: key,
          notifier: Listenable.merge(<Listenable>[
            settings,
            learning,
            account,
            shifts,
            academy,
          ]),
          child: child,
        );

  final SettingsController settings;
  final LearningController learning;
  final AccountController account;
  final ShiftController shifts;
  final AcademyController academy;
  final AnswerShuffler answerShuffler;

  static AppScope of(BuildContext context) {
    final AppScope? scope =
        context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 未找到：请确认 LvyuApp 包住了页面树。');
    return scope!;
  }
}

/// 页面里用 `context.t('home.greeting')`、`context.learning` 这类短写法。
extension AppScopeContext on BuildContext {
  AppScope get scope => AppScope.of(this);

  SettingsController get settings => AppScope.of(this).settings;

  LearningController get learning => AppScope.of(this).learning;

  AccountController get account => AppScope.of(this).account;

  ShiftController get shifts => AppScope.of(this).shifts;

  AcademyController get academy => AppScope.of(this).academy;

  AnswerShuffler get answerShuffler => AppScope.of(this).answerShuffler;

  Strings get s => AppScope.of(this).settings.strings;

  AppLanguage get language => AppScope.of(this).settings.language;

  /// 取当前语言的文案。
  String t(String key) => AppScope.of(this).settings.strings.t(key);

  /// 取当前语言的文案并做占位符替换，如 `{n}`。
  String tn(String key, Map<String, String> values) =>
      AppScope.of(this).settings.strings.tn(key, values);

  /// 就地三语提示：只用于界面提示 / 操作文案；中文学习内容不要走这里。
  String localized(String zh, String en, String ms) {
    switch (language) {
      case AppLanguage.zh:
        return zh;
      case AppLanguage.en:
        return en;
      case AppLanguage.ms:
        return ms;
    }
  }
}
