/// 按平台选择音频实现：
/// - Web：浏览器 MediaRecorder / Audio / speechSynthesis（零插件）；
/// - Android / iOS：audioplayers + record + flutter_tts；
/// - 桌面：占位实现（看得清点得动，不做录音与发声）。
export 'audio_platform_native.dart'
    if (dart.library.js_interop) 'audio_platform_web.dart';
