import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/orders/data/order_text.dart';

/// Baholash oynasi (yakunlangandan keyin ~15 daqiqa). Qaror faqat server
/// bayroqlaridan: `canRate = (available | can_rate) && !closed`.
///
/// Web: `ratingOf` (`law/lib/services/marketplace.ts`).
class OrderRating {
  const OrderRating({
    required this.canRate,
    required this.available,
    required this.closed,
    required this.reason,
    required this.deadlineAt,
    required this.remainingSeconds,
    required this.expiresAt,
    required this.value,
    required this.comment,
  });

  final bool canRate;
  final bool available;
  final bool closed;
  final String reason;
  final DateTime? deadlineAt;
  final int remainingSeconds;

  /// Qolgan vaqt bo'yicha hisoblangan tugash vaqti (bo'lmasa — `deadlineAt`).
  final DateTime? expiresAt;

  /// Qo'yilgan baho (0 — hali yo'q).
  final num value;
  final String comment;

  factory OrderRating.fromJson(Map<String, dynamic> d, Map<String, dynamic> details, {DateTime? now}) {
    final r = filledDict(d['rating']) ?? dict(d['rating_window'] ?? details['rating_window']);
    final available = r['available'] is bool ? r['available'] as bool : r['can_rate'] == true;
    final closed = r['closed'] == true;
    final remaining = numOf(r['remaining_seconds'], -1);
    final deadline = dateOf(r['deadline_at'] ?? d['rating_deadline_at'] ?? details['rating_deadline_at']);
    final own = d['rating'] is num ? d['rating'] as num : numOf(r['value'] ?? r['rating'] ?? r['score']);
    final detailsRating = details['rating'];
    final fallback = detailsRating is num ? detailsRating : numOf(dict(detailsRating)['value']);
    final at = now ?? DateTime.now();
    return OrderRating(
      canRate: available && !closed,
      available: available,
      closed: closed,
      reason: str(r['reason']),
      deadlineAt: deadline,
      remainingSeconds: remaining < 0 ? 0 : remaining.round(),
      expiresAt: remaining > 0 ? at.toUtc().add(Duration(seconds: remaining.round())) : deadline,
      value: own != 0 ? own : fallback,
      comment: str(r['comment'] ?? d['rating_comment'] ?? details['rating_comment']),
    );
  }
}
