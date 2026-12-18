import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'audio_fake.dart';
import 'audio_port.dart';
import 'windows_speech.dart';

/// ============================================================================
/// Android / iOS / Windows / macOS / Linux 的原生实现
/// ============================================================================
/// - 示范音：`audioplayers` 播 `assets/audio/*.mp3`，缺文件返回 false 让页面回退 TTS；
/// - 语音合成：`flutter_tts`（系统 TTS，离线可用）；
/// - 录音：`record`，写临时目录的 **16kHz 单声道 WAV**（跟读评分要 PCM），
///   回放用同一个 `audioplayers`；WAV 字节留在 `RecordingClip.bytes` 里直接打分。
///
/// 桌面端与移动端共用这一套；w11 起桌面不再走占位实现。
/// widget 测试环境（FLUTTER_TEST）仍注入 Fake，避免测试碰 platform channel。
/// ============================================================================

bool get _isWidgetTest =>
    !kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true';

RecorderPort createRecorder() =>
    _isWidgetTest ? FakeRecorder() : _NativeRecorder();

SpeechPlayer createSpeechPlayer() =>
    _isWidgetTest ? _UnavailableSpeech() : _NativeSpeech();

class _UnavailableSpeech implements SpeechPlayer {
  final ValueNotifier<bool> _playing = ValueNotifier<bool>(false);

  @override
  bool get supportsTts => false;

  @override
  ValueListenable<bool> get playing => _playing;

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
  RecorderState _state = RecorderState.idle;
  String? _path;

  /// 每次 start / stop / dispose 都递增。异步的权限返回、目录读取或底层
  /// `start` 返回后若令牌已变，说明期间被取消，必须立刻回滚底层录音，
  /// 不能把麦克风留在后台一直占用。
  int _op = 0;

  /// 插件对象按需创建：widget 测试在桌面 VM 上会走到这里，构造时不能碰
  /// platform channel，否则会抛 MissingPluginException。
  void _ensure() {
    if (_rec != null) {
      return;
    }
    final AudioRecorder rec = AudioRecorder();
    _rec = rec;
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
    if (!_ctl.isClosed) {
      _ctl.add(next);
    }
  }

  @override
  Future<bool> ensurePermission() async {
    _set(RecorderState.requestingPermission);
    try {
      _ensure();
      final bool ok = await _rec!.hasPermission();
      if (_state == RecorderState.requestingPermission) {
        _set(ok ? RecorderState.idle : RecorderState.denied);
      }
      return ok;
    } on Object {
      if (_state == RecorderState.requestingPermission) {
        _set(RecorderState.denied);
      }
      return false;
    }
  }

  @override
  Future<void> start() async {
    // 已在录或正在等权限时重复点击，不叠加第二次启动。
    if (_state == RecorderState.recording ||
        _state == RecorderState.requestingPermission) {
      return;
    }
    final int op = ++_op;
    _set(RecorderState.requestingPermission);
    try {
      _ensure();
      final bool granted = await _rec!.hasPermission();
      if (op != _op) {
        return;
      }
      if (!granted) {
        _set(RecorderState.denied);
        return;
      }
      try {
        await _player?.stop();
      } on Object {}
      if (op != _op) {
        return;
      }
      final Directory dir = await getTemporaryDirectory();
      final String path =
          '${dir.path}/luyu_${DateTime.now().millisecondsSinceEpoch}.wav';
      if (op != _op) {
        return;
      }
      await _rec!.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          // 录音期间不申请音频焦点，也不让 record 去拉蓝牙 SCO / 通信设备。
          // 默认 manageBluetooth=true 会调 startBluetoothSco 或
          // setCommunicationDevice，一些手机会因此进入通话音频状态；
          // 停止路径稍有遗漏，麦克风和通话状态就会一直挂着。
          // 显式指定 mic，避免个别机型把 defaultSource 解析成通话录音源。
          audioInterruption: AudioInterruptionMode.none,
          androidConfig: AndroidRecordConfig(
            manageBluetooth: false,
            audioSource: AndroidAudioSource.mic,
          ),
        ),
        path: path,
      );
      if (op != _op) {
        // 启动途中被 stop() / dispose() 取消：底层可能已经打开麦克风，
        // 这里兜底关掉，状态保持取消时设置的 idle。
        try {
          await _rec!.stop();
        } on Object {}
        return;
      }
      _path = path;
      _watch
        ..reset()
        ..start();
      _set(RecorderState.recording);
    } on Object {
      if (op == _op) {
        _watch.stop();
        _set(RecorderState.error);
        try {
          await _rec?.stop();
        } on Object {}
      }
    }
  }

  @override
  Future<RecordingClip?> stop() async {
    // 让仍在等权限 / 启动中的 start() 失效；它恢复后会自行回滚并退出。
    _op++;
    if (_state == RecorderState.requestingPermission) {
      _set(RecorderState.idle);
      return null;
    }
    if (_state != RecorderState.recording) {
      return null;
    }
    _watch.stop();
    final Duration duration = _watch.elapsed;
    try {
      final String? path = await _rec!.stop();
      final String id = path ?? _path ?? '';
      _path = null;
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
    _op++;
    if (_state == RecorderState.recording) {
      _watch.stop();
      try {
        await _rec?.stop();
      } on Object {}
    }
    _set(RecorderState.idle);
    if (!_ctl.isClosed) {
      await _ctl.close();
    }
    try {
      await _rec?.dispose();
      await _player?.dispose();
    } on Object {}
  }
}

class _NativeSpeech implements SpeechPlayer {
  _NativeSpeech() {
    // Windows 桌面不实例化 flutter_tts：其 4.2.5 的 WinRT 分支在
    // awaitSpeakCompletion(true) 后调用 stop() 会空指针崩溃（0xC0000005）。
    // 改为系统 PowerShell + System.Speech 子进程朗读，见 windows_speech.dart。
    if (!kIsWeb && Platform.isWindows) {
      _windowsSpeech = WindowsSpeechBackend(
        onPlayingChanged: (bool value) {
          _playing.value = value;
        },
      );
    }
  }

  FlutterTts? _tts;
  AudioPlayer? _player;
  WindowsSpeechBackend? _windowsSpeech;
  bool _init = false;
  final ValueNotifier<bool> _playing = ValueNotifier<bool>(false);
  int _token = 0;
  Completer<void>? _assetDone;

  @override
  ValueListenable<bool> get playing => _playing;

  void _setPlaying(bool value, int token) {
    if (_token == token) {
      _playing.value = value;
    }
  }

  Future<void> _ensureTts() async {
    if (_init || _windowsSpeech != null) {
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
    final WindowsSpeechBackend? windows = _windowsSpeech;
    if (windows != null) {
      final String clean = text.trim();
      if (clean.isEmpty) {
        return;
      }
      await stop();
      await windows.speak(clean, rate: rate);
      return;
    }
    await _ensureTts();
    await stop();
    // stop() 自己会递增 _token；令牌必须在它之后取，否则自然播完时
    // _setPlaying(false, token) 会因令牌过期被忽略，播放态永远停在「播放中」。
    final int token = _token;
    _playing.value = true;
    try {
      // FlutterTts 的 rate 是 0–1，0.5 接近自然语速。
      await _tts?.setSpeechRate((0.5 * rate).clamp(0.2, 0.8));
      await _tts?.speak(text);
    } on Object {
    } finally {
      _setPlaying(false, token);
    }
  }

  @override
  Future<bool> playAsset(String assetPath) async {
    final String rel = assetPath.replaceFirst(RegExp(r'^assets/'), '');
    if (rel.isEmpty) {
      return false;
    }
    try {
      await stop();
      // 同上：先 stop() 再取令牌，保证播完后能把 playing 复位。
      final int token = _token;
      final AudioPlayer player = _player ??= AudioPlayer();
      final Completer<void> done = Completer<void>();
      _assetDone = done;
      final StreamSubscription<void> sub = player.onPlayerComplete.listen((_) {
        if (!done.isCompleted) {
          done.complete();
        }
      });
      _playing.value = true;
      try {
        await player.play(AssetSource(rel));
        // 等播完或被 stop() 打断，播放动效才能跟着声音结束。
        await done.future;
      } finally {
        await sub.cancel();
        if (identical(_assetDone, done)) {
          _assetDone = null;
        }
        _setPlaying(false, token);
      }
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    _token += 1;
    _playing.value = false;
    final Completer<void>? done = _assetDone;
    _assetDone = null;
    if (done != null && !done.isCompleted) {
      done.complete();
    }
    try {
      await _tts?.stop();
    } on Object {}
    try {
      await _windowsSpeech?.stop();
    } on Object {}
    try {
      await _player?.stop();
    } on Object {}
  }
}
