import 'audio_fake.dart';
import 'audio_port.dart';

/// ============================================================================
/// 非 Web 平台的占位实现
/// ============================================================================
/// Android / Windows 还没有接 `record` 与 `just_audio`（见 docs/ROADMAP），
/// 先用 Fake 顶上：跟读页可以完整走通「录音 → 回放 → 自评」的交互与测试，
/// 只是声音不会真的进出麦克风。接插件时只改这一个文件。
/// ============================================================================

RecorderPort createRecorder() => FakeRecorder();

SpeechPlayer createSpeechPlayer() => FakeSpeechPlayer();
