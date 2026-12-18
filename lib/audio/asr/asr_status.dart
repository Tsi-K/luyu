/// 端侧识别的状态与错误类型：只描述「现在在做什么 / 哪里没成功」，
/// 不携带音频内容或识别文字，方便界面按类型给出本地化提示。
library;

/// 识别器当前阶段。
enum AsrPhase {
  /// 空闲：没有在下载 / 加载 / 转写。是否可用看 [AsrStatus.failure]。
  idle,

  /// 准备运行时（Web 端加载 WASM 模块）。
  preparing,

  /// 正在下载模型文件（[AsrStatus.progress] 为 0–1）。
  downloading,

  /// 正在把模型载入识别引擎（原生端在后台 isolate 中完成）。
  loading,

  /// 模型已就绪，可随时转写。
  ready,

  /// 正在把录音转成文字（可能已通过回调送出部分结果）。
  transcribing,
}

/// 失败原因，用来选择给用户看的提示语；具体技术细节在 [AsrStatus.detail]。
enum AsrFailureKind {
  none,

  /// 还没下载所选模型。
  noModel,

  /// 网络 / 服务器 / 超时导致下载失败。
  download,

  /// 下载完成但 SHA-256 或大小不符（文件损坏或镜像不一致）。
  checksum,

  /// 写盘失败（权限、磁盘空间等）。
  storage,

  /// 当前平台无法运行端侧识别（或录音格式不是 16k PCM WAV）。
  unsupported,

  /// 引擎初始化或模型加载失败。
  engineLoad,

  /// 解码 WAV 或推理过程出错。
  decode,

  /// 音频过短、过静或没有识别出任何文字。
  noSpeech,

  /// 用户在下载 / 转写完成前取消，或开始了新一次录音。
  cancelled,
}

/// 不可变的识别状态快照。
class AsrStatus {
  const AsrStatus({
    this.phase = AsrPhase.idle,
    this.modelId,
    this.progress,
    this.failure = AsrFailureKind.none,
    this.detail,
  });

  final AsrPhase phase;

  /// 当前操作针对的模型 id。
  final String? modelId;

  /// 下载进度 0–1；仅在 [phase] 为 [AsrPhase.downloading] 时有意义，可能为 null（尚未拿到总长度）。
  final double? progress;

  /// 最近一次操作的失败原因；新操作开始时会清回 [AsrFailureKind.none]。
  final AsrFailureKind failure;

  /// 仅供诊断的技术细节（异常类型 / 状态码等），不包含音频或识别文本。
  final String? detail;

  bool get busy =>
      phase == AsrPhase.preparing ||
      phase == AsrPhase.downloading ||
      phase == AsrPhase.loading ||
      phase == AsrPhase.transcribing;

  bool get hasFailure => failure != AsrFailureKind.none;

  AsrStatus copyWith({
    AsrPhase? phase,
    String? modelId,
    double? progress,
    bool clearProgress = false,
    AsrFailureKind? failure,
    String? detail,
    bool clearDetail = false,
  }) {
    return AsrStatus(
      phase: phase ?? this.phase,
      modelId: modelId ?? this.modelId,
      progress: clearProgress ? null : (progress ?? this.progress),
      failure: failure ?? this.failure,
      detail: clearDetail ? null : (detail ?? this.detail),
    );
  }

  @override
  String toString() =>
      'AsrStatus(phase: ${phase.name}, modelId: $modelId, progress: $progress, failure: ${failure.name}${detail == null ? '' : ', detail: $detail'})';
}

/// 识别流程里可预期的失败；界面不需要捕获它（识别器内部会收敛为状态），
/// 这里保留给纯函数与存储层使用。
class AsrException implements Exception {
  const AsrException(this.kind, this.message);

  final AsrFailureKind kind;
  final String message;

  @override
  String toString() => 'AsrException(${kind.name}: $message)';
}
