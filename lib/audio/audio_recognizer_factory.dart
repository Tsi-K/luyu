import 'audio_fake.dart';
import 'recognizer_port.dart';
import 'recognizer_speech.dart';
import 'test_env.dart';

/// 生产环境用 speech_to_text（Web / Android / iOS / 桌面各自走联邦实现）；
/// 测试环境注入「不支持」的 Fake，避免碰 platform channel。
RecognizerPort createRecognizer() =>
    isWidgetTest() ? FakeRecognizer(supported: false) : SpeechRecognitionService();
