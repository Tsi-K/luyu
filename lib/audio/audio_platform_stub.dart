import 'audio_fake.dart';
import 'audio_port.dart';

/// ============================================================================
/// 非 Web 平台的占位实现
/// ============================================================================
/// Android / Windows 还没有接 `record` 与 `just_audio`（见 docs/ROADMAP），
/// 先用 Fake 顶上：跟读页可以完整走通「录音 → 回放 → 自评」的交互与测试，
/// 只是声音不会真的进出麦克风。接插件时只改这一个文件。
///
/// 示范音播放器不返回 Fake：桌面端没有语音合成，也没有内置播放器，
/// 若返回 Fake 会让详情页的喇叭「点了有反馈、却没声音」，比直接静默更糟。
/// 这里如实报告不可用，由页面继续显示「暂无示范音」的提示。
/// ============================================================================

RecorderPort createRecorder() => FakeRecorder();

SpeechPlayer createSpeechPlayer() => _UnavailableSpeechPlayer();

class _UnavailableSpeechPlayer implements SpeechPlayer {
  @override
  bool get supportsTts => false;

  @override
  Future<void> speak(String text, {double rate = 1.0}) async {}

  @override
  Future<bool> playAsset(String assetPath) async => false;

  @override
  Future<void> stop() async {}
}
