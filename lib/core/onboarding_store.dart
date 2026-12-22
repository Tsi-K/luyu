import 'package:shared_preferences/shared_preferences.dart';

import 'legacy_keys.dart';

/// 「引导页是否已经看过」的持久化。
///
/// 只在第一次安装时展示 3 页价值说明 + 初始设置；之后直接进主框架。
/// 读不到（例如 Web 隐私模式禁用了 localStorage、或测试环境没有插件）时
/// 一律当作「没看过」，保证启动流程永远能走下去。
abstract interface class OnboardingStore {
  Future<bool> isDone();

  Future<void> markDone();
}

class PrefsOnboardingStore implements OnboardingStore {
  static const String _key = 'lvyu.onboarded.v1';

  @override
  Future<bool> isDone() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final bool? current = prefs.getBool(_key);
      if (current != null) {
        return current;
      }
      final String? oldKey = LegacyStorageKeys.forCurrent(_key);
      if (oldKey != null && prefs.getBool(oldKey) == true) {
        await prefs.setBool(_key, true);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> markDone() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
      final String? oldKey = LegacyStorageKeys.forCurrent(_key);
      if (oldKey != null && prefs.containsKey(oldKey)) {
        await prefs.remove(oldKey);
      }
    } catch (_) {
      // 记不住就下次再看一遍，不影响使用。
    }
  }
}
