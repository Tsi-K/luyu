import 'package:shared_preferences/shared_preferences.dart';

/// 首页首次使用指引（四步会客）的关闭状态。
///
/// 使用独立键 `lvyu.guide.home.v1.seen`，不复用旧引导页键：老用户升级后
/// 也能看到首页新导览，关闭后不再打扰；从「我的 → 关于/帮助」可重新打开。
abstract interface class HomeGuideStore {
  Future<bool> isSeen();

  Future<void> markSeen();

  Future<void> reset();
}

class PrefsHomeGuideStore implements HomeGuideStore {
  const PrefsHomeGuideStore();

  static const String key = 'lvyu.guide.home.v1.seen';

  @override
  Future<bool> isSeen() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(key) ?? false;
    } catch (_) {
      // 无存储环境（部分 widget 测试）按未看过处理，仍不阻断首页渲染。
      return false;
    }
  }

  @override
  Future<void> markSeen() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, true);
    } catch (_) {
      // 记不住就下次再出现，不影响学习。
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
