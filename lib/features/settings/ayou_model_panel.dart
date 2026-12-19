import 'dart:async';

import 'package:flutter/material.dart';

import '../../ai/ayou_chat_models.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../assistant/ayou_ai_service.dart';
import '../assistant/ayou_assistant_models.dart';
import '../assistant/ayou_assistant_scope.dart';

String _settingsText(
  BuildContext context,
  String zh,
  String en,
  String ms,
) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 设置页的端侧聊天模型选择器。
///
/// 只读写 [AyouAiService] 的公开端口：列出可选模型、查询已下载状态、切换
/// 选择并按需下载。模型权重不随安装包内置；默认模型与可选模型都在用户
/// 首次使用或主动切换时联网获取，校验后只在本机加载。
class AyouModelSettingsPanel extends StatefulWidget {
  const AyouModelSettingsPanel({super.key});

  @override
  State<AyouModelSettingsPanel> createState() => _AyouModelSettingsPanelState();
}

class _AyouModelSettingsPanelState extends State<AyouModelSettingsPanel> {
  AyouAiService? _service;
  final Map<String, bool> _installed = <String, bool>{};
  String? _busyId;
  String? _notice;
  String? _lastSignal;
  bool _refreshing = false;
  bool _refreshQueued = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AyouAiService? next = AyouAssistantScope.maybeOf(context)?.aiService;
    if (identical(next, _service)) {
      return;
    }
    _service?.removeListener(_onServiceChanged);
    _service = next;
    _service?.addListener(_onServiceChanged);
    _installed.clear();
    _lastSignal = null;
    _busyId = null;
    _notice = null;
    if (next != null) {
      _lastSignal = _signalOf(next);
      unawaited(_refreshInstalled());
    }
  }

  @override
  void dispose() {
    _service?.removeListener(_onServiceChanged);
    super.dispose();
  }

  String _signalOf(AyouAiService service) {
    final AyouAiStatus status = service.status;
    return '${status.state.name}:${service.selectedModelChoice?.id ?? ''}:'
        '${status.progress ?? ''}';
  }

  void _onServiceChanged() {
    if (!mounted) {
      return;
    }
    final AyouAiService? service = _service;
    if (service == null) {
      return;
    }
    final String signal = _signalOf(service);
    if (signal != _lastSignal) {
      _lastSignal = signal;
      if (service.status.state != AyouAiModelState.loading) {
        unawaited(_refreshInstalled());
      }
    }
    setState(() {});
  }

  Future<void> _refreshInstalled() async {
    final AyouAiService? service = _service;
    if (service == null) {
      return;
    }
    if (_refreshing) {
      _refreshQueued = true;
      return;
    }
    _refreshing = true;
    try {
      final Map<String, bool> next = <String, bool>{};
      for (final AyouChatModelSpec spec in service.modelChoices) {
        bool installed = false;
        try {
          installed = await service.isModelInstalled(spec.id);
        } on Object {
          installed = false;
        }
        next[spec.id] = installed;
      }
      if (!mounted || !identical(service, _service)) {
        return;
      }
      bool changed = next.length != _installed.length;
      if (!changed) {
        for (final MapEntry<String, bool> entry in next.entries) {
          if (_installed[entry.key] != entry.value) {
            changed = true;
            break;
          }
        }
      }
      if (changed) {
        setState(() {
          _installed
            ..clear()
            ..addAll(next);
        });
      }
    } finally {
      _refreshing = false;
      if (_refreshQueued) {
        _refreshQueued = false;
        if (mounted) {
          unawaited(_refreshInstalled());
        }
      }
    }
  }

  Future<void> _activate(AyouChatModelSpec spec) async {
    final AyouAiService? service = _service;
    if (service == null ||
        _busyId != null ||
        service.status.state == AyouAiModelState.loading) {
      return;
    }
    final String busyNotice = _settingsText(
      context,
      '模型正在回答或加载，请稍后再切换。',
      'Ayou is replying or a model is busy. Please try switching again in a moment.',
      'Ayou sedang membalas atau model sedang sibuk. Sila cuba tukar sebentar lagi.',
    );
    final String unsupportedNotice = _settingsText(
      context,
      '当前平台暂未接入端侧模型，仍会使用规则提示。',
      'This platform does not run the on-device model yet; rule hints will stay available.',
      'Platform ini belum menjalankan model pada peranti; petunjuk peraturan masih tersedia.',
    );
    final String failedNotice = _settingsText(
      context,
      '操作没有成功，请稍后重试。',
      'That did not work. Please try again in a moment.',
      'Tindakan itu tidak berjaya. Sila cuba lagi sebentar nanti.',
    );
    setState(() {
      _busyId = spec.id;
      _notice = null;
    });
    try {
      final bool wasCurrent = service.selectedModelChoice?.id == spec.id;
      bool installed = _installed[spec.id] ?? false;
      if (!wasCurrent) {
        final bool switched = await service.switchModel(spec.id);
        if (!switched) {
          if (mounted) {
            setState(() => _notice = busyNotice);
          }
          return;
        }
        installed = await service.isModelInstalled(spec.id);
        if (!installed) {
          final bool started = await service.downloadModel();
          if (!started && mounted) {
            setState(() => _notice = unsupportedNotice);
          }
        }
      } else if (installed) {
        if (service.status.state == AyouAiModelState.error) {
          await service.retryLoad();
        }
      } else {
        final bool started = await service.downloadModel();
        if (!started && mounted) {
          setState(() => _notice = unsupportedNotice);
        }
      }
    } on Object {
      if (mounted) {
        setState(() => _notice = failedNotice);
      }
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
      await _refreshInstalled();
    }
  }

  String _modelDescription(AyouChatModelSpec spec, AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return spec.shortDescription;
      case AppLanguage.en:
        if (spec.id == qwen25HalfBModel.id) {
          return 'About 491 MB; fuller answers, with roughly twice the memory use '
              'of the lightweight model.';
        }
        return 'A lightweight Chinese–English model (about 192 MB), best for '
            'short offline answers and study hints.';
      case AppLanguage.ms:
        if (spec.id == qwen25HalfBModel.id) {
          return 'Kira-kira 491 MB; jawapan lebih lengkap, menggunakan kira-kira '
              'dua kali memori model ringan.';
        }
        return 'Model Cina–Inggeris ringan (kira-kira 192 MB), sesuai untuk '
            'jawapan pendek luar talian dan petunjuk belajar.';
    }
  }

  Color _stateColor(AyouAiModelState state, AppPalette p) {
    switch (state) {
      case AyouAiModelState.ready:
        return p.success;
      case AyouAiModelState.loading:
        return p.warning;
      case AyouAiModelState.error:
        return p.danger;
      case AyouAiModelState.notDownloaded:
        return p.inkMuted;
    }
  }

  String _stateText(AyouAiStatus status, AppLanguage language) {
    switch (status.state) {
      case AyouAiModelState.loading:
        final String base = _settingsText(
          context,
          '正在下载、校验或加载模型…',
          'Downloading, verifying or loading a model…',
          'Memuat turun, mengesahkan atau memuatkan model…',
        );
        final double? progress = status.progress;
        return progress == null
            ? base
            : '$base ${(progress.clamp(0.0, 1.0) * 100).round()}%';
      case AyouAiModelState.ready:
        return _settingsText(
          context,
          '本机模型已就绪 · 回答由所选模型生成',
          'On-device model ready · replies come from the selected model',
          'Model pada peranti sedia · balasan dijana oleh model pilihan',
        );
      case AyouAiModelState.error:
        return _settingsText(
          context,
          '模型暂时不可用 · 当前使用规则提示',
          'Model unavailable right now · rule hints are being used',
          'Model tidak tersedia buat masa ini · petunjuk peraturan sedang digunakan',
        );
      case AyouAiModelState.notDownloaded:
        return _settingsText(
          context,
          '尚未加载模型 · 当前使用规则提示',
          'No model loaded yet · rule hints are being used',
          'Belum ada model dimuatkan · petunjuk peraturan sedang digunakan',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AyouAiService? service = _service;
    if (service == null) {
      return Text(
        _settingsText(
          context,
          '当前未接入阿游模型服务，继续使用规则提示。',
          'The Ayou model service is not connected here; rule hints remain available.',
          'Perkhidmatan model Ayou tidak disambungkan di sini; petunjuk peraturan masih tersedia.',
        ),
        style: context.tt.bodySmall?.copyWith(
          color: p.inkSecondary,
          height: 1.6,
        ),
      );
    }
    final AyouAiStatus status = service.status;
    final List<AyouChatModelSpec> specs = service.modelChoices;
    final String? currentId = service.selectedModelChoice?.id;
    final AyouAiModelState state = status.state;
    final bool loading = state == AyouAiModelState.loading;
    final bool busy = _busyId != null || loading;
    final String? detail =
        state == AyouAiModelState.error ? status.detail?.trim() : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          _settingsText(
            context,
            '阿游可选两种端侧小模型。模型权重不随安装包内置，首次使用某个模型时才会联网下载；'
                '切换后阿游会优先用所选模型回答，精确进度仍由规则确定性回答。',
            'Ayou offers two small on-device models. Model weights are not bundled with the '
                'installer and are downloaded the first time you use a model. After switching, '
                'Ayou uses the selected model for open answers; exact progress stays rule-based.',
            'Ayou menawarkan dua model kecil pada peranti. Pemberat model tidak disertakan dalam '
                'pemasang dan dimuat turun pada kali pertama anda menggunakan model. Selepas '
                'ditukar, Ayou menggunakan model pilihan untuk jawapan terbuka; kemajuan tepat '
                'kekal berasaskan peraturan.',
          ),
          style: context.tt.bodySmall?.copyWith(
            color: p.inkSecondary,
            height: 1.65,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _stateColor(state, p),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _stateText(status, context.language),
                    key: const ValueKey<String>('settings.aiModel.status'),
                    style: context.tt.bodySmall?.copyWith(
                      color: p.ink,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                  if (detail != null && detail.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      key: const ValueKey<String>(
                        'settings.aiModel.statusDetail',
                      ),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                        height: 1.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (loading) ...<Widget>[
          const SizedBox(height: AppSpace.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              key: const ValueKey<String>('settings.aiModel.progress'),
              value: status.progress?.clamp(0.0, 1.0),
              minHeight: 5,
              color: p.primary,
              backgroundColor: p.primarySoft,
            ),
          ),
        ],
        const SizedBox(height: AppSpace.md),
        for (int i = 0; i < specs.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpace.md),
          _buildModelCard(
            context,
            service,
            specs[i],
            currentId,
            state,
            busy,
            loading,
          ),
        ],
        if (_notice != null) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          Container(
            key: const ValueKey<String>('settings.aiModel.notice'),
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: fade(p.warning, 0.10),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: fade(p.warning, 0.28),
                width: AppStroke.hair,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: p.warning,
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    _notice!,
                    style: context.tt.bodySmall?.copyWith(
                      color: p.inkSecondary,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpace.md),
        Text(
          _settingsText(
            context,
            '当前支持 Windows x64 与 Android arm64-v8a；网页版、其他平台或 ABI 会继续使用规则提示。'
                '模型只在本机加载，学习记录与对话不会上传给模型服务。',
            'Supported now: Windows x64 and Android arm64-v8a. Web, other platforms or ABIs '
                'keep using rule hints. Models load only on this device; your study records and '
                'conversation are not uploaded to a model service.',
            'Tersedia kini: Windows x64 dan Android arm64-v8a. Web, platform atau ABI lain '
                'terus menggunakan petunjuk peraturan. Model dimuatkan hanya pada peranti ini; '
                'rekod belajar dan perbualan anda tidak dimuat naik ke perkhidmatan model.',
          ),
          style: context.tt.labelSmall?.copyWith(
            color: p.inkMuted,
            height: 1.55,
          ),
        ),
      ],
    );
  }

  Widget _buildModelCard(
    BuildContext context,
    AyouAiService service,
    AyouChatModelSpec spec,
    String? currentId,
    AyouAiModelState state,
    bool busy,
    bool loading,
  ) {
    final AppPalette p = context.palette;
    final bool isCurrent = currentId == spec.id;
    final bool installed = _installed[spec.id] ?? false;
    final bool isBusy = _busyId == spec.id;
    final bool canRetry =
        isCurrent && installed && state == AyouAiModelState.error;
    final bool enabled = !busy && !(isCurrent && installed && !canRetry);
    final String actionLabel;
    final IconData actionIcon;
    if (isBusy) {
      actionLabel = _settingsText(
        context,
        '正在准备…',
        'Getting ready…',
        'Sedang disediakan…',
      );
      actionIcon = Icons.hourglass_top_rounded;
    } else if (canRetry) {
      actionLabel = _settingsText(
        context,
        '重试加载',
        'Retry loading',
        'Cuba muat semula',
      );
      actionIcon = Icons.refresh_rounded;
    } else if (isCurrent && installed) {
      actionLabel = _settingsText(
        context,
        '正在使用',
        'In use',
        'Sedang digunakan',
      );
      actionIcon = Icons.check_circle_outline_rounded;
    } else if (installed) {
      actionLabel = _settingsText(
        context,
        '切换使用',
        'Switch to this model',
        'Tukar kepada model ini',
      );
      actionIcon = Icons.swap_horiz_rounded;
    } else {
      actionLabel = _settingsText(
        context,
        '下载并使用',
        'Download and use',
        'Muat turun dan guna',
      );
      actionIcon = Icons.download_rounded;
    }
    final String statusLabel;
    final Color statusColor;
    if (isCurrent && installed && state == AyouAiModelState.error) {
      statusLabel = _settingsText(
        context,
        '当前选择 · 加载失败',
        'Selected · load failed',
        'Dipilih · gagal dimuatkan',
      );
      statusColor = p.danger;
    } else if (isCurrent && installed) {
      statusLabel = _settingsText(
        context,
        '当前使用',
        'Currently in use',
        'Sedang digunakan',
      );
      statusColor = p.success;
    } else if (installed) {
      statusLabel = _settingsText(
        context,
        '已下载',
        'Downloaded',
        'Sudah dimuat turun',
      );
      statusColor = p.primary;
    } else if (isCurrent) {
      statusLabel = _settingsText(
        context,
        '当前选择 · 未下载',
        'Selected · not downloaded',
        'Dipilih · belum dimuat turun',
      );
      statusColor = p.warning;
    } else {
      statusLabel = _settingsText(
        context,
        '未下载',
        'Not downloaded',
        'Belum dimuat turun',
      );
      statusColor = p.inkMuted;
    }
    final AppButtonVariant variant = isCurrent && installed
        ? AppButtonVariant.tonal
        : (isCurrent && !installed
            ? AppButtonVariant.primary
            : AppButtonVariant.outline);
    return Container(
      key: ValueKey<String>('settings.aiModel.${spec.id}'),
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: isCurrent ? p.primarySoft : p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isCurrent ? fade(p.primary, 0.32) : p.line,
          width: AppStroke.hair,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                isCurrent ? Icons.psychology_alt_rounded : Icons.memory_rounded,
                size: 20,
                color: isCurrent ? p.primary : p.inkMuted,
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  spec.displayName,
                  style: context.tt.titleSmall?.copyWith(
                    color: p.ink,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            _modelDescription(spec, context.language),
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            children: <Widget>[
              _ModelPill(label: spec.sizeLabel, color: p.inkSecondary),
              _ModelPill(
                label: '${spec.parameterLabel} · ${spec.quantization}',
                color: p.inkSecondary,
              ),
              if (spec.isRecommended)
                _ModelPill(
                  label: _settingsText(
                    context,
                    '推荐',
                    'Recommended',
                    'Disyorkan',
                  ),
                  color: p.primary,
                ),
              _ModelPill(label: statusLabel, color: statusColor),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          AppButton(
            key: ValueKey<String>('settings.aiModel.${spec.id}.action'),
            label: actionLabel,
            icon: actionIcon,
            size: AppButtonSize.sm,
            variant: variant,
            loading: isBusy,
            onPressed: enabled ? () => _activate(spec) : null,
          ),
        ],
      ),
    );
  }
}

class _ModelPill extends StatelessWidget {
  const _ModelPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: 4),
      decoration: BoxDecoration(
        color: fade(color, p.isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: context.tt.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
      ),
    );
  }
}
