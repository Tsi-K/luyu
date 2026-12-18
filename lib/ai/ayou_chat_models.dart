/// Model catalogue for 阿游's on-device GGUF backends.
///
/// Facts here were checked against Hugging Face / hf-mirror metadata on
/// 2026-12-19 and against the fully downloaded files on this Windows host.
/// Model weights are never bundled in the repository or installer; they are
/// fetched on demand, checked for exact byte length and SHA-256, then loaded
/// locally. See `docs/AI.md` for licence notes and benchmarks.
library;

/// Compile-time mirror override, e.g.
/// `--dart-define=LUYU_AI_MIRROR=https://mirror.example.com`.
const String _aiMirrorOverride = String.fromEnvironment('LUYU_AI_MIRROR');

/// Download hosts in priority order (custom mirror -> hf-mirror -> official).
List<String> get ayouModelDownloadHosts => <String>[
      if (_aiMirrorOverride.trim().isNotEmpty)
        _aiMirrorOverride.trim().replaceAll(RegExp(r'/+$'), ''),
      'https://hf-mirror.com',
      'https://huggingface.co',
    ];

/// One downloadable GGUF file with pinned length and digest.
class AyouChatModelSpec {
  const AyouChatModelSpec({
    required this.id,
    required this.displayName,
    required this.shortDescription,
    required this.repository,
    required this.revision,
    required this.fileName,
    required this.bytes,
    required this.sha256,
    required this.licenseName,
    required this.licenseUrl,
    required this.parameterLabel,
    required this.quantization,
    this.contextSize = 2048,
    this.maxOutputTokens = 96,
    this.isRecommended = false,
  });

  final String id;
  final String displayName;
  final String shortDescription;

  /// Hugging Face repository `owner/name`.
  final String repository;

  /// Pinned repository commit (not a moving branch).
  final String revision;

  final String fileName;
  final int bytes;
  final String sha256;
  final String licenseName;
  final String licenseUrl;
  final String parameterLabel;
  final String quantization;

  /// Context window allocated by this app (the model may support more).
  final int contextSize;

  /// Default and maximum completion tokens for an Ayou reply.
  final int maxOutputTokens;

  final bool isRecommended;

  /// Download URLs for [hosts] or the built-in host order.
  List<String> downloadUrls({List<String>? hosts}) {
    final List<String> order = hosts ?? ayouModelDownloadHosts;
    return <String>[
      for (final String host in order)
        '${host.replaceAll(RegExp(r'/+$'), '')}/$repository/resolve/$revision/$fileName',
    ];
  }

  String get sizeLabel {
    if (bytes >= 1000000000) {
      return '${(bytes / 1000000000).toStringAsFixed(2)} GB';
    }
    return '${(bytes / 1000000).toStringAsFixed(1)} MB';
  }
}

/// MNN-Pocket-0.3B-Instruct Q4_1 (QAT): the default low-footprint bilingual
/// model. Apache-2.0, official MNN export in GGUF format for llama.cpp.
const AyouChatModelSpec mnnPocketQ4Model = AyouChatModelSpec(
  id: 'mnn-pocket-0.3b-q4_1',
  displayName: 'MNN-Pocket 0.3B · Q4_1',
  shortDescription: '约 192 MB 的轻量中英双语模型，优先离线短答与教学提示。',
  repository: 'taobao-mnn/MNN-Pocket-0.3B-GGUF',
  revision: '791b7e92fa790a5ca5bbd7604feb1ce1d2429d14',
  fileName: 'MNN-Pocket-0.3B-Instruct-Q4_1.gguf',
  bytes: 191896672,
  sha256: 'a281c127e388b16537fd3f5d31ab32d3f87739e6dc514ac1093c80d9eac8d097',
  licenseName: 'Apache-2.0',
  licenseUrl:
      'https://huggingface.co/taobao-mnn/MNN-Pocket-0.3B-GGUF/blob/main/LICENSE.txt',
  parameterLabel: '0.3B',
  quantization: 'Q4_1 (QAT)',
  contextSize: 2048,
  maxOutputTokens: 96,
  isRecommended: true,
);

/// Qwen2.5-0.5B-Instruct Q4_K_M: larger, higher-quality optional model.
/// Apache-2.0, official Qwen GGUF export.
const AyouChatModelSpec qwen25HalfBModel = AyouChatModelSpec(
  id: 'qwen2.5-0.5b-instruct-q4_k_m',
  displayName: 'Qwen2.5 0.5B Instruct · Q4_K_M',
  shortDescription: '约 491 MB；回答更完整，占用内存约为轻量模型的两倍。',
  repository: 'Qwen/Qwen2.5-0.5B-Instruct-GGUF',
  revision: '9217f5db79a29953eb74d5343926648285ec7e67',
  fileName: 'qwen2.5-0.5b-instruct-q4_k_m.gguf',
  bytes: 491400032,
  sha256: '74a4da8c9fdbcd15bd1f6d01d621410d31c6fc00986f5eb687824e7b93d7a9db',
  licenseName: 'Apache-2.0',
  licenseUrl:
      'https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/blob/main/LICENSE',
  parameterLabel: '0.5B',
  quantization: 'Q4_K_M',
  contextSize: 2048,
  maxOutputTokens: 96,
);

/// Built-in models shown in the future model picker. Order = display order.
const List<AyouChatModelSpec> ayouChatModelCatalog = <AyouChatModelSpec>[
  mnnPocketQ4Model,
  qwen25HalfBModel,
];

/// Default model: smallest verified download and lowest RAM footprint.
const String defaultAyouChatModelId = 'mnn-pocket-0.3b-q4_1';

AyouChatModelSpec? ayouChatModelById(String id) {
  for (final AyouChatModelSpec spec in ayouChatModelCatalog) {
    if (spec.id == id) {
      return spec;
    }
  }
  return null;
}
