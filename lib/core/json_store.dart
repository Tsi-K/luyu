import 'package:shared_preferences/shared_preferences.dart';

import 'legacy_keys.dart';

/// 一个 key 存一整段 JSON 的最小持久化接口。
///
/// 控制器只依赖这个接口：正式运行用 [PrefsJsonStore]（shared_preferences，
/// Web 是 localStorage，移动端是 SharedPreferences，Windows 是本地文件），
/// 单元测试用 [MemoryJsonStore]，不需要平台插件。
abstract class JsonStore {
  Future<String?> read();

  Future<void> write(String? json);
}

/// 现行存储键以 `lvyu.*` 写入。首次读取新键没有值时，会透明地读取 v0.9.7
/// 及更早版本的旧键并立即复制到新键；原旧键保留到下一次写入/清除时再移除，
/// 因此升级中途退出也不会丢学习记录。
class PrefsJsonStore implements JsonStore {
  const PrefsJsonStore(this.key);

  final String key;

  String? get _legacyKey => LegacyStorageKeys.forCurrent(key);

  @override
  Future<String?> read() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? current = prefs.getString(key);
      if (current != null) {
        return current;
      }
      final String? oldKey = _legacyKey;
      if (oldKey == null || !prefs.containsKey(oldKey)) {
        return null;
      }
      final String? legacy = prefs.getString(oldKey);
      if (legacy != null) {
        await prefs.setString(key, legacy);
      }
      return legacy;
    } catch (_) {
      // 插件不可用（例如 widget 测试没初始化）时按「还没有存档」处理。
      return null;
    }
  }

  @override
  Future<void> write(String? json) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? oldKey = _legacyKey;
      if (json == null) {
        await prefs.remove(key);
        if (oldKey != null) {
          await prefs.remove(oldKey);
        }
      } else {
        await prefs.setString(key, json);
        if (oldKey != null && prefs.containsKey(oldKey)) {
          await prefs.remove(oldKey);
        }
      }
    } catch (_) {
      // 存储失败不能拖垮界面，下一次状态变化会再尝试写入。
    }
  }
}

class MemoryJsonStore implements JsonStore {
  MemoryJsonStore([this._value]);

  String? _value;

  String? get value => _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String? json) async {
    _value = json;
  }
}
