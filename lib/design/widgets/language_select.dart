import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../app_density.dart';
import 'app_segmented_select.dart';

/// 界面语言分段选择：中文 / English / Bahasa Melayu。
///
/// 只有 3 个母语名称且一行通常放得下，直接平铺为紧凑分段控件；窄屏或
/// 特大字号下一行放不下时自动换成可换行的胶囊平铺，长名称（Bahasa Melayu）
/// 不截断、不溢出。选中立即写入 [SettingsController.setLanguage]，界面即时
/// 切换；设置页与「我的」顶栏的语言面板共用同一个控件。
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
    final SettingsController settings = context.settings;
    return AppSegmentedSelect<AppLanguage>(
      key: const Key('profile.language.select'),
      compact: AppDensity.isCompact(context),
      semanticLabel: context.t('profile.language'),
      value: settings.language,
      options: <AppSegmentedOption<AppLanguage>>[
        for (final AppLanguage lang in AppLanguage.values)
          AppSegmentedOption<AppLanguage>(
            value: lang,
            label: lang.nativeLabel,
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
