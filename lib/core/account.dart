import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'legacy_keys.dart';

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
    this.avatarId = defaultAvatarId,
    this.bio = '',
    this.customAvatar = '',
  });

  /// 内置头像预设 id（展示与校验在 profile_avatar.dart；核心层只存字符串）。
  static const String defaultAvatarId = 'compass';
  static const String customAvatarId = 'custom';

  /// 压缩后的自定义头像 JPEG 的 Base64；只保存在本机账号 JSON 中。
  static const int customAvatarMaxEncodedLength = 700 * 1024;

  final String name;
  final String city;

  /// CEFR 三级代码 A1 / A2 / B1（旧存档的 A0 在读取时并入 A1）。
  final String level;

  /// MockData.roles 中的岗位 id；旧档案没有这一项时为空。
  final String roleId;

  /// 用户挑选的内置头像图标 id；旧档案默认罗盘。
  final String avatarId;

  /// 用户从本机照片选的头像：256 px、JPEG 的 Base64；为空表示未设置。
  final String customAvatar;

  /// 个性签名，一句话介绍学习目标或工作场景；可为空。
  final String bio;
  final DateTime createdAt;

  Map<String, Object?> toJson() => <String, Object?>{
        'name': name,
        'city': city,
        'level': level,
        'roleId': roleId,
        'avatarId': avatarId,
        'customAvatar': customAvatar,
        'bio': bio,
        'createdAt': createdAt.toIso8601String(),
      };

  static LocalAccount fromJson(Map<String, Object?> json) {
    final String avatarId =
        (json['avatarId'] as String?)?.trim().isNotEmpty == true
            ? (json['avatarId'] as String).trim()
            : defaultAvatarId;
    final String customAvatar = sanitizeCustomAvatar(json['customAvatar']);
    return LocalAccount(
      name: (json['name'] as String?)?.trim() ?? '',
      city: (json['city'] as String?)?.trim() ?? '',
      level: CefrLevel.migrateStoredCode(json['level'] as String?),
      roleId: (json['roleId'] as String?)?.trim() ?? '',
      avatarId: avatarId == customAvatarId && customAvatar.isEmpty
          ? defaultAvatarId
          : avatarId,
      customAvatar: customAvatar,
      bio: (json['bio'] as String?)?.trim() ?? '',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  LocalAccount copyWith({
    String? name,
    String? city,
    String? level,
    String? roleId,
    String? avatarId,
    String? bio,
    String? customAvatar,
  }) {
    return LocalAccount(
      name: name ?? this.name,
      city: city ?? this.city,
      level: level ?? this.level,
      roleId: roleId ?? this.roleId,
      avatarId: avatarId ?? this.avatarId,
      bio: bio ?? this.bio,
      customAvatar: customAvatar ?? this.customAvatar,
      createdAt: createdAt,
    );
  }

  /// 解码失败或超出本机保存上限的旧/损坏值不参与渲染与保存。
  static String sanitizeCustomAvatar(Object? raw) {
    if (raw is! String) {
      return '';
    }
    final String value = raw.trim();
    if (value.isEmpty || value.length > customAvatarMaxEncodedLength) {
      return '';
    }
    try {
      return base64Decode(value).isEmpty ? '' : value;
    } on FormatException {
      return '';
    }
  }

  Uint8List? get customAvatarBytes {
    if (customAvatar.isEmpty) {
      return null;
    }
    try {
      final Uint8List decoded = base64Decode(customAvatar);
      return decoded.isEmpty ? null : decoded;
    } on FormatException {
      return null;
    }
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
  static const String _key = 'lvyu.account.v1';

  @override
  Future<LocalAccount?> read() async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // 测试或无存储环境：当成还没建档，不阻断启动。
      return null;
    }
    String? raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      // 从 v0.9.7 及更早的旧键一次性迁移；保留旧值直到下次写入或清除。
      final String? legacyKey = LegacyStorageKeys.forCurrent(_key);
      final String? legacy =
          legacyKey == null ? null : prefs.getString(legacyKey);
      if (legacy != null && legacy.isNotEmpty) {
        raw = legacy;
        await prefs.setString(_key, legacy);
      }
    }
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
      final String? legacyKey = LegacyStorageKeys.forCurrent(_key);
      if (legacyKey != null && prefs.containsKey(legacyKey)) {
        await prefs.remove(legacyKey);
      }
    } catch (_) {
      // 写不进去只影响下次启动是否记得，不影响本次会话。
    }
  }

  @override
  Future<void> clear() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
      final String? legacyKey = LegacyStorageKeys.forCurrent(_key);
      if (legacyKey != null) {
        await prefs.remove(legacyKey);
      }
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
    String? avatarId,
    String? bio,
    String? customAvatar,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final String nextCustomAvatar = customAvatar == null
        ? (_account?.customAvatar ?? '')
        : LocalAccount.sanitizeCustomAvatar(customAvatar);
    String nextAvatarId = avatarId == null || avatarId.trim().isEmpty
        ? (_account?.avatarId ?? LocalAccount.defaultAvatarId)
        : avatarId.trim();
    if (nextAvatarId == LocalAccount.customAvatarId &&
        nextCustomAvatar.isEmpty) {
      nextAvatarId = LocalAccount.defaultAvatarId;
    }
    _account = LocalAccount(
      name: trimmed,
      city: city.trim().isEmpty ? '吉隆坡' : city.trim(),
      level: CefrLevel.migrateStoredCode(level),
      roleId: roleId == null ? (_account?.roleId ?? '') : roleId.trim(),
      avatarId: nextAvatarId,
      customAvatar: nextCustomAvatar,
      bio: (bio ?? _account?.bio ?? '').trim(),
      createdAt: _account?.createdAt ?? DateTime.now(),
    );
    _loaded = true;
    await _store.write(_account!);
    notifyListeners();
  }

  /// 只更新头像或个性签名，不触碰姓名、岗位与等级。
  Future<void> updatePersonalization({
    String? avatarId,
    String? bio,
    String? customAvatar,
  }) async {
    final LocalAccount? current = _account;
    if (current == null) {
      return;
    }
    final String nextCustom = customAvatar == null
        ? current.customAvatar
        : LocalAccount.sanitizeCustomAvatar(customAvatar);
    String nextAvatarId = avatarId?.trim().isEmpty == true
        ? current.avatarId
        : (avatarId?.trim() ?? current.avatarId);
    if (nextAvatarId == LocalAccount.customAvatarId && nextCustom.isEmpty) {
      nextAvatarId = LocalAccount.defaultAvatarId;
    }
    final LocalAccount next = current.copyWith(
      avatarId: nextAvatarId,
      bio: bio?.trim(),
      customAvatar: nextCustom,
    );
    if (next.avatarId == current.avatarId &&
        next.bio == current.bio &&
        next.customAvatar == current.customAvatar) {
      return;
    }
    _account = next;
    _loaded = true;
    await _store.write(next);
    notifyListeners();
  }

  Future<void> clear() async {
    _account = null;
    _loaded = true;
    await _store.clear();
    notifyListeners();
  }
}
