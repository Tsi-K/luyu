import 'package:flutter/foundation.dart';

/// ============================================================================
/// 录音与示范音端口
/// ============================================================================
/// 页面只依赖这两个接口，不直接碰麦克风 / 语音合成：
///   - Web 用 `dart:js_interop` 包一层浏览器 API（`audio_platform_web.dart`）；
///   - 测试与桌面 / 移动端先用 Fake 顶住（`audio_fake.dart`）；
///   - 后续接 `record` / `just_audio` 插件时，只换工厂实现，页面零改动。
///
/// 之所以先钉端口再写 UI：录音一旦直接写进 Widget，就既没法跑单测，
/// 也没法在没有麦克风的 CI 与桌面环境里演示。
/// ============================================================================

/// 录音器的状态机。
///
/// ```
/// idle ──start──▶ recording ──stop──▶ recorded ──play──▶ playing ──┐
///   ▲                │ denied / error                              │
///   └────────────────┴────────────────────────────────────────────┘
/// ```
enum RecorderState {
  idle,
  requestingPermission,
  denied,
  recording,
  recorded,
  playing,
  error,
}

/// 一段录下来的音频。
///
/// [bytes] 是打分用的 PCM 数据（16kHz WAV 字节）；Web 上由 JS 转成 WAV
/// 一并带回，Fake 录制器为空；
/// Fake 实现会给一段占位字节，测试只关心「有没有、多长」。
class RecordingClip {
  const RecordingClip({
    required this.id,
    required this.mime,
    required this.duration,
    this.bytes = const <int>[],
  });

  final String id;
  final String mime;
  final Duration duration;
  final List<int> bytes;

  bool get isEmpty => duration <= Duration.zero;

  /// 秒数带一位小数，UI 直接展示。
  String get label => '${(duration.inMilliseconds / 1000).toStringAsFixed(1)}s';

  Uint8List get byteData => Uint8List.fromList(bytes);

  @override
  String toString() => 'RecordingClip($id, $mime, $label)';
}

/// 录音器：负责请求权限、录、停、放。
abstract interface class RecorderPort {
  Stream<RecorderState> get state;

  RecorderState get current;

  /// 请求麦克风权限；已经授权过应直接返回 true。
  Future<bool> ensurePermission();

  /// 开始录音。权限未给时不得抛异常，而是进入 [RecorderState.denied]。
  Future<void> start();

  /// 停止并返回这段录音；没录到东西返回 null。
  Future<RecordingClip?> stop();

  /// 回放一段录音。
  Future<void> play(RecordingClip clip);

  Future<void> stopPlayback();

  Future<void> dispose();
}

/// 示范音播放器：首版用浏览器 / 系统的语音合成读句子，音频文件到位后再换。
abstract interface class SpeechPlayer {
  bool get supportsTts;

  /// 是否正在出声（示范音或朗读）。界面用它显示「播放中」动效。
  ///
  /// 句子的播放可能持续数秒，[speak] / [playAsset] 的 Future 在声音播完
  /// （或失败、被下一次播放打断）时才完成，页面据此点亮动效。
  ValueListenable<bool> get playing;

  /// 当前是否停在暂停位置；暂停期间 [playing] 为 false，但播放会话仍保留，
  /// 调用 [resume] 会从原位置继续，不会从头重读。
  ValueListenable<bool> get paused;

  Future<void> speak(String text, {double rate = 1.0});

  /// 播放一条已登记在 `media.json` 里的示范音。
  ///
  /// 资源缺失、格式不支持、浏览器拒绝播放都返回 false，由调用方回退到
  /// [speak]（浏览器语音合成）。页面不关心音频来自 mp3 还是 TTS。
  Future<bool> playAsset(String assetPath);

  /// 暂停当前示范音（TTS 或音频素材）。只在正在出声时生效，重复调用无副作用。
  Future<void> pause();

  /// 从暂停位置继续当前示范音；没有暂停会话时无副作用。
  Future<void> resume();

  /// 停止并清空当前播放（包括暂停中的会话）。
  Future<void> stop();
}
