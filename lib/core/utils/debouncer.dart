import 'dart:async';

/// Tiny debounce helper for live-as-you-type search fields.
///
/// [run] cancels any pending call and schedules [action] after [delay].
/// Always [dispose] it (or call from a State.dispose).
class Debouncer {
  Debouncer({this.delay = const Duration(milliseconds: 300)});

  final Duration delay;
  Timer? _timer;

  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void cancel() => _timer?.cancel();

  void dispose() => cancel();
}
