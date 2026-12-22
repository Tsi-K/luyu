import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/features/academy/academy_catalog.dart';
import 'package:lvyu/features/academy/academy_models.dart';

/// 听辨门（ttsText）与语音挑战（speaking.targetZh）都必须有随包神经语音，
/// 不能依赖系统 TTS；资源缺失时才会走页面里的兜底分支。
void main() {
  test('学院关卡的听辨与语音挑战示范句全部登记并存在神经语音 mp3', () async {
    final ContentLoadResult result = await ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ).load();
    expect(result.hasErrors, isFalse);
    final Map<String, String> audio = result.bundle.media.audio;
    int checked = 0;
    for (final JourneyNode node in <JourneyNode>[
      ...kJobNodes,
      ...kPlaceNodes,
    ]) {
      for (final JourneyStage stage in node.stages) {
        final bool needsAudio = stage.kind == JourneyStageKind.listening ||
            stage.kind == JourneyStageKind.speaking;
        if (!needsAudio) {
          continue;
        }
        final String id = 'academy.${stage.id}';
        final String? path = audio[id];
        expect(path, isNotNull, reason: '$id 未在 media.json 登记示范音');
        final File file = File(path!);
        expect(file.existsSync(), isTrue, reason: '$id 的音频文件不存在：$path');
        expect(file.lengthSync(), greaterThan(1000), reason: '$id 的音频文件不应为空壳');
        checked += 1;
      }
    }
    expect(checked, 52,
        reason: '13 个核心关卡各有 2 条示范，13 组加练关再各加 2 条，共 52 条');
  });
}
