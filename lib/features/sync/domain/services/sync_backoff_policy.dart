/// Exponential backoff for the offline sync worker (TV-009).
final class SyncBackoffPolicy {
  const SyncBackoffPolicy({
    this.initial = const Duration(seconds: 1),
    this.max = const Duration(minutes: 2),
    this.multiplier = 2,
  });

  static const SyncBackoffPolicy defaults = SyncBackoffPolicy();

  final Duration initial;
  final Duration max;
  final int multiplier;

  /// [failureStreak] is 1 after the first failure.
  Duration delayFor(int failureStreak) {
    if (failureStreak <= 0) return Duration.zero;
    var ms = initial.inMilliseconds;
    for (var i = 1; i < failureStreak; i++) {
      ms *= multiplier;
      if (ms >= max.inMilliseconds) return max;
    }
    return Duration(milliseconds: ms.clamp(0, max.inMilliseconds));
  }
}
