import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/json_store.dart';
import 'academy_catalog.dart';
import 'academy_models.dart';

/// 「南洋通关 · 阿游伴学」的学习状态。
///
/// 一个控制器管完：关卡星级与解锁、连续学习、每日任务、错题与间隔复习、
/// 情景角色扮演成绩、文化桥与启蒙营进度、阿游桌宠位置。所有字段可 JSON
/// 往返，存档键 `luyu.academy.v1`；旧版交班台档案 `luyu.shifts.v1` 不动。
class AcademyController extends ChangeNotifier {
  AcademyController({
    JsonStore? store,
    DateTime Function()? clock,
  })  : _store = store ?? const PrefsJsonStore('luyu.academy.v1'),
        _clock = clock ?? DateTime.now;

  final JsonStore _store;
  final DateTime Function() _clock;

  bool _loaded = false;
  bool _disposed = false;
  Future<void> _writeChain = Future<void>.value();

  int _xp = 0;
  final Map<String, int> _stageStars = <String, int>{};
  final Map<String, String> _stageDates = <String, String>{};
  final Set<String> _studyDays = <String>{};
  String _dailyDay = '';
  final Set<String> _dailyDone = <String>{};
  final Map<String, ReviewItem> _reviews = <String, ReviewItem>{};
  int _reviewSessions = 0;
  final Map<String, int> _rolePlayBest = <String, int>{};
  final Map<String, bool> _cultureOutcomes = <String, bool>{};
  final Map<String, int> _foundationStars = <String, int>{};
  double? _mascotDx;
  double? _mascotDy;
  bool _ayouOpenHintSeen = false;

  bool get loaded => _loaded;
  DateTime get now => _clock();
  int get xp => _xp;

  static String dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  DateTime _today([DateTime? at]) {
    final DateTime n = at ?? _clock();
    return DateTime(n.year, n.month, n.day);
  }

  String get todayKey => dayKey(_today());

  // --- 关卡进度 -------------------------------------------------------------
  int starsFor(String stageId) => _stageStars[stageId] ?? 0;

  bool isStageCleared(String stageId) => starsFor(stageId) > 0;

  int starsInNode(JourneyNode node) => node.stages
      .fold<int>(0, (int sum, JourneyStage s) => sum + starsFor(s.id));

  int maxStarsInNode(JourneyNode node) => node.stages.length * 3;

  /// 通关判定只看核心关卡；0.9.3 追加的「进阶听辨 / 巩固开口」是加练，
  /// 不做解锁闸门，旧存档已通关的节点不会因为新增练习而重新锁上。
  bool isNodeCleared(JourneyNode node) => node.stages
      .where((JourneyStage s) => !s.id.contains('.extra_'))
      .every((JourneyStage s) => isStageCleared(s.id));

  int clearedCountInTrack(JourneyTrack track) => kJourneyNodes
      .where((JourneyNode n) => n.track == track && isNodeCleared(n))
      .length;

  int get totalStars =>
      _stageStars.values.fold<int>(0, (int sum, int v) => sum + v);

  List<JourneyNode> nodesInTrack(JourneyTrack track) =>
      kJourneyNodes.where((JourneyNode n) => n.track == track).toList();

  /// 同一路线的上一关清关后解锁下一关；每条线第一关默认开放。
  bool isNodeUnlocked(JourneyNode node) {
    final List<JourneyNode> line = nodesInTrack(node.track);
    final int index = line.indexWhere((JourneyNode n) => n.id == node.id);
    if (index <= 0) {
      return true;
    }
    return isNodeCleared(line[index - 1]);
  }

  /// 最近一次有练习动作的关卡/地点，用于「继续闯关」。
  JourneyNode? get recommendedNode {
    for (final JourneyTrack track in JourneyTrack.values) {
      for (final JourneyNode node in nodesInTrack(track)) {
        if (!isNodeCleared(node) && isNodeUnlocked(node)) {
          return node;
        }
      }
    }
    for (final JourneyNode node in kJourneyNodes) {
      if (isNodeCleared(node)) {
        return node;
      }
    }
    return kJourneyNodes.isEmpty ? null : kJourneyNodes.first;
  }

  /// 下一个还没拿满星的关卡。
  JourneyStage? get nextStage {
    final JourneyNode? node = recommendedNode;
    if (node == null) {
      return null;
    }
    for (final JourneyStage s in node.stages) {
      if (starsFor(s.id) == 0) {
        return s;
      }
    }
    return node.stages.isEmpty ? null : node.stages.first;
  }

  /// 记录一次关卡结果。返回本次是否刷新了最佳成绩。
  bool recordStage({
    required String stageId,
    required String nodeId,
    required JourneyStageKind kind,
    required int stars,
    DateTime? at,
  }) {
    final DateTime moment = at ?? _clock();
    final int safeStars = stars.clamp(1, 3);
    final int old = starsFor(stageId);
    final bool improved = safeStars > old;
    if (improved) {
      _stageStars[stageId] = safeStars;
      _xp += (safeStars - old) * 10;
    }
    if (old == 0) {
      _xp += 10;
    }
    _stageDates[stageId] = dayKey(moment);
    _touchDay(moment);
    switch (kind) {
      case JourneyStageKind.vocab:
        _markDaily('vocab', moment);
      case JourneyStageKind.dialogue:
      case JourneyStageKind.boss:
        _markDaily('dialogue', moment);
      case JourneyStageKind.speaking:
        _markDaily('speaking', moment);
      case JourneyStageKind.listening:
      case JourneyStageKind.sentence:
        break;
    }
    _changed();
    return improved;
  }

  // --- 连续学习 / 每日任务 --------------------------------------------------
  void _touchDay(DateTime moment) {
    if (_studyDays.add(dayKey(moment))) {
      _xp += 2;
    }
  }

  void _markDaily(String key, DateTime moment) {
    final String day = dayKey(moment);
    if (_dailyDay != day) {
      _dailyDay = day;
      _dailyDone.clear();
    }
    if (_dailyDone.add(key)) {
      _xp += 5;
    }
  }

  /// 今天的阿游每日任务：3 分钟词汇 + 1 个情景对话 + 1 次语音打卡。
  bool dailyDone(String key) {
    final String day = todayKey;
    if (_dailyDay != day) {
      return false;
    }
    return _dailyDone.contains(key);
  }

  int get dailyDoneCount =>
      <String>['vocab', 'dialogue', 'speaking'].where(dailyDone).length;

  bool get allDailyDone => dailyDoneCount == 3;

  int get streakDays {
    final DateTime today = _today();
    DateTime cursor = _studyDays.contains(dayKey(today))
        ? today
        : DateTime(today.year, today.month, today.day - 1);
    int count = 0;
    while (_studyDays.contains(dayKey(cursor))) {
      count += 1;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return count;
  }

  /// 今天是否已经完成任意一关或一次角色扮演（独立的可选「每日挑战」）。
  ///
  /// 只描述额外挑战的进度，不等同于 [allDailyDone] 的三项每日任务；
  /// 界面不得用它判断任务是否全部完成。
  bool get dailyChallengeDone {
    final String day = todayKey;
    return _stageDates.values.any((String d) => d == day) ||
        _rolePlayDay == day;
  }

  String _rolePlayDay = '';
  String get todayChallengeNodeId {
    final DateTime t = _today();
    final int dayOfYear = t.difference(DateTime(t.year)).inDays;
    return kJourneyNodes[dayOfYear % kJourneyNodes.length].id;
  }

  // --- 错题回炉 + 间隔复习 --------------------------------------------------
  List<ReviewItem> get allReviewItems {
    final List<ReviewItem> items = _reviews.values
        .where((ReviewItem i) => !i.mastered)
        .toList()
      ..sort((ReviewItem a, ReviewItem b) => a.dueAt.compareTo(b.dueAt));
    return items;
  }

  List<ReviewItem> get masteredReviewItems =>
      _reviews.values.where((ReviewItem i) => i.mastered).toList();

  List<ReviewItem> dueReviews({DateTime? at}) {
    final DateTime moment = at ?? _clock();
    return allReviewItems
        .where((ReviewItem i) => i.isDue(moment))
        .toList(growable: false);
  }

  int dueReviewCount({DateTime? at}) => dueReviews(at: at).length;

  int get masteredReviewCount => masteredReviewItems.length;

  int get reviewSessions => _reviewSessions;

  ReviewItem? reviewById(String id) => _reviews[id];

  /// 错题入库：首次 1 天后再见；同一题再次出错则重新从 1 天间隔开始。
  ReviewItem recordMistake(ReviewItem seed, {DateTime? at}) {
    final DateTime moment = at ?? _clock();
    final DateTime today = _today(moment);
    final ReviewItem? existing = _reviews[seed.id];
    final ReviewItem stored;
    if (existing == null) {
      stored = seed.copyWith(
        step: 0,
        lapses: 1,
        dueAt: DateTime(today.year, today.month, today.day + 1),
      );
    } else if (existing.mastered) {
      stored = seed.copyWith(
        step: 0,
        lapses: existing.lapses + 1,
        dueAt: DateTime(today.year, today.month, today.day + 1),
        createdAt: existing.createdAt,
      );
    } else {
      stored = seed.copyWith(
        step: 0,
        lapses: existing.lapses + 1,
        dueAt: DateTime(today.year, today.month, today.day + 1),
        createdAt: existing.createdAt,
      );
    }
    _reviews[seed.id] = stored;
    _changed();
    return stored;
  }

  /// 回炉一题。答对：1 天→3 天→7 天→掌握；答错：回到 1 天后。
  ReviewOutcome? finishReview(String id,
      {required bool correct, DateTime? at}) {
    final ReviewItem? item = _reviews[id];
    if (item == null || item.mastered) {
      return null;
    }
    final DateTime moment = at ?? _clock();
    final DateTime today = _today(moment);
    final ReviewItem next;
    if (correct) {
      final int nextStep = item.step + 1;
      final int days = item.nextIntervalDays;
      next = item.copyWith(
        step: nextStep,
        dueAt: DateTime(today.year, today.month, today.day + days),
      );
      _reviewSessions += 1;
      _xp += nextStep >= 3 ? 20 : 8;
      _touchDay(moment);
      if (item.category == ReviewCategory.vocabulary) {
        _markDaily('vocab', moment);
      }
    } else {
      next = item.copyWith(
        step: 0,
        lapses: item.lapses + 1,
        dueAt: DateTime(today.year, today.month, today.day + 1),
      );
    }
    _reviews[id] = next;
    _changed();
    return ReviewOutcome(correct: correct, item: next);
  }

  /// 错得最多的类别（按仍然活跃的错题 lapses 计）。
  ReviewCategory? get weakestCategory {
    final Map<ReviewCategory, int> weight = <ReviewCategory, int>{};
    for (final ReviewItem item in allReviewItems) {
      weight.update(item.category, (int v) => v + item.lapses,
          ifAbsent: () => item.lapses);
    }
    ReviewCategory? best;
    int max = 0;
    weight.forEach((ReviewCategory c, int v) {
      if (v > max) {
        max = v;
        best = c;
      }
    });
    return best;
  }

  /// 错题最集中的来源关卡，推荐「回炉关卡」。
  JourneyNode? get weakestNode {
    final Map<String, int> weight = <String, int>{};
    for (final ReviewItem item in allReviewItems) {
      if (item.sourceNodeId.isNotEmpty) {
        weight.update(item.sourceNodeId, (int v) => v + item.lapses,
            ifAbsent: () => item.lapses);
      }
    }
    String? bestId;
    int max = 0;
    weight.forEach((String id, int v) {
      if (v > max) {
        max = v;
        bestId = id;
      }
    });
    if (bestId == null) {
      return null;
    }
    for (final JourneyNode n in kJourneyNodes) {
      if (n.id == bestId) {
        return n;
      }
    }
    return null;
  }

  // --- 游客来了 · 情景角色扮演 ----------------------------------------------
  int rolePlayBest(String missionId) => _rolePlayBest[missionId] ?? 0;

  int get rolePlayClearedCount =>
      _rolePlayBest.values.where((int s) => s > 0).length;

  int recordRolePlay(String missionId, int score, {DateTime? at}) {
    final DateTime moment = at ?? _clock();
    final int safe = score.clamp(0, 1000);
    final int old = rolePlayBest(missionId);
    if (safe > old) {
      _rolePlayBest[missionId] = safe;
      _xp += ((safe - old) / 2).round();
    }
    _rolePlayDay = dayKey(moment);
    _touchDay(moment);
    _markDaily('dialogue', moment);
    _changed();
    return rolePlayBest(missionId);
  }

  // --- 文化桥 ---------------------------------------------------------------
  int get cultureAttempted => _cultureOutcomes.entries
      .where((MapEntry<String, bool> e) => e.value)
      .length;

  int get cultureCorrect => _cultureOutcomes.values.where((bool v) => v).length;

  bool cultureSolved(String id) => _cultureOutcomes[id] == true;

  bool cultureTried(String id) => _cultureOutcomes.containsKey(id);

  void recordCulture(String caseId, {required bool correct, DateTime? at}) {
    final DateTime moment = at ?? _clock();
    final bool first = !_cultureOutcomes.containsKey(caseId);
    if (correct) {
      _cultureOutcomes[caseId] = true;
      if (first) {
        _xp += 8;
      }
    } else if (first) {
      _cultureOutcomes[caseId] = false;
    }
    _touchDay(moment);
    _changed();
  }

  // --- 零基础启蒙营 ---------------------------------------------------------
  int foundationStars(String lessonId) => _foundationStars[lessonId] ?? 0;

  int get foundationCleared =>
      _foundationStars.values.where((int s) => s > 0).length;

  void recordFoundation(String lessonId, {int stars = 1, DateTime? at}) {
    final DateTime moment = at ?? _clock();
    final int safe = stars.clamp(1, 3);
    final int old = foundationStars(lessonId);
    if (safe > old) {
      _foundationStars[lessonId] = safe;
      _xp += (safe - old) * 8;
    }
    _touchDay(moment);
    _markDaily('vocab', moment);
    _changed();
  }

  // --- 阿游桌宠位置 ---------------------------------------------------------
  double? get mascotDx => _mascotDx;
  double? get mascotDy => _mascotDy;
  bool get ayouOpenHintSeen => _ayouOpenHintSeen;

  void saveMascotPosition(double dx, double dy) {
    _mascotDx = dx.clamp(0.0, 1.0).toDouble();
    _mascotDy = dy.clamp(0.0, 1.0).toDouble();
    _persist();
  }

  void markAyouOpenHintSeen() {
    if (_ayouOpenHintSeen) {
      return;
    }
    _ayouOpenHintSeen = true;
    _persist();
  }

  // --- 徽章 ---------------------------------------------------------------
  List<String> get earnedBadgeIds => kAcademyBadges
      .where((AcademyBadge b) => _badgeEarned(b.id))
      .map((AcademyBadge b) => b.id)
      .toList(growable: false);

  bool _badgeEarned(String id) {
    switch (id) {
      case 'first_step':
        return clearedCountInTrack(JourneyTrack.job) >= 1;
      case 'pickup_pro':
        final JourneyNode? n = nodeById('job.pickup');
        return n != null && starsInNode(n) >= n.stages.length * 2;
      case 'culture_envoy':
        return cultureCorrect >= 3;
      case 'job_line':
        return clearedCountInTrack(JourneyTrack.job) ==
            nodesInTrack(JourneyTrack.job).length;
      case 'place_line':
        return clearedCountInTrack(JourneyTrack.place) ==
            nodesInTrack(JourneyTrack.place).length;
      case 'review_star':
        return _reviewSessions >= 1;
      case 'streak_three':
        return streakDays >= 3;
      case 'daily_all':
        return allDailyDone;
      case 'roleplay_star':
        return rolePlayClearedCount >= 1;
      default:
        return false;
    }
  }

  AcademySnapshot get snapshot => AcademySnapshot(
        xp: _xp,
        streakDays: streakDays,
        clearedJobs: clearedCountInTrack(JourneyTrack.job),
        clearedPlaces: clearedCountInTrack(JourneyTrack.place),
        dueReviews: dueReviewCount(),
      );

  // --- 持久化 ---------------------------------------------------------------
  void _changed() {
    if (!_disposed) {
      notifyListeners();
    }
    _persist();
  }

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    _loaded = true;
    try {
      final String? raw = await _store.read();
      if (raw == null || raw.isEmpty) {
        return;
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      _xp = decoded['xp'] is num ? (decoded['xp'] as num).toInt() : 0;
      _intMap(decoded['stageStars']).forEach((String k, int v) {
        _stageStars[k] = v;
      });
      _stringMap(decoded['stageDates']).forEach((String k, String v) {
        _stageDates[k] = v;
      });
      _studyDays
        ..clear()
        ..addAll(_strings(decoded['studyDays']));
      _dailyDay = '${decoded['dailyDay'] ?? ''}';
      _dailyDone
        ..clear()
        ..addAll(_strings(decoded['dailyDone']));
      _reviews.clear();
      if (decoded['reviews'] is Map) {
        (decoded['reviews'] as Map<dynamic, dynamic>)
            .forEach((dynamic key, dynamic value) {
          if (value is Map) {
            final ReviewItem item = ReviewItem.fromJson(
              Map<String, dynamic>.from(value),
            );
            _reviews[item.id] = item;
          }
        });
      }
      _reviewSessions = decoded['reviewSessions'] is num
          ? (decoded['reviewSessions'] as num).toInt()
          : 0;
      _intMap(decoded['rolePlayBest']).forEach((String k, int v) {
        _rolePlayBest[k] = v;
      });
      _rolePlayDay = '${decoded['rolePlayDay'] ?? ''}';
      _cultureOutcomes.clear();
      if (decoded['cultureOutcomes'] is Map) {
        (decoded['cultureOutcomes'] as Map<dynamic, dynamic>)
            .forEach((dynamic k, dynamic v) {
          if (v is bool) {
            _cultureOutcomes['$k'] = v;
          }
        });
      }
      _intMap(decoded['foundationStars']).forEach((String k, int v) {
        _foundationStars[k] = v;
      });
      // 坐标必须成对有效：缺一边或任一边损坏时回到默认右下角，避免浮标
      // 被半条记录带到不可预期的边缘；显式成对保存的位置继续保留。
      final Object? mascotDx = decoded['mascotDx'];
      final Object? mascotDy = decoded['mascotDy'];
      if (mascotDx is num && mascotDy is num) {
        _mascotDx = mascotDx.toDouble().clamp(0.0, 1.0).toDouble();
        _mascotDy = mascotDy.toDouble().clamp(0.0, 1.0).toDouble();
      } else {
        _mascotDx = null;
        _mascotDy = null;
      }
      _ayouOpenHintSeen = decoded['ayouOpenHintSeen'] == true;
      _notifySafe();
    } catch (_) {
      // 存档损坏时从空档案开始，不影响训练。
    }
  }

  void _notifySafe() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'version': 1,
        'xp': _xp,
        'stageStars': _stageStars,
        'stageDates': _stageDates,
        'studyDays': _studyDays.toList()..sort(),
        'dailyDay': _dailyDay,
        'dailyDone': _dailyDone.toList()..sort(),
        'reviews': <String, Object?>{
          for (final MapEntry<String, ReviewItem> e in _reviews.entries)
            e.key: e.value.toJson(),
        },
        'reviewSessions': _reviewSessions,
        'rolePlayBest': _rolePlayBest,
        'rolePlayDay': _rolePlayDay,
        'cultureOutcomes': _cultureOutcomes,
        'foundationStars': _foundationStars,
        'mascotDx': _mascotDx,
        'mascotDy': _mascotDy,
        'ayouOpenHintSeen': _ayouOpenHintSeen,
      };

  void _persist() {
    final String encoded = jsonEncode(toJson());
    _writeChain = _writeChain
        .then((_) => _store.write(encoded))
        .catchError((Object _) {});
  }

  Future<void> clearAll() async {
    _xp = 0;
    _stageStars.clear();
    _stageDates.clear();
    _studyDays.clear();
    _dailyDay = '';
    _dailyDone.clear();
    _reviews.clear();
    _reviewSessions = 0;
    _rolePlayBest.clear();
    _rolePlayDay = '';
    _cultureOutcomes.clear();
    _foundationStars.clear();
    _mascotDx = null;
    _mascotDy = null;
    _ayouOpenHintSeen = false;
    _notifySafe();
    await _store.write(null);
  }

  static Map<String, int> _intMap(Object? value) {
    final Map<String, int> out = <String, int>{};
    if (value is Map) {
      value.forEach((dynamic k, dynamic v) {
        if (v is num) out['$k'] = v.toInt();
      });
    }
    return out;
  }

  static Map<String, String> _stringMap(Object? value) {
    final Map<String, String> out = <String, String>{};
    if (value is Map) {
      value.forEach((dynamic k, dynamic v) {
        if (v != null) out['$k'] = '$v';
      });
    }
    return out;
  }

  static List<String> _strings(Object? value) {
    if (value is! List) {
      return <String>[];
    }
    return value.map((dynamic e) => '$e').toList(growable: false);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
