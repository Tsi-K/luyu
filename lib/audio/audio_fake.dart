import 'dart:async';

import 'package:flutter/foundation.dart';

import 'asr/asr_models.dart';
import 'asr/asr_status.dart';
import 'asr/clip_recognizer.dart';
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
  final ValueNotifier<bool> _paused = ValueNotifier<bool>(false);
  int _token = 0;
  Timer? _timer;
  Completer<void>? _pending;
  int pauseCalls = 0;
  int resumeCalls = 0;
  int stopCalls = 0;

  bool get wasStopped => _stopped;

  @override
  ValueListenable<bool> get playing => _playing;

  @override
  ValueListenable<bool> get paused => _paused;

  Future<void> _hold(int token) {
    if (delay <= Duration.zero) {
      if (token == _token) {
        _playing.value = false;
        _paused.value = false;
      }
      return Future<void>.value();
    }
    final Completer<void> pending = Completer<void>();
    _pending = pending;
    _schedule(token, delay);
    return pending.future;
  }

  void _schedule(int token, Duration wait) {
    _timer?.cancel();
    _timer = Timer(wait, () {
      _timer = null;
      if (token != _token) {
        return;
      }
      _playing.value = false;
      _paused.value = false;
      _finishPending();
    });
  }

  void _finishPending() {
    _timer?.cancel();
    _timer = null;
    final Completer<void>? pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
  }

  Future<void> _startPlayback() async {
    _finishPending();
    final int token = ++_token;
    _paused.value = false;
    _playing.value = true;
    await _hold(token);
  }

  @override
  Future<bool> playAsset(String assetPath) async {
    playedAssets.add(assetPath);
    _stopped = false;
    await _startPlayback();
    return true;
  }

  @override
  Future<void> speak(String text, {double rate = 1.0}) async {
    spoken.add(text);
    _stopped = false;
    await _startPlayback();
  }

  @override
  Future<void> pause() async {
    if (!_playing.value || _paused.value) {
      return;
    }
    pauseCalls += 1;
    _timer?.cancel();
    _timer = null;
    _playing.value = false;
    _paused.value = true;
  }

  @override
  Future<void> resume() async {
    if (!_paused.value) {
      return;
    }
    resumeCalls += 1;
    _paused.value = false;
    if (_pending == null) {
      return;
    }
    _playing.value = true;
    _schedule(_token, delay);
  }

  @override
  Future<void> stop() async {
    _stopped = true;
    stopCalls += 1;
    _token += 1;
    _playing.value = false;
    _paused.value = false;
    _finishPending();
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

/// 端侧离线识别器的 Fake：走 [ClipRecognizer] 路径，不加载模型、不碰 WASM/FFI。
///
/// 供页面测试与上层功能（如语音挑战页的关键词覆盖）使用：
///   - [installed] 控制哪些模型「已下载」，为空时转写返回 null 并报 noModel；
///   - [partialReplies] 会先以 `isFinal: false` 逐条回调，再以 [reply] 回调终稿；
///   - [downloadDelay] / [transcribeDelay] 用来在测试里观察加载中、转写中状态；
///   - [failDownload] / [failPrepare] 模拟失败分支。
class FakeClipRecognizer implements ClipRecognizer {
  FakeClipRecognizer({
    Iterable<String> installed = const <String>[defaultAsrModelId],
    String selectedModelId = defaultAsrModelId,
    this.reply = '欢迎光临吉隆坡',
    this.partialReplies = const <String>[],
    this.downloadDelay = Duration.zero,
    this.transcribeDelay = Duration.zero,
    this.failDownload = false,
    this.failPrepare = false,
    this.supported = true,
  })  : _installed = <String>{...installed},
        _selectedModelId = selectedModelId,
        _status = ValueNotifier<AsrStatus>(
          AsrStatus(
            phase: installed.contains(selectedModelId) ? AsrPhase.ready : AsrPhase.idle,
            modelId: selectedModelId,
            failure: installed.contains(selectedModelId) ? AsrFailureKind.none : AsrFailureKind.noModel,
          ),
        );

  final Set<String> _installed;
  final ValueNotifier<AsrStatus> _status;
  String _selectedModelId;
  bool _listening = false;
  bool _disposed = false;
  int _generation = 0;
  String? _lastFinal;

  final String reply;
  final List<String> partialReplies;
  final Duration downloadDelay;
  final Duration transcribeDelay;
  final bool failDownload;
  final bool failPrepare;

  @override
  final bool supported;

  @override
  ValueListenable<AsrStatus> get status => _status;

  @override
  String get selectedModelId => _selectedModelId;

  @override
  bool get listening => _listening;

  void _set(AsrStatus next) {
    if (!_disposed) {
      _status.value = next;
    }
  }

  @override
  Future<void> loadPreferences() async {
    await Future<void>.delayed(Duration.zero);
  }

  @override
  bool isInstalled(String modelId) => _installed.contains(modelId);

  @override
  Future<bool> probe() => prepare();

  @override
  Future<bool> prepare() async {
    if (!_installed.contains(_selectedModelId)) {
      _set(AsrStatus(modelId: _selectedModelId, failure: AsrFailureKind.noModel));
      return false;
    }
    _set(AsrStatus(phase: AsrPhase.loading, modelId: _selectedModelId));
    await Future<void>.delayed(Duration.zero);
    if (failPrepare) {
      _set(AsrStatus(modelId: _selectedModelId, failure: AsrFailureKind.engineLoad, detail: 'fake load failure'));
      return false;
    }
    _set(AsrStatus(phase: AsrPhase.ready, modelId: _selectedModelId));
    return true;
  }

  @override
  Future<void> selectModel(String modelId) async {
    _selectedModelId = modelId;
    if (_installed.contains(modelId)) {
      await prepare();
    } else {
      _set(AsrStatus(modelId: modelId, failure: AsrFailureKind.noModel));
    }
  }

  @override
  Future<void> downloadModel(String modelId, {bool select = true}) async {
    if (_status.value.phase == AsrPhase.downloading) {
      return;
    }
    _set(AsrStatus(phase: AsrPhase.downloading, modelId: modelId, progress: 0));
    await Future<void>.delayed(downloadDelay);
    if (failDownload) {
      _set(AsrStatus(modelId: modelId, failure: AsrFailureKind.download, detail: 'fake download failure'));
      return;
    }
    _installed.add(modelId);
    if (select) {
      _selectedModelId = modelId;
    }
    _set(AsrStatus(phase: AsrPhase.ready, modelId: _selectedModelId));
  }

  @override
  Future<void> removeModel(String modelId) async {
    _installed.remove(modelId);
    if (_selectedModelId == modelId) {
      _set(AsrStatus(modelId: modelId, failure: AsrFailureKind.noModel));
    }
  }

  @override
  Future<bool> start({
    required void Function(String text, bool isFinal) onText,
  }) async {
    if (!supported) {
      return false;
    }
    _listening = true;
    return true;
  }

  @override
  Future<String?> stop() async {
    _listening = false;
    return _lastFinal;
  }

  @override
  Future<void> cancel() async {
    _generation++;
    _listening = false;
    if (_status.value.phase == AsrPhase.transcribing || _status.value.phase == AsrPhase.loading) {
      _set(AsrStatus(
        phase: _installed.contains(_selectedModelId) ? AsrPhase.ready : AsrPhase.idle,
        modelId: _selectedModelId,
      ));
    }
  }

  @override
  Future<String?> transcribeClip(
    RecordingClip clip, {
    required void Function(String text, bool isFinal) onText,
    String? language,
  }) async {
    final int token = ++_generation;
    if (!_installed.contains(_selectedModelId)) {
      _set(AsrStatus(modelId: _selectedModelId, failure: AsrFailureKind.noModel));
      return null;
    }
    _set(AsrStatus(phase: AsrPhase.transcribing, modelId: _selectedModelId));
    await Future<void>.delayed(transcribeDelay);
    if (token != _generation) {
      return null;
    }
    for (final String partial in partialReplies) {
      onText(partial, false);
      await Future<void>.delayed(Duration.zero);
      if (token != _generation) {
        return null;
      }
    }
    if (reply.isEmpty) {
      _set(AsrStatus(phase: AsrPhase.ready, modelId: _selectedModelId, failure: AsrFailureKind.noSpeech));
      return null;
    }
    _lastFinal = reply;
    onText(reply, true);
    _set(AsrStatus(phase: AsrPhase.ready, modelId: _selectedModelId));
    return reply;
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    _status.dispose();
  }
}
