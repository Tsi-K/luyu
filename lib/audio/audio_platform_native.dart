import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'audio_fake.dart';
import 'audio_port.dart';

/// ============================================================================
/// Android / iOS 的原生实现（桌面端仍是占位）
/// ============================================================================
/// - 示范音：`audioplayers` 播 `assets/audio/*.mp3`，缺文件返回 false 让页面回退 TTS；
/// - 语音合成：`flutter_tts`（系统 TTS，offline 可用）；
/// - 录音：`record`，写临时目录的 **16kHz 单声道 WAV**（跟读评分要 PCM），
///   回放用同一个 `audioplayers`；WAV 字节留在 `RecordingClip.bytes` 里直接打分。
///
/// 桌面端（Windows/macOS/Linux）暂时仍返回占位实现：不是不能做，而是首版
/// 只在 Web 与移动端承诺「说得出、听得见」，桌面端保持「看得清、点得动」。
/// ============================================================================

bool get _isMobile =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

RecorderPort createRecorder() => _isMobile ? _NativeRecorder() : FakeRecorder();

SpeechPlayer createSpeechPlayer() =>
    _isMobile ? _NativeSpeech() : _UnavailableSpeech();

class _UnavailableSpeech implements SpeechPlayer {
  @override
  bool get supportsTts => false;

  @override
  Future<void> speak(String text, {double rate = 1.0}) async {}

  @override
  Future<bool> playAsset(String assetPath) async => false;

  @override
  Future<void> stop() async {}
}

class _NativeRecorder implements RecorderPort {
  final StreamController<RecorderState> _ctl =
      StreamController<RecorderState>.broadcast();
  final Stopwatch _watch = Stopwatch();
  AudioRecorder? _rec;
  AudioPlayer? _player;
  StreamSubscription<RecordState>? _sub;
  RecorderState _state = RecorderState.idle;
  String? _path;

  /// 插件对象按需创建：widget 测试在桌面 VM 上会走到这里，构造时不能碰
  /// platform channel，否则会抛 MissingPluginException。
  void _ensure() {
    if (_rec != null) {
      return;
    }
    final AudioRecorder rec = AudioRecorder();
    _rec = rec;
    _sub = rec.onStateChanged().listen(_onState, onError: (_) {});
    _player = AudioPlayer();
  }

  @override
  Stream<RecorderState> get state => _ctl.stream;

  @override
  RecorderState get current => _state;

  void _set(RecorderState next) {
    if (_state == next) {
      return;
    }
    _state = next;
    _ctl.add(next);
  }

  void _onState(RecordState s) {
    if (s == RecordState.record) {
      _set(RecorderState.recording);
    }
  }

  @override
  Future<bool> ensurePermission() async {
    _set(RecorderState.requestingPermission);
    try {
      _ensure();
      final bool ok = await _rec!.hasPermission();
      _set(ok ? RecorderState.idle : RecorderState.denied);
      return ok;
    } on Object {
      _set(RecorderState.denied);
      return false;
    }
  }

  @override
  Future<void> start() async {
    if (!await ensurePermission()) {
      return;
    }
    try {
      _ensure();
      final Directory dir = await getTemporaryDirectory();
      final String path =
          '${dir.path}/luyu_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _rec!.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );
      _path = path;
      _watch
        ..reset()
        ..start();
      _set(RecorderState.recording);
    } on Object {
      _set(RecorderState.error);
    }
  }

  @override
  Future<RecordingClip?> stop() async {
    if (!_watch.isRunning) {
      return null;
    }
    _watch.stop();
    final Duration duration = _watch.elapsed;
    try {
      final String? path = await _rec!.stop();
      final String id = path ?? _path ?? '';
      if (id.isEmpty) {
        _set(RecorderState.idle);
        return null;
      }
      _set(RecorderState.recorded);
      Uint8List? bytes;
      try {
        bytes = await File(id).readAsBytes();
      } on Object {}
      return RecordingClip(
        id: id,
        mime: 'audio/wav',
        duration: duration,
        bytes: bytes ?? const <int>[],
      );
    } on Object {
      _set(RecorderState.error);
      return null;
    }
  }

  @override
  Future<void> play(RecordingClip clip) async {
    if (clip.id.isEmpty) {
      return;
    }
    try {
      _ensure();
      final AudioPlayer player = _player!;
      await player.stop();
      await player.play(DeviceFileSource(clip.id));
      _set(RecorderState.playing);
      player.onPlayerComplete.first.then((_) {
        if (_state == RecorderState.playing) {
          _set(RecorderState.recorded);
        }
      });
    } on Object {
      _set(RecorderState.error);
    }
  }

  @override
  Future<void> stopPlayback() async {
    try {
      await _player?.stop();
    } on Object {}
    if (_state == RecorderState.playing) {
      _set(RecorderState.recorded);
    }
  }

  @override
  Future<void> dispose() async {
    await _sub?.cancel();
    await _ctl.close();
    try {
      await _rec?.dispose();
      await _player?.dispose();
    } on Object {}
  }
}

class _NativeSpeech implements SpeechPlayer {
  FlutterTts? _tts;
  AudioPlayer? _player;
  bool _init = false;

  Future<void> _ensureTts() async {
    if (_init) {
      return;
    }
    _init = true;
    try {
      final FlutterTts tts = FlutterTts();
      _tts = tts;
      await tts.setLanguage('zh-CN');
      await tts.setPitch(1.0);
      await tts.setVolume(1.0);
      await tts.awaitSpeakCompletion(true);
    } on Object {}
  }

  @override
  bool get supportsTts => true;

  @override
  Future<void> speak(String text, {double rate = 1.0}) async {
    await _ensureTts();
    await stop();
    try {
      // FlutterTts 的 rate 是 0–1，0.5 接近自然语速。
      await _tts?.setSpeechRate((0.5 * rate).clamp(0.2, 0.8));
      await _tts?.speak(text);
    } on Object {}
  }

  @override
  Future<bool> playAsset(String assetPath) async {
    final String rel = assetPath.replaceFirst(RegExp(r'^assets/'), '');
    if (rel.isEmpty) {
      return false;
    }
    try {
      await stop();
      await (_player ??= AudioPlayer()).play(AssetSource(rel));
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts?.stop();
    } on Object {}
    try {
      await _player?.stop();
    } on Object {}
  }
}
