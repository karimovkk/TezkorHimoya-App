import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/security/lock_config.dart';
import 'package:tezkor_himoya_app/core/security/lock_policy.dart';
import 'package:tezkor_himoya_app/core/security/pbkdf2.dart';

/// PIN-kod xeshi: yaratish (yangi tuz) va tekshirish. [pin] — raqamlar
/// (0..9); chaqiruvchi buferni o'zi nollaydi.
abstract interface class PinHasher {
  /// Yangi tuz, qurilmaga moslangan takrorlar soni va xesh.
  Future<PinRecord> create(Uint8List pin);

  /// Mos keladimi. Buzilgan yozuv — [LockRecordException].
  Future<bool> verify(Uint8List pin, PinRecord record);
}

/// PBKDF2-HMAC-SHA256 (16 bayt tuz, 32 bayt kalit). Takrorlar soni qurilmada
/// o'lchanadi (~[target], [minIter]..[maxIter]); hisob alohida isolate'da —
/// interfeys qotmaydi.
class Pbkdf2PinHasher implements PinHasher {
  const Pbkdf2PinHasher({
    this.minIter = 50000,
    this.maxIter = 400000,
    this.target = const Duration(milliseconds: 250),
    this.sampleIter = 10000,
  });

  final int minIter;
  final int maxIter;
  final Duration target;
  final int sampleIter;

  @override
  Future<PinRecord> create(Uint8List pin) async {
    final copy = Uint8List.fromList(pin);
    final min = minIter, max = maxIter, sample = sampleIter, targetUs = target.inMicroseconds;
    try {
      final r = await Isolate.run(() => _createEntry(copy, min, max, sample, targetUs));
      return PinRecord(
        iter: r.iter,
        len: pin.length,
        salt: r.salt,
        hash: r.hash,
        setAt: DateTime.now().toUtc().toIso8601String(),
      );
    } finally {
      copy.fillRange(0, copy.length, 0);
    }
  }

  @override
  Future<bool> verify(Uint8List pin, PinRecord record) async {
    record.validate();
    if (pin.length != record.len) return false;
    final copy = Uint8List.fromList(pin);
    final salt = Uint8List.fromList(record.salt);
    final hash = Uint8List.fromList(record.hash);
    final iter = record.iter;
    try {
      return await Isolate.run(() => _verifyEntry(copy, salt, iter, hash));
    } finally {
      copy.fillRange(0, copy.length, 0);
    }
  }
}

/// Raqamlar → ASCII (`0x30 + d`), yangi buferda.
Uint8List _ascii(Uint8List digits) {
  final out = Uint8List(digits.length);
  for (var i = 0; i < digits.length; i++) {
    out[i] = 0x30 + digits[i];
  }
  return out;
}

({int iter, Uint8List salt, Uint8List hash}) _createEntry(Uint8List pin, int min, int max, int sample, int targetUs) {
  final password = _ascii(pin);
  pin.fillRange(0, pin.length, 0);
  try {
    // Qurilma tezligini o'lchash (sobit soxta kirish bilan).
    final watch = Stopwatch()..start();
    pbkdf2HmacSha256(const [0x30, 0x30, 0x30, 0x30], Uint8List(16), sample, 32);
    watch.stop();
    final iter = calibrateIterations(sample, watch.elapsed, Duration(microseconds: targetUs), min, max);
    final random = Random.secure();
    final salt = Uint8List(PinRecord.saltBytes);
    for (var i = 0; i < salt.length; i++) {
      salt[i] = random.nextInt(256);
    }
    final hash = pbkdf2HmacSha256(password, salt, iter, PinRecord.hashBytes);
    return (iter: iter, salt: salt, hash: hash);
  } finally {
    password.fillRange(0, password.length, 0);
  }
}

bool _verifyEntry(Uint8List pin, Uint8List salt, int iter, Uint8List expected) {
  final password = _ascii(pin);
  pin.fillRange(0, pin.length, 0);
  try {
    final actual = pbkdf2HmacSha256(password, salt, iter, expected.length);
    final ok = constantTimeEquals(actual, expected);
    actual.fillRange(0, actual.length, 0);
    return ok;
  } finally {
    password.fillRange(0, password.length, 0);
  }
}

/// Testlarda soxtasi (darhol) qo'yiladi.
final pinHasherProvider = Provider<PinHasher>((ref) => const Pbkdf2PinHasher());
