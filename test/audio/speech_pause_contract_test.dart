import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 浏览器桥只有 package:web / JS 互操作，普通 VM 测试无法真实加载；
/// 这里锁住暂停 / 继续 / 停止的导出与实现，真实扬声器行为由 Web 构建后验收。
void main() {
  test('浏览器语音桥暴露 TTS 与音频素材的暂停、继续并让 stop 结束在途 Promise', () {
    final String js = File('web/luyu_audio.js').readAsStringSync();
    for (final String token in <String>[
      'function pauseTts',
      'function resumeTts',
      'function pauseAsset',
      'function resumeAsset',
      'pauseTts: pauseTts',
      'resumeTts: resumeTts',
      'pauseAsset: pauseAsset',
      'resumeAsset: resumeAsset',
      'speechSynthesis.pause()',
      'speechSynthesis.resume()',
    ]) {
      expect(js, contains(token), reason: 'luyu_audio.js 缺少 $token');
    }
    expect(js, contains('assetFinish(false)'),
        reason: '停止示范音时必须结束在途的 playUrl Promise');
    expect(js, contains('ttsFinish(false)'),
        reason: '停止 TTS 时必须结束在途的 tts Promise');
  });
}
