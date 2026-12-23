import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_meta.dart';
import '../../core/app_scope.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/text_scale_picker.dart';
import '../assistant/ayou_assistant_controller.dart';
import '../assistant/ayou_assistant_scope.dart';
import 'settings_ayou_page.dart';
import 'settings_blocks.dart';
import 'settings_data_page.dart';
import 'settings_learning_page.dart';
import 'settings_voice_page.dart';

/// 设置首页（v0.9.15 信息架构重整）。
///
/// 旧版把语言、外观、字号、字体、语音识别、麦克风、阿游模型、浮窗外观、
/// 衣橱与关于全部堆在一条长页里。现在首页只保留四个紧凑分组入口与当前
/// 偏好的摘要，点进各自专属子页：
///
/// - 学习与外观：语言、明暗、8 套配色、字号、分语言字体、拼音；
/// - 阿游：浮窗大小 / 透明度 / 强调色 / 高亮 / 主动提醒、衣橱造型；
/// - 语音与模型：示范音语速、语音识别与端侧模型、麦克风、阿游 AI 模型；
/// - 数据与关于：清空跟读录音、重置学习记录、版本与许可。
///
/// 与「我的」顶栏快捷的分工：顶栏的外观、语言、学习目标仍是即点即改的
/// 轻量底部面板（外观面板内可直达「字号与字体」），更新仍是更新弹窗 /
/// 浮窗，齿轮进入本页；本页不重复这些快捷面板，只做分组导航与摘要。
/// 三语文案走 `context.localized` / `context.t`，切换语言即时重建。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (BuildContext _) => page),
    );
  }

  String _themeModeLabel(BuildContext context, ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return context.t('profile.themeSystem');
      case ThemeMode.light:
        return context.t('profile.themeLight');
      case ThemeMode.dark:
        return context.t('profile.themeDark');
    }
  }

  String _learningSummary(BuildContext context, SettingsController settings) {
    final String lang = settings.language.nativeLabel;
    final String mode = _themeModeLabel(context, settings.themeMode);
    final String preset = context.t('theme.preset.${settings.themePreset}');
    final String size = textScaleLabel(context, settings.textScale);
    return '$lang · $mode · $preset · $size';
  }

  String _ayouSummary(
    BuildContext context,
    AyouAssistantController? controller,
  ) {
    final AppLanguage language = context.language;
    if (controller == null) {
      return context.localized(
        '浮窗外观、主动提醒与衣橱造型',
        'Floating appearance, tips and wardrobe looks',
        'Rupa terapung, peringatan dan gaya almari',
      );
    }
    final int percent = (controller.floatScale * 100).round();
    final String look = controller.floatLook.name(language);
    final String tips = controller.muted
        ? context.localized('提醒关', 'tips off', 'peringatan tutup')
        : context.localized('提醒开', 'tips on', 'peringatan buka');
    return context.localized(
      '浮窗 $percent% · $look · $tips',
      'Floating $percent% · $look · $tips',
      'Terapung $percent% · $look · $tips',
    );
  }

  String _voiceSummary(BuildContext context, SettingsController settings) {
    final String rate = '${settings.speechRate.toStringAsFixed(1)}×';
    final String recognition = settings.recognitionEnabled
        ? context.localized('语音识别开', 'recognition on', 'pengecaman buka')
        : context.localized('语音识别关', 'recognition off', 'pengecaman tutup');
    return context.localized(
      '语速 $rate · $recognition · 识别与阿游模型',
      'Speed $rate · $recognition · ASR & Ayou models',
      'Kelajuan $rate · $recognition · ASR & model Ayou',
    );
  }

  String _dataSummary(BuildContext context) {
    return context.localized(
      '版本 ${AppMeta.version} · 录音、学习记录与许可',
      'Version ${AppMeta.version} · recordings, progress and licences',
      'Versi ${AppMeta.version} · rakaman, kemajuan dan lesen',
    );
  }

  Widget _entry({
    required BuildContext context,
    required Key key,
    required IconData icon,
    required String title,
    required String summary,
    required VoidCallback onTap,
    required bool divider,
  }) {
    final AppDensity density = AppDensity.of(context);
    return AppListTile(
      key: key,
      leading: AppTileGlyph(icon: icon, size: 36),
      title: title,
      subtitle: summary,
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      showDivider: divider,
      padding: EdgeInsets.symmetric(
        horizontal: density.listRowHorizontal,
        vertical: density.listRowVertical + 1,
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final SettingsController settings = context.settings;
    final AyouAssistantController? ayou = AyouAssistantScope.maybeOf(context);
    return SettingsSubpageScaffold(
      pageKey: const ValueKey<String>('settings.home'),
      title: context.t('settings.title'),
      subtitle: context.t('settings.subtitle'),
      children: <Widget>[
        SettingsGroupLabel(
          context.localized('设置分组', 'Settings groups', 'Kumpulan tetapan'),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          clip: true,
          child: Column(
            children: <Widget>[
              _entry(
                context: context,
                key: const Key('settings.entry.learning'),
                icon: Icons.palette_outlined,
                title: context.localized(
                  '学习与外观',
                  'Learning & appearance',
                  'Pembelajaran & penampilan',
                ),
                summary: _learningSummary(context, settings),
                divider: true,
                onTap: () => _open(context, const SettingsLearningPage()),
              ),
              _entry(
                context: context,
                key: const Key('settings.entry.ayou'),
                icon: Icons.auto_awesome_outlined,
                title: context.localized('阿游', 'Ayou', 'Ayou'),
                summary: _ayouSummary(context, ayou),
                divider: true,
                onTap: () => _open(context, const SettingsAyouPage()),
              ),
              _entry(
                context: context,
                key: const Key('settings.entry.voice'),
                icon: Icons.record_voice_over_outlined,
                title: context.localized(
                  '语音与模型',
                  'Voice & models',
                  'Suara & model',
                ),
                summary: _voiceSummary(context, settings),
                divider: true,
                onTap: () => _open(context, const SettingsVoicePage()),
              ),
              _entry(
                context: context,
                key: const Key('settings.entry.data'),
                icon: Icons.inventory_2_outlined,
                title: context.localized(
                  '数据与关于',
                  'Data & about',
                  'Data & tentang',
                ),
                summary: _dataSummary(context),
                divider: false,
                onTap: () => _open(context, const SettingsDataPage()),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: p.inkMuted,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.localized(
                    '「我的」顶栏的外观、语言与学习目标快捷仍可即点即改；这里按主题进入更完整的设置。所有更改即时生效并保存在本机。',
                    'The appearance, language and study-goal shortcuts on My stay one-tap; use the groups here for fuller settings. Every change applies instantly and is saved on this device.',
                    'Pintasan penampilan, bahasa dan sasaran belajar di Saya kekal sekali ketik; guna kumpulan di sini untuk tetapan lebih lengkap. Semua perubahan serta-merta dan disimpan pada peranti ini.',
                  ),
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                    height: 1.55,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: density.blockGap),
      ],
    );
  }
}
