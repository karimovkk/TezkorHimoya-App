import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Advokatlik to'xtatilgan davr.
class PracticeSuspension {
  const PracticeSuspension({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.reason,
    required this.days,
  });

  final String id;

  /// `YYYY-MM-DD`.
  final String startedAt;

  /// '' — hozirgacha davom etmoqda.
  final String endedAt;
  final String reason;
  final num? days;

  /// Boshlanish sanasi bo'lmasa null.
  static PracticeSuspension? fromJson(Map<String, dynamic> j) {
    final started = dayOf(j['started_at']);
    if (started.isEmpty) return null;
    return PracticeSuspension(
      id: str(j['id']),
      startedAt: started,
      endedAt: dayOf(j['ended_at']),
      reason: str(j['reason']).trim(),
      days: numOrNull(j['days']),
    );
  }
}
