import 'asr/on_device_recognizer.dart';
import 'audio_fake.dart';
import 'recognizer_port.dart';
import 'test_env.dart';

/// 生产环境统一用端侧离线识别（sherpa-onnx + Paraformer / SenseVoice）：
/// 模型首次使用时下载到本机，录音结束后把 16 kHz 单声道 WAV 交给模型转写，
/// 不再调用浏览器 / 系统的在线语音识别服务，也不与录音抢麦克风。
///
/// 旧的 `speech_to_text` 实现（`recognizer_speech.dart`）保留作参考，不再接入；
/// 模型未下载或加载失败时由 `OnDeviceRecognizer.status` 给出原因，页面降级为
/// 只录音、回放与自评。
///
/// 测试环境注入「不支持」的 Fake，避免碰 platform channel。
RecognizerPort createRecognizer() =>
    isWidgetTest() ? FakeRecognizer(supported: false) : OnDeviceRecognizer();
