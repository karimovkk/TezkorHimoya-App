import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Mehmon AI kvotasi: har bir muvaffaqiyatli mehmon javobida `limit_status`.
/// Kirgan foydalanuvchida bu maydon bo'lmaydi.
///
/// `register_offer: true` — shu javob mehmonning oxirgi savolini
/// ishlatdi (ro'yxatdan o'tish kartasi javob OSTIDA ko'rsatiladi).
/// Web manbasi: `law/lib/api.ts` (`normLimitStatus`).
class AiLimitStatus {
  const AiLimitStatus({
    required this.guestDailyLimit,
    required this.guestTotalLimit,
    required this.usedToday,
    required this.usedTotal,
    required this.remainingToday,
    required this.remainingTotal,
    required this.registerOffer,
  });

  final int guestDailyLimit;
  final int guestTotalLimit;
  final int usedToday;
  final int usedTotal;
  final int remainingToday;
  final int remainingTotal;
  final bool registerOffer;

  /// Obyekt bo'lmasa null.
  static AiLimitStatus? fromJson(Object? v) {
    if (v is! Map) return null;
    final d = dict(v);
    return AiLimitStatus(
      guestDailyLimit: intOf(d['guest_daily_limit']),
      guestTotalLimit: intOf(d['guest_total_limit']),
      usedToday: intOf(d['used_today']),
      usedTotal: intOf(d['used_total']),
      remainingToday: intOf(d['remaining_today']),
      remainingTotal: intOf(d['remaining_total']),
      registerOffer: d['register_offer'] == true,
    );
  }
}
