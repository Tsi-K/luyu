import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'recognizer_port.dart';

/// 基于 speech_to_text 插件的真实实现。
///
/// 所有平台失败都收敛为「返回 false / null」，不让页面因为缺识别包而崩。
///
/// 状态改动（start / stop / cancel）都带操作令牌：等待初始化或 listen 启动
/// 的过程中如果被停止/取消，恢复后会立刻 cancel 掉刚启动的识别，避免识别
/// 服务留在后台继续占用麦克风。
class SpeechRecognitionService implements RecognizerPort {
  SpeechRecognitionService();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _initialized = false;
  bool _available = false;
  bool _listening = false;
  String? _lastText;
  void Function(String text, bool isFinal)? _onText;
  int _op = 0;

  @override
  bool get supported => !_initialized || _available;

  @override
  bool get listening => _listening;

  @override
  Future<bool> probe() => _ensureReady();

  Future<bool> _ensureReady() async {
    if (_initialized) {
      return _available;
    }
    try {
      _available = await _speech.initialize(
        onStatus: (String status) {
          if (status == stt.SpeechToText.doneStatus ||
              status == stt.SpeechToText.notListeningStatus) {
            _listening = false;
          }
        },
        onError: (error) {
          _listening = false;
        },
      );
    } catch (_) {
      _available = false;
    }
    _initialized = true;
    return _available;
  }

  Future<String?> _preferredLocale() async {
    try {
      final List<stt.LocaleName> locales = await _speech.locales();
      for (final stt.LocaleName locale in locales) {
        if (locale.localeId.toLowerCase().startsWith('zh')) {
          return locale.localeId;
        }
      }
    } catch (_) {
      // 忽略：使用系统默认语言
    }
    return null;
  }

  @override
  Future<bool> start({
    required void Function(String text, bool isFinal) onText,
  }) async {
    if (_listening) {
      return true;
    }
    final int op = ++_op;
    if (!await _ensureReady()) {
      return false;
    }
    if (op != _op) {
      return false;
    }
    try {
      _lastText = null;
      _onText = onText;
      final String? locale = await _preferredLocale();
      if (op != _op) {
        return false;
      }
      await _speech.listen(
        localeId: locale,
        onResult: (SpeechRecognitionResult result) {
          _lastText = result.recognizedWords;
          _onText?.call(result.recognizedWords, result.finalResult);
          if (result.finalResult) {
            _listening = false;
          }
        },
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenFor: const Duration(seconds: 120),
          pauseFor: const Duration(seconds: 6),
        ),
      );
      if (op != _op) {
        // listen 启动途中被 stop / cancel：立刻把平台识别器收掉。
        _listening = false;
        try {
          await _speech.cancel();
        } catch (_) {
          // 忽略
        }
        return false;
      }
      _listening = true;
      return true;
    } catch (_) {
      if (op == _op) {
        _listening = false;
      }
      return false;
    }
  }

  @override
  Future<String?> stop() async {
    _op++;
    if (!_listening && _speech.isNotListening) {
      return _trimmed(_lastText);
    }
    _listening = false;
    try {
      await _speech.stop();
    } catch (_) {
      // 忽略：可能尚未真正开始监听，或启动中的 start() 会自行回滚
    }
    return _trimmed(_lastText);
  }

  @override
  Future<void> cancel() async {
    _op++;
    _listening = false;
    _onText = null;
    try {
      await _speech.cancel();
    } catch (_) {
      // 忽略
    }
  }

  @override
  Future<void> dispose() => cancel();

  String? _trimmed(String? text) {
    final String value = text?.trim() ?? '';
    return value.isEmpty ? null : value;
  }
}
