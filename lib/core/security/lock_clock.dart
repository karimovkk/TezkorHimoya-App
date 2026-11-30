import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ilova qulfi soatlari: devor soati ([now], qurilma uxlaganda ham yuradi,
/// lekin foydalanuvchi o'zgartirishi mumkin) va monoton soat ([monotonic],
/// o'zgartirib bo'lmaydi, lekin uxlaganda yurmasligi mumkin). Qarorlar
/// ikkalasidan olinadi. Testlarda soxtasi qo'yiladi.
abstract interface class LockClock {
  DateTime now();

  Duration monotonic();
}

class SystemLockClock implements LockClock {
  const SystemLockClock();

  static final Stopwatch _watch = Stopwatch()..start();

  @override
  DateTime now() => DateTime.now();

  @override
  Duration monotonic() => _watch.elapsed;
}

final lockClockProvider = Provider<LockClock>((ref) => const SystemLockClock());
