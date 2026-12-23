import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../audio/asr/clip_recognizer.dart';
import '../../audio/audio_port.dart';
import '../../audio/audio_scope.dart';
import '../../audio/recognizer_port.dart';
import '../../core/app_scope.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import 'asr_model_panel.dart';

/// 设置首页与各子页共用的页面骨架（v0.9.15 信息架构重整）。
///
/// 顶部保留唯一的返回箭头（子页返回设置首页、首页返回「我的」），正文用
/// 统一的 [AppScrollView] 与按设备自适应的页面边距；手机端套
/// [AppCompactScope] 使用紧凑字阶，桌面端保持原样。
class SettingsSubpageScaffold extends StatelessWidget {
  const SettingsSubpageScaffold({
    super.key,
    required this.pageKey,
    required this.title,
    this.subtitle,
    required this.children,
  });

  /// 挂在根 [Scaffold] 上的稳定测试键（如 `settings.page.voice`）。
  final Key pageKey;
  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    return AppCompactScope(
      child: Scaffold(
        key: pageKey,
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              AppTopBar(
                eyebrow: context.t('profile.title'),
                title: title,
                subtitle: subtitle,
                back: true,
                border: false,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: AppScrollView(
                  padding: EdgeInsets.fromLTRB(
                    density.pagePadding,
                    AppSpace.xs,
                    density.pagePadding,
                    AppSpace.x3l,
                  ),
                  children: children,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 设置分组里的小标题（纯文字，不再使用大号 SectionHeader）。
class SettingsGroupLabel extends StatelessWidget {
  const SettingsGroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xs,
        AppSpace.xs,
        AppSpace.xs,
        AppSpace.sm,
      ),
      child: Text(
        text,
        style: context.tt.labelMedium?.copyWith(
          color: context.palette.inkMuted,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// 关于分组里的一行「标签 : 值」。
class SettingsMetaRow extends StatelessWidget {
  const SettingsMetaRow({super.key, required this.label, required this.value});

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

/// 开关行（拼音显示、阿游主动提醒等）：左侧标题+说明，右侧系统 Switch。
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.label,
    required this.caption,
    required this.value,
    required this.onChanged,
    this.switchKey,
  });

  final String label;
  final String caption;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Key? switchKey;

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
              const SizedBox(height: 2),
              Text(
                caption,
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Switch(
          key: switchKey,
          value: value,
          activeThumbColor: p.primary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// 语音识别文字：开关 + 平台说明 + 本机检测 / 端侧模型。
class SettingsRecognitionBlock extends StatefulWidget {
  const SettingsRecognitionBlock({super.key});

  @override
  State<SettingsRecognitionBlock> createState() =>
      _SettingsRecognitionBlockState();
}

class _SettingsRecognitionBlockState extends State<SettingsRecognitionBlock> {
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
        SettingsSwitchRow(
          label: context.t('settings.recognition'),
          caption: context.t('settings.recognitionHint'),
          value: settings.recognitionEnabled,
          onChanged: settings.setRecognitionEnabled,
          switchKey: const Key('settings.recognitionSwitch'),
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          context.t(_platformKey()),
          style: context.tt.bodySmall?.copyWith(
            color: p.inkSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        if (clipRecognizer != null) ...<Widget>[
          // 端侧离线识别：模型下载 / 切换 / 进度 / 错误都在这一块里。
          OnDeviceAsrModelPanel(recognizer: clipRecognizer),
        ] else ...<Widget>[
          // 旧系统识别实现（Fake / 兼容路径）：保留原来的本机检测按钮。
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppButton(
                label: context.t(
                  _probing ? 'settings.asrProbing' : 'settings.asrProbe',
                ),
                icon: Icons.hearing_rounded,
                variant: AppButtonVariant.outline,
                size: AppButtonSize.sm,
                onPressed: _probing ? null : _probe,
              ),
              if (_available != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.sm),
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
          ),
        ],
      ],
    );
  }
}

/// 麦克风状态：显示当前权限/录音状态，被拒时给出「重新授权」。
class SettingsMicBlock extends StatefulWidget {
  const SettingsMicBlock({super.key});

  @override
  State<SettingsMicBlock> createState() => _SettingsMicBlockState();
}

class _SettingsMicBlockState extends State<SettingsMicBlock> {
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
              const SizedBox(height: 2),
              Text(
                caption,
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        if (blocked)
          AppButton(
            label: context.t('settings.micRetry'),
            icon: Icons.mic_rounded,
            variant: AppButtonVariant.outline,
            size: AppButtonSize.sm,
            onPressed: _retry,
          )
        else
          Icon(Icons.check_circle_rounded, size: 20, color: p.success),
      ],
    );
  }
}
