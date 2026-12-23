import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/speech_rate_select.dart';
import 'ayou_model_panel.dart';
import 'settings_blocks.dart';

/// 设置 → 语音与模型：示范音语速、语音识别（含端侧模型）、麦克风权限、
/// 阿游的本机 AI 模型。只放「听、说、识别、模型」相关的重型面板。
class SettingsVoicePage extends StatelessWidget {
  const SettingsVoicePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final EdgeInsets cardPadding = EdgeInsets.all(density.cardPaddingTight);
    final SettingsController settings = context.settings;
    return SettingsSubpageScaffold(
      pageKey: const ValueKey<String>('settings.page.voice'),
      title: context.localized(
        '语音与模型',
        'Voice & models',
        'Suara & model',
      ),
      subtitle: context.localized(
        '示范音语速、语音识别、麦克风与阿游模型',
        'Sample speed, speech recognition, microphone and Ayou models',
        'Kelajuan contoh, pengecaman suara, mikrofon dan model Ayou',
      ),
      children: <Widget>[
        SettingsGroupLabel(
          context.localized('语音', 'Speech', 'Suara'),
        ),
        AppCard(
          padding: cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                context.t('settings.speechRate'),
                style: context.tt.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                context.t('settings.speechRateHint'),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              SpeechRateSelect(
                value: settings.speechRate,
                onChanged: settings.setSpeechRate,
              ),
            ],
          ),
        ),
        SizedBox(height: density.blockGap),
        SettingsGroupLabel(
          context.localized('识别与麦克风', 'Recognition & microphone', 'Pengecaman & mikrofon'),
        ),
        AppCard(
          padding: cardPadding,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SettingsRecognitionBlock(),
              SizedBox(height: AppSpace.md),
              Divider(height: 1),
              SizedBox(height: AppSpace.md),
              SettingsMicBlock(),
            ],
          ),
        ),
        SizedBox(height: density.blockGap),
        SettingsGroupLabel(
          context.localized('阿游的 AI 模型', 'Ayou AI models', 'Model AI Ayou'),
        ),
        AppCard(
          padding: cardPadding,
          child: const AyouModelSettingsPanel(),
        ),
      ],
    );
  }
}
