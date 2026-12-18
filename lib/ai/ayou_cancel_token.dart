/// Small cooperative cancellation token shared by download and inference.
library;

class AyouCancellationToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = <void Function()>[];

  bool get isCancelled => _cancelled;

  /// Registers a callback fired at most once when [cancel] is called.
  void addListener(void Function() listener) {
    if (_cancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void cancel() {
    if (_cancelled) {
      return;
    }
    _cancelled = true;
    final List<void Function()> pending = List<void Function()>.of(_listeners);
    _listeners.clear();
    for (final void Function() listener in pending) {
      listener();
    }
  }
}
