import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../audio/asr/asr_models.dart';
import '../../audio/asr/asr_status.dart';
import '../../audio/asr/clip_recognizer.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/asr_status_line.dart';

/// 设置 → 语音里的「离线识别模型」管理面板。
///
/// 只在识别器是端侧实现（[ClipRecognizer]）时显示：选模型、下载（带进度、可取消）、
/// 切换、重新下载与删除；失败原因由底部 [AsrStatusLine] 统一给出本地化提示。
class OnDeviceAsrModelPanel extends StatefulWidget {
  const OnDeviceAsrModelPanel({super.key, required this.recognizer});

  final ClipRecognizer recognizer;

  @override
  State<OnDeviceAsrModelPanel> createState() => _OnDeviceAsrModelPanelState();
}

class _OnDeviceAsrModelPanelState extends State<OnDeviceAsrModelPanel> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await widget.recognizer.loadPreferences();
    } on Object {
      // 读设置失败时保持默认可选项，不阻断界面。
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  String _titleKey(AsrModelSpec spec) {
    return spec.family == AsrModelFamily.senseVoice
        ? 'asr.model.sensevoice.title'
        : 'asr.model.paraformer.title';
  }

  String _descKey(AsrModelSpec spec) {
    return spec.family == AsrModelFamily.senseVoice
        ? 'asr.model.sensevoice.desc'
        : 'asr.model.paraformer.desc';
  }

  Future<void> _redownload(AsrModelSpec spec) async {
    final ClipRecognizer recognizer = widget.recognizer;
    await recognizer.removeModel(spec.id);
    // 删除失败（例如文件被占用）时模型仍然已安装，此时不再触发下载，
    // 错误状态已经写在 recognizer.status 里。
    if (mounted && !recognizer.isInstalled(spec.id)) {
      await recognizer.downloadModel(spec.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final ClipRecognizer recognizer = widget.recognizer;
    return ValueListenableBuilder<AsrStatus>(
      valueListenable: recognizer.status,
      builder: (BuildContext context, AsrStatus status, Widget? _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              context.t('asr.model.title'),
              style: context.tt.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              context.t('asr.model.hint'),
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.inventory_2_outlined,
                    size: 14,
                    color: p.inkMuted,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    context.t('asr.model.bundleNote'),
                    key: const ValueKey<String>('asr.model.bundleNote'),
                    style: context.tt.bodySmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
            if (kIsWeb) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                context.t('asr.model.webHint'),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkMuted,
                  height: 1.6,
                ),
              ),
            ],
            const SizedBox(height: AppSpace.md),
            if (_loading)
              Row(
                children: <Widget>[
                  SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                        strokeWidth: 1.8, color: p.primary),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Text(
                    context.t('asr.status.loading'),
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                ],
              )
            else ...<Widget>[
              for (final AsrModelSpec spec in asrModelCatalog)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.sm),
                  child: _modelCard(context, spec, status),
                ),
            ],
            const SizedBox(height: AppSpace.xs),
            AsrStatusLine(
                recognizer: recognizer, textStyle: context.tt.bodySmall),
          ],
        );
      },
    );
  }

  Widget _pill(
      BuildContext context, String label, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: context.tt.labelSmall?.copyWith(color: foreground, height: 1.3),
      ),
    );
  }

  Widget _modelCard(BuildContext context, AsrModelSpec spec, AsrStatus status) {
    final AppPalette p = context.palette;
    final ClipRecognizer recognizer = widget.recognizer;
    final bool selected = recognizer.selectedModelId == spec.id;
    final bool installed = recognizer.isInstalled(spec.id);
    final bool thisDownloading =
        status.phase == AsrPhase.downloading && status.modelId == spec.id;
    final bool thisLoading = (status.phase == AsrPhase.loading ||
            status.phase == AsrPhase.preparing) &&
        recognizer.selectedModelId == spec.id;
    final bool busy = status.busy;
    final int mb = asrMegabytes(spec.totalBytes);
    final int totalMb = mb;
    final double? progress = thisDownloading ? status.progress : null;
    final int receivedMb = ((progress ?? 0).clamp(0.0, 1.0) * totalMb).round();

    final List<Widget> actions = <Widget>[];
    if (!thisDownloading) {
      if (!installed) {
        actions.add(
          AppButton(
            label: context.t('asr.action.download'),
            icon: Icons.download_rounded,
            variant: AppButtonVariant.primary,
            onPressed: busy
                ? null
                : () => unawaited(recognizer.downloadModel(spec.id)),
          ),
        );
      } else if (!selected) {
        actions.add(
          AppButton(
            label: context.t('asr.action.use'),
            icon: Icons.check_circle_outline_rounded,
            variant: AppButtonVariant.outline,
            onPressed:
                busy ? null : () => unawaited(recognizer.selectModel(spec.id)),
          ),
        );
      }
      if (installed) {
        actions.add(
          TextButton.icon(
            onPressed: busy ? null : () => unawaited(_redownload(spec)),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: Text(context.t('asr.action.redownload')),
          ),
        );
        actions.add(
          TextButton.icon(
            onPressed: busy
                ? null
                : () async {
                    await recognizer.removeModel(spec.id);
                    if (mounted) {
                      setState(() {});
                    }
                  },
            icon: Icon(Icons.delete_outline_rounded, size: 17, color: p.danger),
            label: Text(
              context.t('asr.action.remove'),
              style: TextStyle(color: p.danger),
            ),
          ),
        );
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: selected ? p.primarySoft : p.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: selected ? p.primary : p.line,
          width: selected ? 1.2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Wrap(
                  spacing: AppSpace.xs,
                  runSpacing: AppSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      context.t(_titleKey(spec)),
                      style: context.tt.titleSmall,
                    ),
                    if (spec.id == defaultAsrModelId)
                      _pill(
                        context,
                        context.t('asr.model.recommended'),
                        p.surface,
                        p.primary,
                      ),
                    if (selected && installed)
                      _pill(
                        context,
                        context.t('asr.model.inUse'),
                        p.primary,
                        p.onPrimary,
                      ),
                    if (selected && !installed)
                      _pill(
                        context,
                        context.t('asr.model.selectedPending'),
                        p.surface,
                        p.inkSecondary,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Text(
                context
                    .tn('asr.model.approxSize', <String, String>{'mb': '$mb'}),
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            context.t(_descKey(spec)),
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: <Widget>[
              Icon(
                installed
                    ? Icons.offline_pin_rounded
                    : Icons.cloud_download_outlined,
                size: 15,
                color: installed ? p.success : p.inkMuted,
              ),
              const SizedBox(width: 6),
              Text(
                context.t(installed
                    ? 'asr.model.installed'
                    : 'asr.model.notInstalled'),
                style: context.tt.labelSmall?.copyWith(
                  color: installed ? p.inkSecondary : p.inkMuted,
                ),
              ),
              if (thisLoading) ...<Widget>[
                const SizedBox(width: AppSpace.sm),
                SizedBox(
                  width: 11,
                  height: 11,
                  child: CircularProgressIndicator(
                      strokeWidth: 1.6, color: p.primary),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    context.t('asr.status.loading'),
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                ),
              ],
            ],
          ),
          if (thisDownloading) ...<Widget>[
            const SizedBox(height: AppSpace.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: p.surfaceMuted,
                valueColor: AlwaysStoppedAnimation<Color>(p.primary),
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    progress == null
                        ? context.t('asr.status.connecting')
                        : context.tn('asr.status.downloading', <String, String>{
                            'pct': '${(progress * 100).round()}',
                            'received': '$receivedMb',
                            'total': '$totalMb',
                          }),
                    style:
                        context.tt.labelSmall?.copyWith(color: p.inkSecondary),
                  ),
                ),
                TextButton(
                  onPressed: () => unawaited(recognizer.cancel()),
                  child: Text(context.t('asr.action.cancel')),
                ),
              ],
            ),
          ],
          if (actions.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.xs),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}
