import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Shikoyat va call-markaz qarori (`complaint`): `valid_rework` bo'lsa
/// yakunlangan ish qayta ochiladi — o'z muddati bilan. Qayta bajarish faqat
/// backend `complaint.rework_required` dan (boshqa holatlardan taxmin qilinmaydi).
///
/// Web: `complaintOf`, `isReworkOrder` (`law/lib/services/marketplace.ts`).
class OrderRework {
  const OrderRework({
    required this.status,
    required this.resolution,
    required this.resolutionNote,
    required this.resolvedAt,
    required this.required,
    required this.iteration,
    required this.deadlineAt,
  });

  static const none = OrderRework(
    status: '',
    resolution: '',
    resolutionNote: '',
    resolvedAt: null,
    required: false,
    iteration: 0,
    deadlineAt: null,
  );

  /// Shikoyat holati (kichik harflarda).
  final String status;

  /// Call-markaz qarori (`valid_rework`, ...).
  final String resolution;

  /// Call-markaz izohi (mijoz ham ko'radi).
  final String resolutionNote;
  final DateTime? resolvedAt;

  /// Ish qayta ochilgan (`rework_required`).
  final bool required;

  /// Nechanchi marta qayta ochilgan (0 — aytilmagan).
  final int iteration;

  /// Qayta bajarish muddati.
  final DateTime? deadlineAt;

  static OrderRework of(Map<String, dynamic> d, Map<String, dynamic> details) {
    final raw = d['complaint'] ?? details['complaint'];
    final c = dict(raw);
    if (c.isEmpty) return raw is String && raw.trim().isNotEmpty ? _status(raw) : none;
    return OrderRework(
      status: trimmed(c['status']).toLowerCase(),
      resolution: trimmed(c['resolution'] ?? c['action']).toLowerCase(),
      resolutionNote: trimmed(c['resolution_note'] ?? c['note']),
      resolvedAt: dateOf(c['resolved_at']),
      required: c['rework_required'] == true,
      iteration: intOf(c['rework_iteration']),
      deadlineAt: dateOf(c['rework_deadline_at']),
    );
  }

  static OrderRework _status(String s) => OrderRework(
    status: s.trim().toLowerCase(),
    resolution: '',
    resolutionNote: '',
    resolvedAt: null,
    required: false,
    iteration: 0,
    deadlineAt: null,
  );
}
