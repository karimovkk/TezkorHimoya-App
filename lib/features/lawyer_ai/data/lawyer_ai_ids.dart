import 'dart:math';

/// Suhbat (`session_id`) va har urinish (`request_id`) uchun tasodifiy UUID v4.
///
/// Web manbasi: `law/lib/services/aiCopilot.ts` (`crypto.randomUUID()`).
String newLawyerAiId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40; // versiya 4
  b[8] = (b[8] & 0x3f) | 0x80; // RFC 4122 varianti
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

/// Telefon vaqti mintaqasi bilan ISO-8601: `2026-11-21T14:07:00+05:00`
/// (web `copilotClientTime` — "bugun", "ertaga" kabi so'zlar to'g'ri tushunilsin).
String lawyerAiClientTime(DateTime time) {
  final d = time.isUtc ? time.toLocal() : time;
  String two(int n) => n.toString().padLeft(2, '0');
  final off = d.timeZoneOffset.inMinutes;
  final sign = off >= 0 ? '+' : '-';
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}'
      'T${two(d.hour)}:${two(d.minute)}:${two(d.second)}'
      '$sign${two(off.abs() ~/ 60)}:${two(off.abs() % 60)}';
}
