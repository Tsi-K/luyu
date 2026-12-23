import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/font_picker.dart';
import '../../design/widgets/language_select.dart';
import '../../design/widgets/text_scale_picker.dart';
import '../../design/widgets/theme_mode_picker.dart';
import '../../design/widgets/theme_preset_picker.dart';
import 'settings_blocks.dart';

/// 设置 → 学习与外观：界面语言、明暗与配色、正文字号、分语言字体、拼音。
///
/// 这里集中所有「看与读」的偏好；控件按设置性质选择：语言 3 项、明暗 3 项、
/// 字号 4 项、字体各 3 项用分段 / 自适应平铺，8 套主题用下拉。
class SettingsLearningPage extends StatelessWidget {
  const SettingsLearningPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final EdgeInsets cardPadding = EdgeInsets.all(density.cardPaddingTight);
    final SettingsController settings = context.settings;
    return SettingsSubpageScaffold(
      pageKey: const ValueKey<String>('settings.page.learning'),
      title: context.localized(
        '学习与外观',
        'Learning & appearance',
        'Pembelajaran & penampilan',
      ),
      subtitle: context.localized(
        '语言、明暗、配色、字号、字体与拼音',
        'Language, light/dark, colours, text size, fonts and pinyin',
        'Bahasa, cerah/gelap, warna, saiz teks, fon dan pinyin',
      ),
      children: <Widget>[
        SettingsGroupLabel(
          context.localized('语言', 'Language', 'Bahasa'),
        ),
        AppCard(
          padding: cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                context.t('profile.language'),
                style: context.tt.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                context.t('profile.languageHint'),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              const LanguageSelect(),
            ],
          ),
        ),
        SizedBox(height: density.blockGap),
        SettingsGroupLabel(
          context.localized('外观与配色', 'Theme & colours', 'Tema & warna'),
        ),
        AppCard(
          padding: cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                context.t('profile.quick.appearanceMode'),
                style: context.tt.titleSmall,
              ),
              const SizedBox(height: AppSpace.sm),
              const ThemeModePicker(),
              const SizedBox(height: AppSpace.md),
              Container(height: AppStroke.hair, color: p.lineSoft),
              const SizedBox(height: AppSpace.md),
              Text(
                context.t('theme.presetTitle'),
                style: context.tt.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                context.t('profile.quick.appearancePresetHint'),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              const ThemePresetPicker(),
            ],
          ),
        ),
        SizedBox(height: density.blockGap),
        SettingsGroupLabel(
          context.localized('阅读', 'Reading', 'Bacaan'),
        ),
        AppCard(
          padding: cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                context.t('profile.textSize'),
                style: context.tt.titleSmall,
              ),
              const SizedBox(height: AppSpace.sm),
              const TextScalePicker(showPreview: true),
              const SizedBox(height: AppSpace.md),
              Container(height: AppStroke.hair, color: p.lineSoft),
              const SizedBox(height: AppSpace.md),
              Text(
                context.t('font.title'),
                style: context.tt.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                context.t('font.subtitle'),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              const FontPicker(),
            ],
          ),
        ),
        SizedBox(height: density.blockGap),
        SettingsGroupLabel(
          context.localized('学习辅助', 'Study aids', 'Bantuan belajar'),
        ),
        AppCard(
          padding: cardPadding,
          child: SettingsSwitchRow(
            label: context.t('settings.pinyin'),
            caption: context.t('settings.pinyinHint'),
            value: settings.showPinyin,
            onChanged: settings.setShowPinyin,
            switchKey: const Key('settings.pinyinSwitch'),
          ),
        ),
      ],
    );
  }
}
