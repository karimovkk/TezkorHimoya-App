import 'dart:math';

final _random = Random();

/// Eksponensial kutish, tasodifiy yarmi bilan (web `backoffMs`).
Duration backoff(int attempt, {int baseMs = 1000, int capMs = 30000}) {
  final exp = min(capMs, baseMs * pow(2, attempt.clamp(0, 16)).toInt());
  return Duration(milliseconds: (exp / 2 + _random.nextDouble() * (exp / 2)).round());
}
