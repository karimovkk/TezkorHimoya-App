import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Baholash oynasi (yakunlangandan keyin 15 daqiqa). Backend boshqaradi.
///
/// Web: `normRating` (`lib/services/backend.ts`). Urgent yozuvi uni
/// `rating {deadline_at, available, submitted, value, remaining_seconds,
/// closed_reason}` obyekti sifatida, boshqalar esa tekis
/// `rating_deadline_at` / `rating_available` / ... sifatida yuboradi.
class UrgentRating {
  const UrgentRating({
    required this.deadlineAt,
    required this.available,
    required this.submitted,
    required this.value,
    required this.remainingSeconds,
    required this.closedReason,
  });

  const UrgentRating.none()
      : deadlineAt = null,
        available = false,
        submitted = false,
        value = 0,
        remainingSeconds = 0,
        closedReason = '';

  /// Faqat qolgan vaqtni chizish uchun (qaror qurilma soatiga bog'liq emas).
  final DateTime? deadlineAt;
  final bool available;
  final bool submitted;

  /// Qo'yilgan baho (1–5, 0 — yo'q).
  final int value;
  final int remainingSeconds;

  /// `expired` | `submitted` | `not_ready`.
  final String closedReason;

  /// Mijoz hozir baholay oladimi: `available && !submitted` (web `ratingOpen`).
  bool get isOpen => available && !submitted;

  bool get hasData => deadlineAt != null || available || submitted || value > 0;

  static int _value(Object? v) => v is num ? v.round() : intOf(dict(v)['rating']);

  factory UrgentRating.fromJson(Object? nested, Map<String, dynamic> flat) {
    final n = dict(nested);
    final has = n.containsKey('deadline_at') || n.containsKey('available') || n.containsKey('submitted');
    if (has) {
      return UrgentRating(
        deadlineAt: dateOf(n['deadline_at']),
        available: boolOf(n['available']),
        submitted: boolOf(n['submitted']),
        value: _value(n['value']),
        remainingSeconds: intOf(n['remaining_seconds']),
        closedReason: str(n['closed_reason']).trim(),
      );
    }
    return UrgentRating(
      deadlineAt: dateOf(flat['rating_deadline_at']),
      available: boolOf(flat['rating_available']),
      submitted: boolOf(flat['rating_submitted']),
      value: _value(flat['rating']),
      remainingSeconds: intOf(flat['rating_remaining_seconds']),
      closedReason: str(flat['rating_closed_reason']).trim(),
    );
  }
}
