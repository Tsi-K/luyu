/// 语音识别端口：练习时把口头回答转成文字，用于回显及本机参考评分中的
/// 内容覆盖 / 读音匹配证据；识别有误差，结果卡会同时标注可信度与边界。
///
/// 不同平台能力差异很大（浏览器 / Android / 桌面可能没有中文识别包），
/// 因此允许 [supported] 为 false，页面降级为只录音 + 自评。
abstract interface class RecognizerPort {
  /// 本机是否可能提供识别能力。真正能否识别以 [start] 的返回值为准。
  bool get supported;

  bool get listening;

  /// 检测本机是否具备可用的识别服务（可能会弹出系统授权）。
  Future<bool> probe();

  /// 开始识别；成功开始返回 true。逐字/逐句结果通过 [onText] 回调。
  Future<bool> start({
    required void Function(String text, bool isFinal) onText,
  });

  /// 停止识别并返回最后一段文字；没有识别到返回 null。
  Future<String?> stop();

  Future<void> cancel();

  Future<void> dispose();
}
