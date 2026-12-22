import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'audio_port.dart';

/// ============================================================================
/// Web 实现：调用 web/lvyu_audio.js 暴露的 window.lvyuAudio
/// ============================================================================
/// 只在 Web 编译时被选中（见 audio_factory.dart 的条件导出）。
/// 页面侧完全不知道这里存在，仍只看到 RecorderPort / SpeechPlayer。
/// ============================================================================

JSObject? _apiObject() {
  try {
    final JSAny? raw = globalContext.getProperty('lvyuAudio'.toJS);
    if (raw is JSObject) {
      return raw;
    }
  } catch (_) {
    // 脚本没加载或环境不支持时静默降级。
  }
  return null;
}

class _Api {
  _Api(this.raw);

  final JSObject raw;

  /// 调一个返回 Promise 的方法，等待并把结果转成 Dart 值。
  ///
  /// 浏览器侧拒绝（权限被拒、设备被占用、浏览器不支持）时 JS 会 throw 或
  /// reject Promise；这里统一收敛成 null，由调用方降级成「不可用」状态，
  /// 不让异常冒到 UI 层变成红屏。
  Future<Object?> call(String name, [JSAny? arg1, JSAny? arg2]) async {
    try {
      final JSAny? res;
      if (arg2 != null) {
        res = raw.callMethod<JSAny?>(name.toJS, arg1, arg2);
      } else if (arg1 != null) {
        res = raw.callMethod<JSAny?>(name.toJS, arg1);
      } else {
        res = raw.callMethod<JSAny?>(name.toJS);
      }
      if (res is JSPromise<JSAny?>) {
        final JSAny? value = await res.toDart;
        return value?.dartify();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// 调一个不关心返回值的同步方法。
  void fire(String name, [JSAny? arg1, JSAny? arg2]) {
    raw.callMethod<JSAny?>(name.toJS, arg1, arg2);
  }

  bool supported(String key) {
    try {
      final JSAny? flags = raw.getProperty('supported'.toJS);
      if (flags is! JSObject) {
        return false;
      }
      final JSAny? flag = flags.getProperty(key.toJS);
      if (flag is JSBoolean) {
        return flag.toDart;
      }
    } catch (_) {}
    return false;
  }
}

class WebRecorder implements RecorderPort {
  final StreamController<RecorderState> _states =
      StreamController<RecorderState>.broadcast();
  RecorderState _current = RecorderState.idle;
  Timer? _playbackTimer;

  /// 这次录音走的是 PCM→WAV 通道（跟读评分要），还是 MediaRecorder 兜底。
  bool _pcm = false;

  _Api? get _api {
    final JSObject? raw = _apiObject();
    return raw == null ? null : _Api(raw);
  }

  @override
  Stream<RecorderState> get state => _states.stream;

  @override
  RecorderState get current => _current;

  void _emit(RecorderState next) {
    _current = next;
    if (!_states.isClosed) {
      _states.add(next);
    }
  }

  @override
  Future<bool> ensurePermission() async {
    final _Api? api = _api;
    if (api == null) {
      _emit(RecorderState.denied);
      return false;
    }
    final bool ok = await api.call('ensurePermission') == true;
    if (!ok) {
      _emit(RecorderState.denied);
    }
    return ok;
  }

  @override
  Future<void> start() async {
    final _Api? api = _api;
    if (api == null) {
      _emit(RecorderState.denied);
      return;
    }
    _emit(RecorderState.requestingPermission);
    _pcm = await api.call('startPcm') == true;
    final bool ok = _pcm || await api.call('start') == true;
    if (!_states.isClosed) {
      _emit(ok ? RecorderState.recording : RecorderState.denied);
    }
  }

  @override
  Future<RecordingClip?> stop() async {
    final _Api? api = _api;
    if (api == null) {
      return null;
    }
    final Object? result = await api.call(_pcm ? 'stopPcm' : 'stop');
    if (result is! Map) {
      return null;
    }
    final String id = result['id'] as String? ?? '';
    final num seconds = result['duration'] as num? ?? 0;
    Uint8List? bytes;
    if (_pcm) {
      final String b64 = result['base64'] as String? ?? '';
      if (b64.isEmpty) {
        _emit(RecorderState.error);
        return null;
      }
      try {
        bytes = base64Decode(b64);
      } on FormatException {
        _emit(RecorderState.error);
        return null;
      }
    }
    final RecordingClip clip = RecordingClip(
      id: id,
      mime: _pcm ? 'audio/wav' : 'audio/webm',
      duration: Duration(milliseconds: (seconds * 1000).round()),
      bytes: bytes ?? const <int>[],
    );
    _emit(RecorderState.recorded);
    return clip;
  }

  @override
  Future<void> play(RecordingClip clip) async {
    final _Api? api = _api;
    if (api == null) {
      return;
    }
    _playbackTimer?.cancel();
    api.fire('play', clip.id.toJS);
    _emit(RecorderState.playing);
    _playbackTimer = Timer(clip.duration, () {
      if (!_states.isClosed && _current == RecorderState.playing) {
        _emit(RecorderState.recorded);
      }
    });
  }

  @override
  Future<void> stopPlayback() async {
    _playbackTimer?.cancel();
    final _Api? api = _api;
    if (api != null) {
      api.fire('stopBlob');
    }
    if (_current == RecorderState.playing) {
      _emit(RecorderState.recorded);
    }
  }

  @override
  Future<void> dispose() async {
    _playbackTimer?.cancel();
    final _Api? api = _api;
    if (api != null) {
      api.fire('stopBlob');
    }
    await _states.close();
  }
}

class WebSpeechPlayer implements SpeechPlayer {
  final ValueNotifier<bool> _playing = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _paused = ValueNotifier<bool>(false);
  int _token = 0;

  @override
  ValueListenable<bool> get playing => _playing;

  @override
  ValueListenable<bool> get paused => _paused;

  @override
  bool get supportsTts {
    final JSObject? raw = _apiObject();
    return raw != null && _Api(raw).supported('tts');
  }

  int _begin() {
    final int token = ++_token;
    _paused.value = false;
    _playing.value = true;
    return token;
  }

  void _end(int token) {
    if (token == _token) {
      _playing.value = false;
      _paused.value = false;
    }
  }

  @override
  Future<void> speak(String text, {double rate = 1.0}) async {
    final JSObject? raw = _apiObject();
    if (raw == null) {
      return;
    }
    final int token = _begin();
    try {
      // JS 侧返回 Promise，朗读结束 / 出错 / 被取消时才 resolve。
      await _Api(raw).call('tts', text.toJS, rate.toJS);
    } finally {
      _end(token);
    }
  }

  @override
  Future<bool> playAsset(String assetPath) async {
    final JSObject? raw = _apiObject();
    if (raw == null) {
      return false;
    }
    // Flutter Web 把声明的 assets 再挂到 `assets/` 下：
    // `assets/audio/x.mp3`（pubspec key）→ 实际 URL `assets/assets/audio/x.mp3`。
    final String url = 'assets/$assetPath';
    final int token = _begin();
    try {
      return await _Api(raw).call('playUrl', url.toJS) == true;
    } finally {
      _end(token);
    }
  }

  @override
  Future<void> pause() async {
    if (!_playing.value || _paused.value) {
      return;
    }
    _playing.value = false;
    _paused.value = true;
    final JSObject? raw = _apiObject();
    if (raw == null) {
      return;
    }
    final _Api api = _Api(raw);
    api.fire('pauseTts');
    api.fire('pauseAsset');
  }

  @override
  Future<void> resume() async {
    if (!_paused.value) {
      return;
    }
    _paused.value = false;
    _playing.value = true;
    final JSObject? raw = _apiObject();
    if (raw == null) {
      return;
    }
    final _Api api = _Api(raw);
    api.fire('resumeTts');
    api.fire('resumeAsset');
  }

  @override
  Future<void> stop() async {
    _token += 1;
    _playing.value = false;
    _paused.value = false;
    final JSObject? raw = _apiObject();
    if (raw != null) {
      _Api(raw).fire('stopTts');
      _Api(raw).fire('stopAsset');
    }
  }
}

RecorderPort createRecorder() => WebRecorder();

SpeechPlayer createSpeechPlayer() => WebSpeechPlayer();
