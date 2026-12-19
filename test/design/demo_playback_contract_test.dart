import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 所有示范音入口都必须经过 `SpeechPlaybackToggle`（统一暂停 / 继续状态机）。
/// 这里锁住清单，避免以后新增一个直接调用 speaker.speak 的按钮却没有暂停。
void main() {
  test('所有示范音界面都接入统一的可暂停按钮', () {
    const List<String> files = <String>[
      'lib/features/detail/content_detail_page.dart',
      'lib/features/follow_read/follow_read_bar.dart',
      'lib/features/practice/guide_practice_page.dart',
      'lib/features/practice/random_qa_page.dart',
      'lib/features/academy/stage_player_page.dart',
      'lib/features/academy/foundation_pages.dart',
      'lib/features/academy/review_page.dart',
    ];
    for (final String path in files) {
      final String source = File(path).readAsStringSync();
      expect(source, contains('SpeechPlaybackToggle('),
          reason: '$path 的示范音入口必须使用统一的暂停 / 继续按钮');
      expect(source, contains('speech_playback_toggle.dart'),
          reason: '$path 应引用统一播放状态机');
      expect(source, isNot(contains('valueListenable: context.speech.playing')),
          reason: '$path 不应再各自监听全局播放态导致多个按钮同时变「播放中」');
    }
  });

  test('播放器端口与实现都提供 pause / resume，浏览器桥与 Windows 子进程已接控制命令', () {
    final String port = File('lib/audio/audio_port.dart').readAsStringSync();
    expect(port, contains('ValueListenable<bool> get paused;'));
    expect(port, contains('Future<void> pause();'));
    expect(port, contains('Future<void> resume();'));
    final String native =
        File('lib/audio/audio_platform_native.dart').readAsStringSync();
    expect(native, contains('Future<void> pause() async {'));
    expect(native, contains('Future<void> resume() async {'));
    // Windows 同时拥有系统 TTS 后端与随包 mp3 的 AudioPlayer。暂停 / 继续
    // 只有在 Windows TTS 真的在播 / 暂停时才能走它，否则 mp3 会永远点不到。
    expect(native, contains('if (windows != null && windows.isPlaying)'));
    expect(native, contains('if (windows != null && windows.isPaused)'));
    expect(
      native,
      isNot(contains('if (windows != null) {\n      if (!windows.isPlaying)')),
      reason: 'Windows 后端存在时不能提前 return，必须继续检查 _assetActive',
    );
    final String windows =
        File('lib/audio/windows_speech.dart').readAsStringSync();
    expect(windows, contains('Future<void> pause() async {'));
    expect(windows, contains('Future<void> resume() async {'));
    expect(windows, contains("writeln('PAUSE')"));
    expect(windows, contains("writeln('RESUME')"));
  });
}
