/// 按平台选择音频实现：
/// Web 用浏览器 MediaRecorder / speechSynthesis，其他平台先用 Fake。
export 'audio_platform_stub.dart'
    if (dart.library.js_interop) 'audio_platform_web.dart';
