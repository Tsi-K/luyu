import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'proficiency.dart';

/// 本地学习档案：不注册、不上传，只存在本机的四位信息。
///
/// 旅语的定位是给马来西亚文旅从业者做职业中文练习，用户很可能在
/// 柜台后面用手机快速练十分钟——没有账号体系比有账号体系更合适。
/// 这里只收集「怎么称呼你、在哪个城市、当前中文水平」，用来做首页问候
/// 与学习建议，不涉及手机号、邮箱等可识别信息。
@immutable
class LocalAccount {
  const LocalAccount({
    required this.name,
    required this.city,
    required this.level,
    required this.createdAt,
    this.roleId = '',
  });

  final String name;
  final String city;

  /// CEFR 三级代码 A1 / A2 / B1（旧存档的 A0 在读取时并入 A1）。
  final String level;

  /// MockData.roles 中的岗位 id；旧档案没有这一项时为空。
  final String roleId;
  final DateTime createdAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'name': name,
        'city': city,
        'level': level,
        'roleId': roleId,
        'createdAt': createdAt.toIso8601String(),
      };

  static LocalAccount fromJson(Map<String, Object?> json) {
    return LocalAccount(
      name: (json['name'] as String?)?.trim() ?? '',
      city: (json['city'] as String?)?.trim() ?? '',
      level: CefrLevel.migrateStoredCode(json['level'] as String?),
      roleId: (json['roleId'] as String?)?.trim() ?? '',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  LocalAccount copyWith({
    String? name,
    String? city,
    String? level,
    String? roleId,
  }) {
    return LocalAccount(
      name: name ?? this.name,
      city: city ?? this.city,
      level: level ?? this.level,
      roleId: roleId ?? this.roleId,
      createdAt: createdAt,
    );
  }
}

/// 档案存储接口。测试注入内存实现，正式环境走 shared_preferences
/// （Web 落在 localStorage，Android/桌面落在本地偏好文件）。
abstract interface class AccountStore {
  Future<LocalAccount?> read();

  Future<void> write(LocalAccount account);

  Future<void> clear();
}

class PrefsAccountStore implements AccountStore {
  static const String _key = 'luyu.account.v1';

  @override
  Future<LocalAccount?> read() async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // 测试或无存储环境：当成还没建档，不阻断启动。
      return null;
    }
    final String? raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return LocalAccount.fromJson(decoded);
      }
    } on FormatException {
      // 存档损坏就当第一次使用处理，不阻断启动。
    }
    return null;
  }

  @override
  Future<void> write(LocalAccount account) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(account.toJson()));
    } catch (_) {
      // 写不进去只影响下次启动是否记得，不影响本次会话。
    }
  }

  @override
  Future<void> clear() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}

/// 学习档案的加载与保存。页面通过 `context.account` 读取。
class AccountController extends ChangeNotifier {
  AccountController({AccountStore? store})
      : _store = store ?? PrefsAccountStore();

  final AccountStore _store;
  LocalAccount? _account;
  bool _loaded = false;

  LocalAccount? get account => _account;
  bool get hasAccount => _account != null;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    _account = await _store.read();
    _loaded = true;
    notifyListeners();
  }

  Future<void> save({
    required String name,
    required String city,
    required String level,
    String? roleId,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _account = LocalAccount(
      name: trimmed,
      city: city.trim().isEmpty ? '吉隆坡' : city.trim(),
      level: CefrLevel.migrateStoredCode(level),
      roleId: roleId == null ? (_account?.roleId ?? '') : roleId.trim(),
      createdAt: _account?.createdAt ?? DateTime.now(),
    );
    _loaded = true;
    await _store.write(_account!);
    notifyListeners();
  }

  Future<void> clear() async {
    _account = null;
    _loaded = true;
    await _store.clear();
    notifyListeners();
  }
}
