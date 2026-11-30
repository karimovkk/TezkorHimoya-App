import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Mijozning baholash va shikoyat oynasi (natija topshirilgandan keyin
/// ~15 daqiqa). Qolgan vaqt
/// avval `remaining_seconds` dan (server soatiga nisbatan — qurilma soati
/// noto'g'ri bo'lsa ham to'g'ri), bo'lmasa `deadline_at`.
///
/// Web: `ratingOf` (`law/lib/services/marketplace.ts`), `RatingCountdown`.
class RatingWindow {
  const RatingWindow({
    required this.available,
    required this.closed,
    required this.deadlineAt,
    required this.expiresAt,
  });

  static const none = RatingWindow(available: false, closed: false, deadlineAt: null, expiresAt: null);

  final bool available;
  final bool closed;
  final DateTime? deadlineAt;

  /// Oyna yopiladigan vaqt (null — aytilmagan).
  final DateTime? expiresAt;

  /// Mijoz hali baholay oladi.
  bool get open => available && !closed;

  /// [now] (o'qilgan vaqt) — `remaining_seconds` shunga qo'shiladi.
  static RatingWindow of(Map<String, dynamic> d, Map<String, dynamic> details, {DateTime? now}) {
    final r = filledDict(d['rating']) ?? dict(d['rating_window'] ?? details['rating_window']);
    final available = r['available'] is bool ? r['available'] as bool : r['can_rate'] == true;
    final remaining = numOf(r['remaining_seconds'], -1);
    final deadline = dateOf(r['deadline_at'] ?? d['rating_deadline_at'] ?? details['rating_deadline_at']);
    final at = now ?? DateTime.now().toUtc();
    return RatingWindow(
      available: available,
      closed: r['closed'] == true,
      deadlineAt: deadline,
      expiresAt: remaining > 0 ? at.add(Duration(milliseconds: (remaining * 1000).round())) : deadline,
    );
  }
}
