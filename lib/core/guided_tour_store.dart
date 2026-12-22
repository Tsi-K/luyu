import 'package:shared_preferences/shared_preferences.dart';

/// 高亮带路导览是否已看过。与旧版首页内联「四步会客」卡使用不同的键：
/// 升级到 v0.9.9 的用户也能看到一次新的聚光灯导览。
abstract interface class GuidedTourStore {
  Future<bool> isSeen();

  Future<void> markSeen();

  Future<void> reset();
}

class PrefsGuidedTourStore implements GuidedTourStore {
  const PrefsGuidedTourStore();

  static const String key = 'lvyu.guide.coachmark.v1.seen';

  @override
  Future<bool> isSeen() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(key) ?? false;
    } catch (_) {
      // 无存储环境（部分 widget 测试）不阻断界面。
      return true;
    }
  }

  @override
  Future<void> markSeen() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, true);
    } catch (_) {
      // 记不住只会多看到一次导览，不影响学习。
    }
  }

  @override
  Future<void> reset() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {}
  }
}
