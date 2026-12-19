import 'package:flutter/material.dart';

import '../../audio/asr/asr_status.dart';
import '../../audio/asr/clip_recognizer.dart';
import '../../audio/audio_scope.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../tokens.dart';

/// 没有下载离线识别模型时，在口语练习旁给出明确但不挡路的提醒。
///
/// 模型缺失不会阻止听示范、录音、回放和自评，因此这里不弹窗：只说明现在还能做什么、
/// 少了什么，以及一个能直接打开模型管理页的入口。识别关闭、旧识别器或模型已安装时
/// 自动隐藏，避免在不需要模型的页面制造焦虑。
class AsrModelReminder extends StatelessWidget {
  const AsrModelReminder({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final Object? rawRecognizer = AudioScope.maybeOf(context)?.recognizer;
    final ClipRecognizer? recognizer =
        rawRecognizer is ClipRecognizer ? rawRecognizer : null;
    if (recognizer == null || !context.settings.recognitionEnabled) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<AsrStatus>(
      valueListenable: recognizer.status,
      builder: (BuildContext context, AsrStatus status, Widget? _) {
        final bool installed = recognizer.isInstalled(recognizer.selectedModelId);
        if (installed) {
          return const SizedBox.shrink();
        }
        final AppPalette p = context.palette;
        final Color tint = p.warning;
        return Container(
          key: const ValueKey<String>('asr.reminder'),
          width: double.infinity,
          padding: EdgeInsets.all(compact ? AppSpace.sm : AppSpace.md),
          decoration: BoxDecoration(
            color: fade(tint, p.isDark ? 0.13 : 0.09),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: fade(tint, p.isDark ? 0.34 : 0.24),
              width: AppStroke.hair,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.online_prediction_rounded,
                      size: 17,
                      color: p.isDark ? p.warning : const Color(0xFF8A5A00),
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          context.t('asr.reminder.title'),
                          style: context.tt.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          context.t('asr.reminder.body'),
                          style: context.tt.bodySmall?.copyWith(
                            color: p.inkSecondary,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: const ValueKey<String>('asr.reminder.action'),
                  onPressed: () => Routes.openAsrModels(context),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: Text(context.t('asr.reminder.action')),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.sm,
                      vertical: 4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
