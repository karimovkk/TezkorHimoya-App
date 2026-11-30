import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Tayyor hujjatni baholash oynasi. Ichma-ich `rating {deadline_at,
/// available, submitted, value}` yoki tekis `rating_*` maydonlari keladi.
///
/// Web: `normRating` (`law/lib/services/backend.ts`).
class DocRating {
  const DocRating({
    required this.deadlineAt,
    required this.available,
    required this.submitted,
    required this.value,
    required this.remainingSeconds,
    required this.closedReason,
  });

  final DateTime? deadlineAt;
  final bool available;
  final bool submitted;
  final num value;
  final int remainingSeconds;
  final String closedReason;

  /// Mijoz hozir baholay oladimi (vaqtni o'zimiz hisoblamaymiz).
  bool get isOpen => available && !submitted;

  factory DocRating.fromJson(Object? nested, Map<String, dynamic> flat) {
    final n = dict(nested);
    final has = n.containsKey('deadline_at') || n.containsKey('available') || n.containsKey('submitted');
    if (has) {
      final v = n['value'];
      return DocRating(
        deadlineAt: dateOf(n['deadline_at']),
        available: boolOf(n['available']),
        submitted: boolOf(n['submitted']),
        remainingSeconds: intOf(n['remaining_seconds']),
        closedReason: str(n['closed_reason']),
        value: v is num ? v : numOf(dict(v)['rating']),
      );
    }
    final r = flat['rating'];
    return DocRating(
      deadlineAt: dateOf(flat['rating_deadline_at']),
      available: boolOf(flat['rating_available']),
      submitted: boolOf(flat['rating_submitted']),
      remainingSeconds: intOf(flat['rating_remaining_seconds']),
      closedReason: str(flat['rating_closed_reason']),
      value: r is num ? r : numOf(dict(r)['rating']),
    );
  }
}
