import 'package:flutter/material.dart';

import 'account.dart';

import '../data/mock_data.dart';
import '../data/models.dart';
import 'app_language.dart';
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
class SettingsController extends ChangeNotifier {
  SettingsController({
    AppLanguage language = AppLanguage.zh,
    ThemeMode themeMode = ThemeMode.system,
    bool showPinyin = true,
    double speechRate = 0.9,
  })  : _language = language,
        _themeMode = themeMode,
        _showPinyin = showPinyin,
        _speechRate = speechRate;

  AppLanguage _language;
  ThemeMode _themeMode;
  bool _showPinyin;
  double _speechRate;

  AppLanguage get language => _language;
  ThemeMode get themeMode => _themeMode;

  /// 内容区是否显示拼音（阅读页、跟读条共用）。
  bool get showPinyin => _showPinyin;

  /// 示范音语速（0.8 / 0.9 / 1.0），只影响浏览器语音合成。
  double get speechRate => _speechRate;

  Strings get strings => Strings(_language);

  void setShowPinyin(bool value) {
    if (_showPinyin == value) {
      return;
    }
    _showPinyin = value;
    notifyListeners();
  }

  void setSpeechRate(double value) {
    final double next = value.clamp(0.6, 1.2);
    if (_speechRate == next) {
      return;
    }
    _speechRate = next;
    notifyListeners();
  }

  String t(String key) => Strings(_language).t(key);

  void setLanguage(AppLanguage value) {
    if (_language == value) {
      return;
    }
    _language = value;
    notifyListeners();
  }

  void setThemeMode(ThemeMode value) {
    if (_themeMode == value) {
      return;
    }
    _themeMode = value;
    notifyListeners();
  }

  /// 明暗快速切换（我的页面的开关用）。
  void toggleBrightness() {
    setThemeMode(
      _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }
}

/// 学习进度：任务完成、课程完成、生词收藏、小测成绩。
class LearningController extends ChangeNotifier {
  LearningController();

  final Set<String> _doneTasks = <String>{};
  final Set<String> _doneScenes = <String>{};
  final Set<String> _savedVocab = <String>{};
  final Map<String, QuizResult> _results = <String, QuizResult>{};

  // --- 任务 -----------------------------------------------------------------
  Set<String> get doneTasks => Set<String>.unmodifiable(_doneTasks);

  bool isTaskDone(String id) => _doneTasks.contains(id);

  void toggleTask(String id) {
    if (!_doneTasks.remove(id)) {
      _doneTasks.add(id);
    }
    notifyListeners();
  }

  double get todayProgress {
    final int total = MockData.todayTasks.length;
    if (total == 0) {
      return 0;
    }
    final int done = MockData.todayTasks
        .where((TaskItem t) => _doneTasks.contains(t.id))
        .length;
    return done / total;
  }

  int get todayDoneMinutes {
    int sum = 0;
    for (final TaskItem t in MockData.todayTasks) {
      if (_doneTasks.contains(t.id)) {
        sum += t.minutes;
      }
    }
    return sum;
  }

  // --- 课程 -----------------------------------------------------------------
  bool isSceneDone(String id) => _doneScenes.contains(id);

  int get completedSceneCount => _doneScenes.length;

  double get courseProgress {
    if (MockData.scenes.isEmpty) {
      return 0;
    }
    return _doneScenes.length / MockData.scenes.length;
  }

  void markSceneDone(String id) {
    if (_doneScenes.add(id)) {
      notifyListeners();
    }
  }

  // --- 生词收藏 -------------------------------------------------------------
  bool isSaved(String vocabId) => _savedVocab.contains(vocabId);

  int get savedCount => _savedVocab.length;

  Set<String> get savedVocabIds => Set<String>.unmodifiable(_savedVocab);

  void toggleSaved(String vocabId) {
    if (!_savedVocab.remove(vocabId)) {
      _savedVocab.add(vocabId);
    }
    notifyListeners();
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
    notifyListeners();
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
    _practised.add(id);
    if (selfScore != null) {
      _selfScores[id] = selfScore;
    }
    notifyListeners();
  }

  void addRecordedSeconds(int seconds) {
    if (seconds <= 0) {
      return;
    }
    _recordedSeconds += seconds;
    notifyListeners();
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
      notifyListeners();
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
    notifyListeners();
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
  }

  /// 清空本次运行产生的全部学习痕迹（首版仅内存态）。
  void resetAll() {
    _doneTasks.clear();
    _doneScenes.clear();
    _savedVocab.clear();
    _results.clear();
    _practised.clear();
    _selfScores.clear();
    _recordedSeconds = 0;
    _doneItems.clear();
    _followReads = 0;
    _followGrades.clear();
    notifyListeners();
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

  // --- 汇总指标（进度页 / 首页） --------------------------------------------
  int get weeklyMinutes {
    int sum = 0;
    for (final int m in MockData.weeklyMinutes) {
      sum += m;
    }
    return sum + todayDoneMinutes;
  }

  int get streakDays => MockData.streakDays;

  int get totalVocabLearned => _savedVocab.length;

  int get totalVocabInCourse => MockData.vocab.length;

  int get achievedBadges {
    int count = 0;
    if (_doneScenes.isNotEmpty) {
      count += 1;
    }
    if (_results.isNotEmpty) {
      count += 1;
    }
    if (masteredRatio >= 0.8) {
      count += 1;
    }
    if (todayProgress >= 1) {
      count += 1;
    }
    return count;
  }
}

/// 依赖注入 + 变更通知。放在 MaterialApp 之上，Navigator 内的页面都能取到。
class AppScope extends InheritedNotifier<Listenable> {
  factory AppScope({
    Key? key,
    required SettingsController settings,
    required LearningController learning,
    AccountController? account,
    required Widget child,
  }) {
    // 测试里多数场景不关心账号，省略时给一个空控制器，页面不会崩。
    final AccountController resolved = account ?? AccountController();
    return AppScope._(
      key: key,
      settings: settings,
      learning: learning,
      account: resolved,
      child: child,
    );
  }

  AppScope._({
    Key? key,
    required this.settings,
    required this.learning,
    required this.account,
    required Widget child,
  }) : super(
          key: key,
          notifier: Listenable.merge(<Listenable>[settings, learning, account]),
          child: child,
        );

  final SettingsController settings;
  final LearningController learning;
  final AccountController account;

  static AppScope of(BuildContext context) {
    final AppScope? scope =
        context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 未找到：请确认 LuyuApp 包住了页面树。');
    return scope!;
  }
}

/// 页面里用 `context.t('home.greeting')`、`context.learning` 这类短写法。
extension AppScopeContext on BuildContext {
  AppScope get scope => AppScope.of(this);

  SettingsController get settings => AppScope.of(this).settings;

  LearningController get learning => AppScope.of(this).learning;

  AccountController get account => AppScope.of(this).account;

  Strings get s => AppScope.of(this).settings.strings;

  AppLanguage get language => AppScope.of(this).settings.language;

  /// 取当前语言的文案。
  String t(String key) => AppScope.of(this).settings.strings.t(key);

  /// 取当前语言的文案并做占位符替换，如 `{n}`。
  String tn(String key, Map<String, String> values) =>
      AppScope.of(this).settings.strings.tn(key, values);
}
