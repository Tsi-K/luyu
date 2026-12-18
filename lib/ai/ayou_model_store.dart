/// Port and value types for on-demand, integrity-checked model files.
library;

import 'ayou_cancel_token.dart';
import 'ayou_chat_models.dart';

/// Failure kinds surfaced by [AyouModelStore] implementations.
class AyouModelStoreException implements Exception {
  const AyouModelStoreException(this.code, this.message, {this.details});

  /// `cancelled`, `download`, `integrity`, `storage`, or `insecure_source`.
  final String code;
  final String message;
  final Object? details;

  bool get isCancelled => code == 'cancelled';

  @override
  String toString() => 'AyouModelStoreException($code): $message';
}

/// Storage port for downloaded GGUF files. All paths returned are verified
/// local files; no caller ever passes a remote URL to the runtime.
abstract class AyouModelStore {
  /// Cheap check: manifest matches catalogue and file length matches.
  Future<bool> isInstalled(AyouChatModelSpec spec);

  /// Installed local path after recomputing the full SHA-256, or null.
  /// Returns null (and invalidates the manifest) when the file was tampered
  /// with or truncated.
  Future<String?> resolve(AyouChatModelSpec spec);

  /// Downloads and verifies [spec]. [onProgress] is called with cumulative
  /// bytes. Throws [AyouModelStoreException] with code `cancelled` when
  /// [cancelToken] fires.
  Future<String> download(
    AyouChatModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required AyouCancellationToken cancelToken,
  });

  /// Removes the model directory. Missing directory is not an error.
  Future<void> remove(AyouChatModelSpec spec);
}
