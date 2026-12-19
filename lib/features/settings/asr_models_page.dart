import 'package:flutter/material.dart';

import '../../audio/asr/clip_recognizer.dart';
import '../../audio/audio_scope.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import 'asr_model_panel.dart';

/// 语音模型专页：只做一件小事——下载、切换或删除离线识别模型。
///
/// 从口语练习的缺模型提醒直接进来，省去在设置长页里找「离线识别模型」的步骤。
/// 朗读示范音是随包 mp3，不需要模型；模型只负责把录音转成文字。
class AsrModelsPage extends StatelessWidget {
  const AsrModelsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ClipRecognizer? recognizer = AudioScope.maybeOf(context)?.recognizer
        is ClipRecognizer
        ? AudioScope.of(context).recognizer as ClipRecognizer
        : null;
    return Scaffold(
      backgroundColor: context.palette.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('asr.models.pageTitle'),
              subtitle: context.t('asr.models.pageSubtitle'),
              back: true,
            ),
            Expanded(
              child: ContentFrame(
                maxWidth: 760,
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.sm,
                  AppSpace.page,
                  AppSpace.x3l,
                ),
                child: ListView(
                  padding: EdgeInsets.zero,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  children: <Widget>[
                    AppCard(
                      padding: const EdgeInsets.all(AppSpace.lg),
                      child: recognizer == null
                          ? Text(
                              context.t('asr.model.hint'),
                              style: context.tt.bodySmall?.copyWith(
                                color: context.palette.inkSecondary,
                                height: 1.6,
                              ),
                            )
                          : OnDeviceAsrModelPanel(recognizer: recognizer),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
