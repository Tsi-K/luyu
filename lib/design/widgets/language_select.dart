import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../tokens.dart';
import 'app_select.dart';

/// 界面语言下拉：简体中文 / English / Bahasa Melayu。
///
/// 选中立即写入 [SettingsController.setLanguage]，界面即时切换；设置页与
/// 「我的」顶栏的语言面板共用同一个控件与同一组三语说明。
class LanguageSelect extends StatelessWidget {
  const LanguageSelect({super.key, this.onChanged});

  /// 写入设置后的额外回调（例如让底部面板选完即收起）。
  final ValueChanged<AppLanguage>? onChanged;

  static String caption(BuildContext context, AppLanguage lang) {
    switch (context.language) {
      case AppLanguage.zh:
        switch (lang) {
          case AppLanguage.zh:
            return '界面与释义默认中文';
          case AppLanguage.en:
            return '界面为英文';
          case AppLanguage.ms:
            return '界面为马来文';
        }
      case AppLanguage.en:
        switch (lang) {
          case AppLanguage.zh:
            return 'Interface and explanations in Chinese';
          case AppLanguage.en:
            return 'Interface in English';
          case AppLanguage.ms:
            return 'Interface in Malay';
        }
      case AppLanguage.ms:
        switch (lang) {
          case AppLanguage.zh:
            return 'Antara muka dan penjelasan dalam bahasa Cina';
          case AppLanguage.en:
            return 'Antara muka dalam bahasa Inggeris';
          case AppLanguage.ms:
            return 'Antara muka dalam Bahasa Melayu';
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final SettingsController settings = context.settings;
    return AppSelect<AppLanguage>(
      fieldKey: const Key('profile.language.select'),
      semanticLabel: context.t('profile.language'),
      leading: Icon(
        Icons.language_rounded,
        size: 19,
        color: p.inkSecondary,
      ),
      value: settings.language,
      options: <AppSelectOption<AppLanguage>>[
        for (final AppLanguage lang in AppLanguage.values)
          AppSelectOption<AppLanguage>(
            value: lang,
            label: lang.nativeLabel,
            caption: caption(context, lang),
            optionKey: ValueKey<String>('profile.language.option.${lang.code}'),
          ),
      ],
      onChanged: (AppLanguage lang) {
        settings.setLanguage(lang);
        onChanged?.call(lang);
      },
    );
  }
}
