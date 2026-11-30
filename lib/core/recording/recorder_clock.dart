import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Yozuvchining soati: devor vaqti va monoton sekundomer (testlarda soxtasi).
abstract interface class RecorderClock {
  DateTime now();

  /// Hozirdan boshlangan sekundomer: chaqirilganda o'tgan vaqtni qaytaradi.
  Duration Function() startWatch();
}

class SystemRecorderClock implements RecorderClock {
  const SystemRecorderClock();

  @override
  DateTime now() => DateTime.now();

  @override
  Duration Function() startWatch() {
    final w = Stopwatch()..start();
    return () => w.elapsed;
  }
}

final recorderClockProvider = Provider<RecorderClock>((ref) => const SystemRecorderClock());
