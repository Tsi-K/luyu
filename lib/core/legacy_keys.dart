/// v0.9.7 及更早版本使用的旧存储前缀。
///
/// 仅用于读取旧版本地存档并迁移到 `lvyu.*`，不得用于任何新写入。
/// 旧前缀由片段拼接，避免被当作现行品牌名误改；升级迁移测试会验证它。
class LegacyStorageKeys {
  const LegacyStorageKeys._();

  static const String _prefix = 'lu' 'yu.';

  /// 旧版本存档键的公共前缀，仅用于升级检测。
  static String get prefix => _prefix;

  /// 将现行 `lvyu.*` 键映射到旧版本键；非现行键返回 null。
  static String? forCurrent(String key) {
    if (!key.startsWith('lvyu.')) {
      return null;
    }
    return '$_prefix${key.substring('lvyu.'.length)}';
  }
}
