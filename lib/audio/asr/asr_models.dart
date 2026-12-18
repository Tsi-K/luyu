/// 端侧语音识别（ASR）模型清单。
///
/// 只放「模型是什么、从哪里下载、下载后应为什么样」的静态事实，
/// 不碰文件系统、网络或推理运行时，方便单元测试直接核对。
///
/// 模型不随安装包分发：首次使用时由 App 下载到本机应用数据目录
/// （Windows / Android / iOS 为磁盘文件；Web 为内存中的 WASM 虚拟文件系统）。
/// 文件大小与 SHA-256 取自模型仓库的 LFS 元数据，并已在本地下载后逐一复核。
library;

/// 模型家族：决定传给 sherpa-onnx 的配置字段与识别语言策略。
enum AsrModelFamily { paraformer, senseVoice }

/// 一个需要下载并校验的模型文件。
class AsrModelFile {
  const AsrModelFile({
    required this.name,
    required this.remotePath,
    required this.bytes,
    required this.sha256,
  });

  /// 落盘 / 虚拟文件系统里使用的文件名（不含目录）。
  final String name;

  /// 模型仓库里的相对路径。
  final String remotePath;

  /// 期望的文件字节数。
  final int bytes;

  /// 期望的 SHA-256（小写十六进制，64 位）。
  final String sha256;
}

/// 一个可选的端侧识别模型。
class AsrModelSpec {
  const AsrModelSpec({
    required this.id,
    required this.family,
    required this.repository,
    required this.revision,
    required this.files,
    required this.parameterLabel,
  });

  /// 持久化在设置里的稳定标识。
  final String id;

  final AsrModelFamily family;

  /// 模型仓库（Hugging Face 命名空间/名称）。
  final String repository;

  /// 仓库分支或提交。
  final String revision;

  final List<AsrModelFile> files;

  /// 展示用参数量标签，例如 `small · int8`。
  final String parameterLabel;

  int get totalBytes =>
      files.fold<int>(0, (int sum, AsrModelFile f) => sum + f.bytes);

  /// 所有可用的下载地址（按优先级排列：镜像优先，官方源兜底）。
  ///
  /// 可用 `--dart-define=LUYU_ASR_MIRROR=https://your.mirror` 指定自建镜像，
  /// 它会被排在最前面；镜像目录结构需与 Hugging Face 仓库兼容。
  List<String> downloadUrls(AsrModelFile file) {
    return <String>[
      for (final String host in asrDownloadHosts)
        '$host/$repository/resolve/$revision/${file.remotePath}',
    ];
  }

  /// 与模型家族对应的本地配置键（tokens 文件名固定）。
  String get tokensName => 'tokens.txt';
}

/// 自建镜像覆盖项（编译期注入）；为空表示未配置。
const String _mirrorOverride = String.fromEnvironment('LUYU_ASR_MIRROR');

/// 下载主机顺序：自建镜像（如有）→ hf-mirror 镜像 → Hugging Face 官方源。
///
/// hf-mirror 与官方源的模型仓库、文件路径、SHA-256 完全一致；两者都经 HTTPS。
/// 浏览器端已实测 hf-mirror 的跨域下载（CORS）可用。
final List<String> asrDownloadHosts = <String>[
  if (_mirrorOverride.trim().isNotEmpty)
    _mirrorOverride.trim().replaceAll(RegExp(r'/+$'), ''),
  'https://hf-mirror.com',
  'https://huggingface.co',
];

/// Paraformer 中文小模型（int8）：体积小、加载快，作为默认模型。
const AsrModelSpec paraformerSmallModel = AsrModelSpec(
  id: 'paraformer-small',
  family: AsrModelFamily.paraformer,
  repository: 'csukuangfj/sherpa-onnx-paraformer-zh-small-2024-03-09',
  revision: 'main',
  parameterLabel: 'small · int8',
  files: <AsrModelFile>[
    AsrModelFile(
      name: 'model.int8.onnx',
      remotePath: 'model.int8.onnx',
      bytes: 81828675,
      sha256:
          '3ef6c19369b912f7caf3cef8e545c5ccd1a33d9d7ec792a46668dc41c4b229ec',
    ),
    AsrModelFile(
      name: 'tokens.txt',
      remotePath: 'tokens.txt',
      bytes: 75352,
      sha256:
          '4b2d964e18b9cf139b473003b6698fb2ed9a2a5ec55b93daa677b28f578897aa',
    ),
  ],
);

/// SenseVoice Small（int8）：中英粤等约 240 MB，带标点、逆文本归一化与语种信息。
const AsrModelSpec senseVoiceModel = AsrModelSpec(
  id: 'sensevoice-small',
  family: AsrModelFamily.senseVoice,
  repository: 'csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17',
  revision: 'main',
  parameterLabel: 'small · int8',
  files: <AsrModelFile>[
    AsrModelFile(
      name: 'model.int8.onnx',
      remotePath: 'model.int8.onnx',
      bytes: 239233841,
      sha256:
          'c71f0ce00bec95b07744e116345e33d8cbbe08cef896382cf907bf4b51a2cd51',
    ),
    AsrModelFile(
      name: 'tokens.txt',
      remotePath: 'tokens.txt',
      bytes: 315894,
      sha256:
          'f449eb28dc567533d7fa59be34e2abca8784f771850c78a47fb731a31429a1dc',
    ),
  ],
);

/// 所有内置可选模型（顺序即设置页展示顺序）。
const List<AsrModelSpec> asrModelCatalog = <AsrModelSpec>[
  paraformerSmallModel,
  senseVoiceModel,
];

/// 默认模型：先下载 82 MB 的轻量模型即可用，不强迫所有人下载 240 MB。
const String defaultAsrModelId = 'paraformer-small';

/// 按 id 查模型；未知 id 返回 null。
AsrModelSpec? asrModelById(String id) {
  for (final AsrModelSpec spec in asrModelCatalog) {
    if (spec.id == id) {
      return spec;
    }
  }
  return null;
}

/// 把字节数格式化为 MB 文案里用的整数（按十进制 MB 向上取整，与模型仓库标注的
/// 「约 82 MB / 约 240 MB」一致，也避免小文件显示成 0 MB）。
int asrMegabytes(int bytes) => (bytes / 1000000).ceil();
