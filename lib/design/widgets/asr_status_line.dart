import 'package:flutter/material.dart';

import '../../audio/asr/asr_models.dart';
import '../../audio/asr/asr_status.dart';
import '../../audio/asr/clip_recognizer.dart';
import '../../core/app_scope.dart';
import '../tokens.dart';

/// 把识别失败类型映射到界面文案 key（三语都在 strings.dart 里）。
String asrFailureMessageKey(AsrFailureKind kind) {
  switch (kind) {
    case AsrFailureKind.none:
      return '';
    case AsrFailureKind.noModel:
      return 'asr.error.noModel';
    case AsrFailureKind.download:
      return 'asr.error.download';
    case AsrFailureKind.checksum:
      return 'asr.error.checksum';
    case AsrFailureKind.storage:
      return 'asr.error.storage';
    case AsrFailureKind.unsupported:
      return 'asr.error.unsupported';
    case AsrFailureKind.engineLoad:
      return 'asr.error.engineLoad';
    case AsrFailureKind.decode:
      return 'asr.error.decode';
    case AsrFailureKind.noSpeech:
      return 'asr.error.noSpeech';
    case AsrFailureKind.cancelled:
      return 'asr.error.cancelled';
  }
}

/// 当前识别状态的一句话说明（下载 / 加载 / 转写 / 失败）；空闲或就绪时返回 null。
String? asrStatusMessage(BuildContext context, AsrStatus status) {
  switch (status.phase) {
    case AsrPhase.preparing:
    case AsrPhase.loading:
      return context.t('asr.status.loading');
    case AsrPhase.downloading:
      final double? progress = status.progress;
      if (progress == null) {
        return context.t('asr.status.connecting');
      }
      final AsrModelSpec? spec =
          status.modelId == null ? null : asrModelById(status.modelId!);
      final int totalMb = spec == null ? 0 : asrMegabytes(spec.totalBytes);
      final int receivedMb = (progress.clamp(0.0, 1.0) * totalMb).round();
      return context.tn('asr.status.downloading', <String, String>{
        'pct': '${(progress.clamp(0.0, 1.0) * 100).round()}',
        'received': '$receivedMb',
        'total': '$totalMb',
      });
    case AsrPhase.transcribing:
      return context.t('asr.status.transcribing');
    case AsrPhase.idle:
    case AsrPhase.ready:
      if (status.hasFailure) {
        return context.t(asrFailureMessageKey(status.failure));
      }
      return null;
  }
}

/// 监听端侧识别器状态并显示进度 / 错误的小组件。
///
/// 识别文字本身由页面通过 `onText` 回调回填；这里只负责「正在做什么」。
/// 空闲 / 就绪且没有错误时完全不占位。
class AsrStatusLine extends StatelessWidget {
  const AsrStatusLine({
    super.key,
    required this.recognizer,
    this.center = false,
    this.textStyle,
  });

  final ClipRecognizer recognizer;

  /// 是否居中（口语练习运行中界面用居中排版）。
  final bool center;

  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AsrStatus>(
      valueListenable: recognizer.status,
      builder: (BuildContext context, AsrStatus status, Widget? _) {
        final String? message = asrStatusMessage(context, status);
        if (message == null) {
          return const SizedBox.shrink();
        }
        final AppPalette p = context.palette;
        final bool failed = status.hasFailure && !status.busy;
        final TextStyle style =
            (textStyle ?? context.tt.labelSmall ?? const TextStyle()).copyWith(
          color: failed ? p.inkSecondary : p.inkMuted,
          height: 1.5,
        );
        final Widget leading;
        if (status.busy) {
          leading = SizedBox(
            width: 12,
            height: 12,
            child:
                CircularProgressIndicator(strokeWidth: 1.8, color: p.primary),
          );
        } else {
          leading =
              Icon(Icons.info_outline_rounded, size: 15, color: p.inkMuted);
        }
        final Widget row = Row(
          mainAxisSize: center ? MainAxisSize.min : MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: leading,
            ),
            const SizedBox(width: AppSpace.sm),
            Flexible(child: Text(message, style: style)),
          ],
        );
        if (center) {
          return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[row]);
        }
        return row;
      },
    );
  }
}
