class CookCountdown {
  CookCountdown(int seconds) : duration = Duration(seconds: seconds) {
    _remaining = duration;
  }

  final Duration duration;
  late Duration _remaining;
  DateTime? _deadline;

  bool get isRunning => _deadline != null;
  bool get canResume =>
      !isRunning && _remaining > Duration.zero && _remaining < duration;

  Duration remainingAt(DateTime now) {
    final remaining = _deadline?.difference(now) ?? _remaining;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  int secondsAt(DateTime now) =>
      (remainingAt(now).inMilliseconds + 999) ~/ 1000;

  void start(DateTime now) {
    if (isRunning) return;
    if (_remaining == Duration.zero) _remaining = duration;
    _deadline = now.add(_remaining);
  }

  void pause(DateTime now) {
    _remaining = remainingAt(now);
    _deadline = null;
  }

  void reset() {
    _deadline = null;
    _remaining = duration;
  }

  bool completeIfElapsed(DateTime now) {
    if (!isRunning || remainingAt(now) > Duration.zero) return false;
    pause(now);
    return true;
  }
}
