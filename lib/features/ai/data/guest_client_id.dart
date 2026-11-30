import 'dart:math';

/// Mehmon AI suhbati uchun tasodifiy UUID v4 (token emas). Bir marta
/// yaratiladi va `Prefs.guestAiClientId` da saqlanadi.
///
/// Web manbasi: `law/lib/client.ts` (`getClientId`, `crypto.randomUUID()`).
String newGuestClientId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40; // versiya 4
  b[8] = (b[8] & 0x3f) | 0x80; // RFC 4122 varianti
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}
