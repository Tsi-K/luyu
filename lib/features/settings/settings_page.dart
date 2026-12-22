import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../audio/asr/clip_recognizer.dart';
import '../../audio/audio_port.dart';
import '../../audio/audio_scope.dart';
import '../../audio/recognizer_port.dart';
import 'asr_model_panel.dart';
import 'ayou_appearance_panel.dart';
import 'ayou_model_panel.dart';
import '../../content/content_scope.dart';
import '../../core/app_language.dart';
import '../../core/app_meta.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_dialog.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/font_picker.dart';

import '../../design/widgets/section_header.dart';
import '../../design/widgets/text_scale_picker.dart';
import '../../design/widgets/theme_preset_picker.dart';

/// 设置：语言、外观、字号、语音识别与关于。
///
/// 三语文案全部走 [Strings]，切换语言即时重建 —— 没有重启应用这一步。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _confirmReset(BuildContext context) async {
    final bool ok = await AppDialog.show(
      context,
      title: context.t('profile.reset'),
      message: context.t('profile.resetBody'),
      confirmLabel: context.t('common.confirm'),
      cancelLabel: context.t('common.cancel'),
      icon: Icons.restart_alt_rounded,
      tone: AppDialogTone.danger,
    );
    if (!ok || !context.mounted) {
      return;
    }
    context.learning.resetAll();
    showAppToast(context, context.t('profile.resetDone'));
  }

  Future<void> _confirmClearRecordings(BuildContext context) async {
    final bool ok = await AppDialog.show(
      context,
      title: context.t('settings.clearRecordings'),
      message: context.t('settings.clearRecordingsHint'),
      confirmLabel: context.t('common.confirm'),
      cancelLabel: context.t('common.cancel'),
      icon: Icons.mic_off_rounded,
      tone: AppDialogTone.danger,
    );
    if (!ok || !context.mounted) {
      return;
    }
    context.learning.clearRecordings();
    showAppToast(context, context.t('settings.clearRecordingsDone'));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppScopeSettings settings = context.settings;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AppTopBar(
              eyebrow: context.t('profile.title'),
              title: context.t('settings.title'),
              subtitle: context.t('settings.subtitle'),
              back: true,
              border: false,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: AppScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.xs,
                  AppSpace.page,
                  AppSpace.x3l,
                ),
                children: <Widget>[
                  // --- 语言 -------------------------------------------------
                  SectionHeader(
                    title: context.t('profile.language'),
                    subtitle: context.t('profile.languageHint'),
                  ),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.sm),
                    child: Column(
                      children: <Widget>[
                        for (final AppLanguage lang in AppLanguage.values)
                          _PickRow(
                            label: lang.nativeLabel,
                            caption: _languageCaption(context, lang),
                            selected: settings.language == lang,
                            onTap: () => settings.setLanguage(lang),
                          ),
                      ],
                    ),
                  ),

                  // --- 外观 -------------------------------------------------
                  SectionHeader(
                    title: context.localized(
                      '外观 · Appearance',
                      'Appearance',
                      'Penampilan',
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.sm),
                    child: Column(
                      children: <Widget>[
                        _PickRow(
                          label: context.t('profile.themeSystem'),
                          caption: context.localized(
                            '跟随系统明暗',
                            'Follow system light/dark',
                            'Ikut mod terang/gelap sistem',
                          ),
                          icon: Icons.brightness_auto_outlined,
                          selected: settings.themeMode == ThemeMode.system,
                          onTap: () => settings.setThemeMode(ThemeMode.system),
                        ),
                        _PickRow(
                          label: context.t('profile.themeLight'),
                          caption: context.localized(
                            '暖砂底色 · 适合白天与户外',
                            'Warm sand base · suits daytime and outdoor use',
                            'Latar pasir hangat · sesuai siang dan luar',
                          ),
                          icon: Icons.light_mode_outlined,
                          selected: settings.themeMode == ThemeMode.light,
                          onTap: () => settings.setThemeMode(ThemeMode.light),
                        ),
                        _PickRow(
                          label: context.t('profile.themeDark'),
                          caption: context.localized(
                            '低照度 · 夜班与前厅夜间值班',
                            'Low light · for night shifts and evening front desk',
                            'Cahaya rendah · untuk syif malam dan kaunter hadapan pada malam',
                          ),
                          icon: Icons.dark_mode_outlined,
                          selected: settings.themeMode == ThemeMode.dark,
                          onTap: () => settings.setThemeMode(ThemeMode.dark),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.md,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                context.t('theme.presetTitle'),
                                style: context.tt.labelSmall?.copyWith(
                                  color: p.inkMuted,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: AppSpace.sm),
                              const ThemePresetPicker(),
                              const SizedBox(height: AppSpace.xs),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // --- 字号 -------------------------------------------------
                  SectionHeader(
                    title: context.t('settings.reading'),
                    subtitle: context.t('settings.textSizeHint'),
                  ),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          context.t('profile.textSize'),
                          style: context.tt.titleSmall,
                        ),
                        const SizedBox(height: AppSpace.sm),
                        const TextScalePicker(showPreview: true),
                      ],
                    ),
                  ),

                  // --- 字体 -------------------------------------------------
                  SectionHeader(
                    title: context.t('font.title'),
                    subtitle: context.t('font.subtitle'),
                  ),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          context.t('font.hint'),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                        const FontPicker(),
                      ],
                    ),
                  ),

                  // --- 语音 -------------------------------------------------
                  SectionHeader(
                    title: context.t('settings.audio'),
                    subtitle: context.localized(
                      '朗读、识别与录音练习',
                      'Reading aloud, recognition and recording practice',
                      'Bacaan kuat, pengecaman dan latihan rakaman',
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _SwitchRow(
                          label: context.t('settings.pinyin'),
                          caption: context.t('settings.pinyinHint'),
                          value: settings.showPinyin,
                          onChanged: settings.setShowPinyin,
                        ),
                        const SizedBox(height: AppSpace.md),
                        Container(height: AppStroke.hair, color: p.line),
                        const SizedBox(height: AppSpace.md),
                        Text(
                          context.t('settings.speechRate'),
                          style: context.tt.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.t('settings.speechRateHint'),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        Wrap(
                          spacing: AppSpace.sm,
                          children: <Widget>[
                            for (final double rate in const <double>[
                              0.8,
                              0.9,
                              1.0,
                            ])
                              ChoiceChip(
                                label: Text('${rate}x'),
                                selected: settings.speechRate == rate,
                                onSelected: (_) => settings.setSpeechRate(rate),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.md),
                        Container(height: AppStroke.hair, color: p.line),
                        const SizedBox(height: AppSpace.md),
                        const _RecognitionBlock(),
                        const SizedBox(height: AppSpace.md),
                        Container(height: AppStroke.hair, color: p.line),
                        const SizedBox(height: AppSpace.md),
                        const _MicBlock(),
                        const SizedBox(height: AppSpace.md),
                        Container(height: AppStroke.hair, color: p.line),
                        const SizedBox(height: AppSpace.md),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    context.t('settings.clearRecordings'),
                                    style: context.tt.titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    context.t('settings.clearRecordingsHint'),
                                    style: context.tt.bodySmall?.copyWith(
                                      color: p.inkSecondary,
                                      height: 1.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpace.md),
                            AppButton(
                              label: context.t('settings.clearShort'),
                              icon: Icons.mic_off_rounded,
                              variant: AppButtonVariant.outline,
                              onPressed: () => _confirmClearRecordings(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // --- 阿游的 AI 模型 ---------------------------------------
                  SectionHeader(
                    title: context.localized(
                      '阿游的 AI 模型',
                      'Ayou AI models',
                      'Model AI Ayou',
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: const AyouModelSettingsPanel(),
                  ),

                  // --- 阿游的浮窗外观 ---------------------------------------
                  SectionHeader(
                    title: context.localized(
                      '阿游的浮窗外观',
                      'Ayou floating appearance',
                      'Rupa terapung Ayou',
                    ),
                  ),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: const AyouAppearanceSettingsPanel(),
                  ),

                  // --- 关于 -------------------------------------------------
                  SectionHeader(title: context.t('settings.aboutSection')),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${context.t('app.name')} · ${context.t('app.tagline')}',
                          style: context.tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        Text(
                          context.t('profile.aboutBody'),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.8,
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                        Container(height: AppStroke.hair, color: p.line),
                        const SizedBox(height: AppSpace.md),
                        _MetaRow(
                          label: context.t('profile.version'),
                          value: AppMeta.version,
                        ),
                        const SizedBox(height: 6),
                        _MetaRow(label: 'License', value: 'MIT'),
                        const SizedBox(height: 6),
                        _MetaRow(
                          label: context.t('settings.contentVersion'),
                          value:
                              'schema ${ContentScope.maybeOf(context)?.bundle.version ?? '—'} · 2026.12.11',
                        ),
                        const SizedBox(height: 6),
                        _MetaRow(
                          label: context.t('settings.assets'),
                          value: context.t('settings.assetsValue'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpace.xl),
                  AppButton(
                    key: const Key('settings.resetAction'),
                    label: context.t('profile.reset'),
                    icon: Icons.restart_alt_rounded,
                    variant: AppButtonVariant.danger,
                    expand: true,
                    onPressed: () => _confirmReset(context),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Center(
                    child: Text(
                      context.t('settings.persistHint'),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 2,
                      children: <Widget>[
                        Icon(
                          Icons.keyboard_outlined,
                          size: 13,
                          color: fade(p.inkMuted, 0.72),
                        ),
                        Text(
                          context.t('settings.keyboardHint'),
                          key: const Key('settings.keyboardHint'),
                          textAlign: TextAlign.center,
                          style: context.tt.labelSmall?.copyWith(
                            color: fade(p.inkMuted, 0.82),
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _languageCaption(BuildContext context, AppLanguage lang) {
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
}

/// `context.settings` 的类型别名，避免与 Flutter 的 Settings 概念混淆。
typedef AppScopeSettings = SettingsController;

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.label,
    required this.caption,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final String caption;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.enter,
        margin: const EdgeInsets.only(bottom: AppSpace.xs),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.md,
        ),
        decoration: BoxDecoration(
          color: selected ? p.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(
            color: selected ? fade(p.primary, 0.35) : Colors.transparent,
            width: AppStroke.hair,
          ),
        ),
        child: Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: 18,
                color: selected ? p.primary : p.inkMuted,
              ),
              const SizedBox(width: AppSpace.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: context.tt.titleSmall?.copyWith(
                      fontSize: 15.5,
                      color: selected ? p.primary : p.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    caption,
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                ],
              ),
            ),
            AnimatedOpacity(
              duration: AppMotion.fast,
              opacity: selected ? 1 : 0,
              child: Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: p.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
          ),
        ),
      ],
    );
  }
}

/// 开关行（拼音显示等）：左侧标题+说明，右侧系统 Switch。
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.caption,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String caption;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: context.tt.titleSmall),
              const SizedBox(height: 4),
              Text(
                caption,
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Switch(
          value: value,
          activeThumbColor: p.primary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// 语音识别文字：开关 + 平台说明 + 本机检测。
class _RecognitionBlock extends StatefulWidget {
  const _RecognitionBlock();

  @override
  State<_RecognitionBlock> createState() => _RecognitionBlockState();
}

class _RecognitionBlockState extends State<_RecognitionBlock> {
  bool _probing = false;
  bool? _available;

  static String _platformKey() {
    if (kIsWeb) {
      return 'settings.asrGuideWeb';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'settings.asrGuideAndroid';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return 'settings.asrGuideApple';
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
        return 'settings.asrGuideDesktop';
    }
  }

  Future<void> _probe() async {
    final RecognizerPort? recognizer = AudioScope.maybeOf(context)?.recognizer;
    if (recognizer == null) {
      setState(() => _available = false);
      return;
    }
    setState(() {
      _probing = true;
      _available = null;
    });
    final bool ok = await recognizer.probe();
    if (!mounted) {
      return;
    }
    setState(() {
      _probing = false;
      _available = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final SettingsController settings = context.settings;
    final RecognizerPort? recognizer = AudioScope.maybeOf(context)?.recognizer;
    final ClipRecognizer? clipRecognizer =
        recognizer is ClipRecognizer ? recognizer : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _SwitchRow(
          label: context.t('settings.recognition'),
          caption: context.t('settings.recognitionHint'),
          value: settings.recognitionEnabled,
          onChanged: settings.setRecognitionEnabled,
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          context.t(_platformKey()),
          style: context.tt.bodySmall?.copyWith(
            color: p.inkSecondary,
            height: 1.6,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        if (clipRecognizer != null) ...<Widget>[
          // 端侧离线识别：模型下载 / 切换 / 进度 / 错误都在这一块里。
          OnDeviceAsrModelPanel(recognizer: clipRecognizer),
        ] else ...<Widget>[
          // 旧系统识别实现（Fake / 兼容路径）：保留原来的本机检测按钮。
          Row(
            children: <Widget>[
              AppButton(
                label: context.t(
                  _probing ? 'settings.asrProbing' : 'settings.asrProbe',
                ),
                icon: Icons.hearing_rounded,
                variant: AppButtonVariant.outline,
                onPressed: _probing ? null : _probe,
              ),
              if (_available != null) ...<Widget>[
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Icon(
                        _available!
                            ? Icons.check_circle_rounded
                            : Icons.error_outline_rounded,
                        size: 18,
                        color: _available! ? p.success : p.inkMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          context.t(
                            _available!
                                ? 'settings.asrAvailable'
                                : 'settings.asrUnavailable',
                          ),
                          style: context.tt.labelSmall?.copyWith(
                            color: _available! ? p.inkSecondary : p.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// 麦克风状态：显示当前权限/录音状态，被拒时给出「重新授权」。
class _MicBlock extends StatefulWidget {
  const _MicBlock();

  @override
  State<_MicBlock> createState() => _MicBlockState();
}

class _MicBlockState extends State<_MicBlock> {
  RecorderPort? _recorder;
  StreamSubscription<RecorderState>? _sub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_recorder != null) {
      return;
    }
    final AudioScope? scope = AudioScope.maybeOf(context);
    _recorder = scope?.recorder;
    _sub = _recorder?.state.listen((RecorderState _) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _retry() async {
    await _recorder?.ensurePermission();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final RecorderState state = _recorder?.current ?? RecorderState.denied;
    final bool blocked =
        state == RecorderState.denied || state == RecorderState.error;
    final String caption = switch (state) {
      RecorderState.requestingPermission => context.localized(
          '正在请求麦克风…',
          'Requesting microphone access…',
          'Meminta akses mikrofon…',
        ),
      RecorderState.recording => context.localized(
          '正在录音',
          'Recording',
          'Merakam',
        ),
      RecorderState.denied ||
      RecorderState.error =>
        context.t('settings.micDenied'),
      _ => context.t('settings.micHint'),
    };
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(context.t('settings.mic'), style: context.tt.titleSmall),
              const SizedBox(height: 4),
              Text(
                caption,
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.md),
        if (blocked)
          AppButton(
            label: context.t('settings.micRetry'),
            icon: Icons.mic_rounded,
            variant: AppButtonVariant.outline,
            onPressed: _retry,
          )
        else
          Icon(Icons.check_circle_rounded, size: 20, color: p.success),
      ],
    );
  }
}
