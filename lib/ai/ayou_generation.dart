/// Backend-agnostic inference port used by [AyouLocalAiEngine].
library;

/// One rendered chat message handed to a backend.
class AyouPromptMessage {
  const AyouPromptMessage({required this.role, required this.content});

  /// `system`, `user`, or `assistant`.
  final String role;
  final String content;
}

/// One already-validated generation request. The engine clamps every value
/// before constructing this; backends may still enforce their own limits.
class AyouGenerationRequest {
  const AyouGenerationRequest({
    required this.messages,
    required this.maxTokens,
    required this.temperature,
    required this.topK,
    required this.topP,
    required this.repeatPenalty,
    required this.seed,
  });

  final List<AyouPromptMessage> messages;
  final int maxTokens;
  final double temperature;
  final int topK;
  final double topP;
  final double repeatPenalty;
  final int seed;
}

/// Raw output of a backend. Text has not yet been cleaned by the engine.
class AyouGenerationResult {
  const AyouGenerationResult({
    required this.text,
    required this.promptTokens,
    required this.completionTokens,
    required this.finishReason,
    required this.elapsedMs,
    required this.firstTokenMs,
  });

  final String text;
  final int promptTokens;
  final int completionTokens;

  /// `stop`, `length`, or `cancelled`.
  final String finishReason;
  final int elapsedMs;
  final int firstTokenMs;

  bool get cancelled => finishReason == 'cancelled';

  double get decodeTokensPerSecond {
    final int window = elapsedMs - firstTokenMs;
    if (window <= 0 || completionTokens <= 1) {
      return 0;
    }
    return (completionTokens - 1) * 1000 / window;
  }
}

/// Typed backend failure. [code] is stable and safe to show in diagnostics.
class AyouBackendException implements Exception {
  const AyouBackendException(this.code, this.message, {this.details});

  final String code;
  final String message;
  final Object? details;

  @override
  String toString() => 'AyouBackendException($code): $message';
}

/// Port implemented by on-device inference runtimes (llama.cpp now, any other
/// runtime later). It deliberately knows nothing about models' download
/// URLs, UI state, rules, prompts, or course content.
abstract class AyouGenerationBackend {
  /// Stable identifier, e.g. `llama.cpp`.
  String get backendId;

  /// Runtime version for diagnostics.
  String get backendVersion;

  bool get isLoaded;

  int get contextSize;

  /// Metadata reported by the runtime after [load].
  Map<String, Object?> get loadMetadata;

  /// Loads a verified local GGUF file. Throws [AyouBackendException].
  Future<void> load({
    required String modelPath,
    int contextSize = 2048,
    int threads = 4,
    int batchSize = 512,
  });

  /// Generates one reply. Only one generation may be active at a time.
  Future<AyouGenerationResult> generate(AyouGenerationRequest request);

  /// Cooperatively cancels the active generation. Safe to call when idle.
  void cancel();

  /// Stops any generation and frees model memory. Must be safe to call more
  /// than once and after a failed load.
  Future<void> dispose();
}
