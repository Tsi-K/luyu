import 'package:shared_preferences/shared_preferences.dart';

/// 一个 key 存一整段 JSON 的最小持久化接口。
///
/// 控制器只依赖这个接口：正式运行用 [PrefsJsonStore]（shared_preferences，
/// Web 是 localStorage，移动端是 SharedPreferences，Windows 是本地文件），
/// 单元测试用 [MemoryJsonStore]，不需要平台插件。
abstract class JsonStore {
  Future<String?> read();

  Future<void> write(String? json);
}

class PrefsJsonStore implements JsonStore {
  const PrefsJsonStore(this.key);

  final String key;

  @override
  Future<String?> read() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } catch (_) {
      // 插件不可用（例如 widget 测试没初始化）时按「还没有存档」处理。
      return null;
    }
  }

  @override
  Future<void> write(String? json) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (json == null) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, json);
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
