/// 应用支持的语言。中文为默认（界面文案以中文为主），
/// 英文 / 马来文用于辅助理解，并在设置页可切换。
enum AppLanguage { zh, en, ms }

extension AppLanguageX on AppLanguage {
  /// 语言代码，用于 Locale 与素材命名
  String get code {
    switch (this) {
      case AppLanguage.zh:
        return 'zh';
      case AppLanguage.en:
        return 'en';
      case AppLanguage.ms:
        return 'ms';
    }
  }

  /// 该语言的母语自称
  String get nativeLabel {
    switch (this) {
      case AppLanguage.zh:
        return '中文';
      case AppLanguage.en:
        return 'English';
      case AppLanguage.ms:
        return 'Bahasa Melayu';
    }
  }

  /// 该语言的中文说明（给中文使用者看）
  String get zhLabel {
    switch (this) {
      case AppLanguage.zh:
        return '简体中文';
      case AppLanguage.en:
        return '英文辅助';
      case AppLanguage.ms:
        return '马来文辅助';
    }
  }

  static AppLanguage fromCode(String code) {
    switch (code) {
      case 'en':
        return AppLanguage.en;
      case 'ms':
        return AppLanguage.ms;
      default:
        return AppLanguage.zh;
    }
  }
}
