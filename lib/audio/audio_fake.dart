import 'dart:async';

import 'package:flutter/foundation.dart';

import 'audio_port.dart';
import 'recognizer_port.dart';

/// ============================================================================
/// 录音器的 Fake 实现
/// ============================================================================
/// 用途：单元测试、桌面端演示、没有麦克风的 CI。
/// 行为刻意做得「可预测」：start 立刻进入 recording，stop 立刻给 1.2 秒的片段，
/// play 用定时器模拟 300ms 播放后回到 idle —— 测试里 `pump()` 一次即可推进。
/// ============================================================================

class FakeRecorder implements RecorderPort {
  FakeRecorder({
    this.grantPermission = true,
    this.failOnStart = false,
    this.clipBytes = const <int>[],
    this.clipDuration = const Duration(milliseconds: 1200),
  });

  final bool grantPermission;
  final bool failOnStart;
  final List<int> clipBytes;
  final Duration clipDuration;

  final StreamController<RecorderState> _states =
      StreamController<RecorderState>.broadcast();
  RecorderState _current = RecorderState.idle;
  RecordingClip? _lastClip;
  Timer? _playTimer;
  int _clipSeq = 0;

  @override
  Stream<RecorderState> get state => _states.stream;

  @override
  RecorderState get current => _current;

  RecordingClip? get lastClip => _lastClip;

  void _emit(RecorderState next) {
    _current = next;
    if (!_states.isClosed) {
      _states.add(next);
    }
  }

  @override
  Future<bool> ensurePermission() async {
    if (!grantPermission) {
      _emit(RecorderState.denied);
      return false;
    }
    return true;
  }

  @override
  Future<void> start() async {
    if (_current == RecorderState.recording) {
      return;
    }
    if (!await ensurePermission()) {
      return;
    }
    if (failOnStart) {
      _emit(RecorderState.error);
      return;
    }
    _emit(RecorderState.recording);
  }

  @override
  Future<RecordingClip?> stop() async {
    if (_current != RecorderState.recording) {
      return null;
    }
    _clipSeq += 1;
    _lastClip = RecordingClip(
      id: 'fake-$_clipSeq',
      mime: 'audio/fake',
      duration: clipDuration,
      bytes: clipBytes,
    );
    _emit(RecorderState.recorded);
    return _lastClip;
  }

  @override
  Future<void> play(RecordingClip clip) async {
    _playTimer?.cancel();
    _emit(RecorderState.playing);
    _playTimer = Timer(const Duration(milliseconds: 300), () {
      if (_current == RecorderState.playing) {
        _emit(RecorderState.recorded);
      }
    });
  }

  @override
  Future<void> stopPlayback() async {
    _playTimer?.cancel();
    if (_current == RecorderState.playing) {
      _emit(RecorderState.recorded);
    }
  }

  @override
  Future<void> dispose() async {
    _playTimer?.cancel();
    await _states.close();
  }
}

/// 语音合成 Fake：记录读过的句子，方便断言「点示范音确实调了朗读」。
class FakeSpeechPlayer implements SpeechPlayer {
  FakeSpeechPlayer({this.supportsTts = true, this.delay = Duration.zero});

  @override
  final bool supportsTts;

  /// 模拟播放时长：测试可用它观察「播放中」状态。
  final Duration delay;

  final List<String> spoken = <String>[];
  final List<String> playedAssets = <String>[];
  bool _stopped = false;
  final ValueNotifier<bool> _playing = ValueNotifier<bool>(false);
  int _token = 0;

  bool get wasStopped => _stopped;

  @override
  ValueListenable<bool> get playing => _playing;

  Future<void> _hold(int token) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (token == _token) {
      _playing.value = false;
    }
  }

  @override
  Future<bool> playAsset(String assetPath) async {
    playedAssets.add(assetPath);
    _stopped = false;
    final int token = ++_token;
    _playing.value = true;
    await _hold(token);
    return true;
  }

  @override
  Future<void> speak(String text, {double rate = 1.0}) async {
    spoken.add(text);
    _stopped = false;
    final int token = ++_token;
    _playing.value = true;
    await _hold(token);
  }

  @override
  Future<void> stop() async {
    _stopped = true;
    _token += 1;
    _playing.value = false;
  }
}

/// 语音识别 Fake：默认立刻给一句话；测试可控制是否支持与逐段输出。
class FakeRecognizer implements RecognizerPort {
  FakeRecognizer({
    this.supported = true,
    this.transcripts = const <String>['欢迎来到吉隆坡'],
    this.failOnStart = false,
    this.probeResult = true,
  });

  @override
  final bool supported;

  final bool probeResult;

  final List<String> transcripts;
  final bool failOnStart;

  bool _listening = false;
  String _last = '';
  void Function(String text, bool isFinal)? _onText;

  @override
  bool get listening => _listening;

  @override
  Future<bool> probe() async => supported && probeResult;

  @override
  Future<bool> start({
    required void Function(String text, bool isFinal) onText,
  }) async {
    if (!supported || failOnStart) {
      return false;
    }
    _listening = true;
    _last = '';
    _onText = onText;
    if (transcripts.isNotEmpty) {
      emit(transcripts.first, isFinal: true);
    }
    return true;
  }

  /// 测试模拟中间/最终识别结果。
  void emit(String text, {bool isFinal = true}) {
    _last = text;
    _onText?.call(text, isFinal);
  }

  @override
  Future<String?> stop() async {
    _listening = false;
    final String text = _last.trim();
    return text.isEmpty ? null : text;
  }

  @override
  Future<void> cancel() async {
    _listening = false;
    _last = '';
  }

  @override
  Future<void> dispose() async {
    _listening = false;
  }
}
