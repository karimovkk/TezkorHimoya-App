import 'dart:math' as math;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Uchrashuv vaqti, pauza va uzaytirish — CallSessionOut'ning "limit" qismi.
///
/// Web: `normCall` (`max_duration_minutes`, `auto_end_at`, `remaining_seconds`)
/// va `normCallLimits` (`lib/services/backend.ts`); qoidalar — `CallRoom.tsx`
/// (`callLimitsOf`, qolgan vaqt, uzaytirish va pauza tugmalari).
/// Hujjat uchrashuvi 15, Tezkor va yordam 30, uchrashuvlar 60 daqiqa —
/// backend vaqt tugaganda qo'ng'iroqni o'zi yopadi.
class CallLimits {
  const CallLimits({
    this.maxDurationMinutes = 0,
    this.autoEndAt,
    this.remainingSeconds = 0,
    this.paused = false,
    this.pauseExpiresAt,
    this.pausedRemainingSeconds = 0,
    this.freeExtensionUsed = false,
    this.freeExtensionAvailable = false,
    this.freeExtensionMaxMinutes = 0,
    this.clientCallUsage,
  });

  /// Cheklov yo'q (eski backend yoki vaqtsiz qo'ng'iroq).
  static const none = CallLimits();

  /// Pauza so'rovi necha daqiqaga (web `PAUSE_MINUTES`).
  static const pauseMinutes = 5;

  /// Qisqa uzaytirish standarti, daqiqa (web `free_extension_max_minutes || 3`).
  static const defaultFreeMinutes = 3;

  /// Uchrashuv uzunligi (0 — cheklanmagan).
  final int maxDurationMinutes;

  /// Backend qo'ng'iroqni shu paytda o'zi tugatadi (pauzada yangilanadi).
  final DateTime? autoEndAt;

  /// Server hisoblagan qolgan vaqt (o'qilgan paytdagi).
  final int remainingSeconds;

  /// Uchrashuv to'xtatilgan: vaqt sanalmaydi, LiveKit'ga hech narsa e'lon
  /// qilinmaydi.
  final bool paused;

  /// Pauza o'zi tugaydigan payt (+1 s da holat qayta o'qiladi).
  final DateTime? pauseExpiresAt;

  /// Pauzada muzlagan qolgan vaqt.
  final int pausedRemainingSeconds;

  /// Qisqa uzaytirish ishlatilgan (ikkinchisi — 409).
  final bool freeExtensionUsed;

  /// Qisqa uzaytirish taklif qilinadi. Yo'q bo'lsa — taklif qilinmagan (web:
  /// optimistik standart vaqtsiz xodim qo'ng'iroqlariga ortiqcha tugma qo'yardi).
  final bool freeExtensionAvailable;

  /// Qisqa uzaytirish daqiqalari (0 — standart, [freeExtensionMinutes]).
  final int freeExtensionMaxMinutes;

  /// Mijozning hujjat bo'yicha qo'ng'iroqlari hisobi (hujjat uchrashuvida).
  final CallUsage? clientCallUsage;

  /// Server aytgan qolgan soniyalar: pauzada muzlagan qiymat, aks holda
  /// `remaining_seconds` (web: `paused && pausedRemainingSeconds > 0 ? … : …`).
  int get secondsLeft => paused && pausedRemainingSeconds > 0 ? pausedRemainingSeconds : remainingSeconds;

  /// Vaqti cheklangan uchrashuv — qolgan vaqt sanog'i ko'rsatiladi
  /// (web: `left > 0 || maxDurationMinutes > 0`).
  bool get hasTimer => secondsLeft > 0 || maxDurationMinutes > 0;

  /// Qisqa uzaytirish hali bor (web: `freeExtensionAvailable && !freeExtensionUsed`).
  bool get freeExtensionOffered => freeExtensionAvailable && !freeExtensionUsed;

  /// Qisqa uzaytirish necha daqiqa (`POST .../free-extend {minutes}`).
  int get freeExtensionMinutes => freeExtensionMaxMinutes > 0 ? freeExtensionMaxMinutes : defaultFreeMinutes;

  /// Qisqa uzaytirish 409 qaytardi (ishlatilgan): tugma darhol yo'qoladi
  /// (web: `freeExtensionAvailable: false, freeExtensionUsed: true`).
  CallLimits withFreeExtensionUsed() => CallLimits(
    maxDurationMinutes: maxDurationMinutes,
    autoEndAt: autoEndAt,
    remainingSeconds: remainingSeconds,
    paused: paused,
    pauseExpiresAt: pauseExpiresAt,
    pausedRemainingSeconds: pausedRemainingSeconds,
    freeExtensionUsed: true,
    freeExtensionAvailable: false,
    freeExtensionMaxMinutes: freeExtensionMaxMinutes,
    clientCallUsage: clientCallUsage,
  );

  /// CallSessionOut (yoki hujjat uchrashuvi javobi) — tekis kalitlar.
  factory CallLimits.fromJson(Map<String, dynamic> d) => CallLimits(
    maxDurationMinutes: intOf(d['max_duration_minutes']),
    autoEndAt: dateOf(d['auto_end_at']),
    remainingSeconds: intOf(d['remaining_seconds']),
    paused: boolOf(d['paused']),
    pauseExpiresAt: dateOf(d['pause_expires_at']),
    pausedRemainingSeconds: intOf(d['paused_remaining_seconds']),
    freeExtensionUsed: boolOf(d['free_extension_used']),
    freeExtensionAvailable: boolOf(d['free_extension_available']),
    freeExtensionMaxMinutes: intOf(d['free_extension_max_minutes']),
    clientCallUsage: CallUsage.fromJson(d['client_call_usage']),
  );

  @override
  bool operator ==(Object other) =>
      other is CallLimits &&
      other.maxDurationMinutes == maxDurationMinutes &&
      other.autoEndAt == autoEndAt &&
      other.remainingSeconds == remainingSeconds &&
      other.paused == paused &&
      other.pauseExpiresAt == pauseExpiresAt &&
      other.pausedRemainingSeconds == pausedRemainingSeconds &&
      other.freeExtensionUsed == freeExtensionUsed &&
      other.freeExtensionAvailable == freeExtensionAvailable &&
      other.freeExtensionMaxMinutes == freeExtensionMaxMinutes &&
      other.clientCallUsage == clientCallUsage;

  @override
  int get hashCode => Object.hash(
    maxDurationMinutes,
    autoEndAt,
    remainingSeconds,
    paused,
    pauseExpiresAt,
    pausedRemainingSeconds,
    freeExtensionUsed,
    freeExtensionAvailable,
    freeExtensionMaxMinutes,
    clientCallUsage,
  );
}

/// Mijozning hujjat bo'yicha advokatga qo'ng'iroqlari: `client_call_usage
/// {used, limit, remaining}` (hujjat ishi yakunlanmaguncha 3 martagacha,
/// 4-chisi — 429).
///
/// Web: `normCallLimits` → `clientCallUsage` (`lib/services/backend.ts`).
class CallUsage {
  const CallUsage({required this.used, required this.limit, required this.remaining});

  final int used;
  final int limit;
  final int remaining;

  /// Map bo'lmasa — `null`. `remaining` kelmasa `limit - used` (manfiy emas).
  static CallUsage? fromJson(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    final used = intOf(d['used']);
    final limit = intOf(d['limit']);
    return CallUsage(used: used, limit: limit, remaining: intOrNull(d['remaining']) ?? math.max(0, limit - used));
  }

  @override
  bool operator ==(Object other) =>
      other is CallUsage && other.used == used && other.limit == limit && other.remaining == remaining;

  @override
  int get hashCode => Object.hash(used, limit, remaining);
}
