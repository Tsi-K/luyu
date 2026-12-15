import '../core/app_language.dart';
import 'content_models.dart';

/// 把内容层的三语文本按当前界面语言取出；缺译文时逐级回退到中文。
extension ContentL10nX on L10n {
  String localized(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return zh;
      case AppLanguage.en:
        return en.isNotEmpty ? en : zh;
      case AppLanguage.ms:
        if (ms.isNotEmpty) {
          return ms;
        }
        return en.isNotEmpty ? en : zh;
    }
  }
}
