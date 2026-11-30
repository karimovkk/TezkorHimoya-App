import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/orders/data/order_text.dart';

/// Sifat bo'yicha shikoyat (baholash bilan bir oynada; faqat server
/// `available` desa taklif qilinadi).
///
/// Web: `complaintOf` (`law/lib/services/marketplace.ts`).
class OrderComplaint {
  const OrderComplaint({
    required this.available,
    required this.submitted,
    required this.status,
    required this.reason,
    required this.deadlineAt,
    required this.url,
    required this.resolution,
    required this.resolutionNote,
    required this.resolvedAt,
    required this.reworkRequired,
    required this.reworkIteration,
    required this.reworkDeadlineAt,
  });

  final bool available;

  /// null — server bermagan.
  final bool? submitted;
  final String status;
  final String reason;
  final DateTime? deadlineAt;
  final String url;
  final String resolution;
  final String resolutionNote;
  final DateTime? resolvedAt;
  final bool reworkRequired;
  final int reworkIteration;
  final DateTime? reworkDeadlineAt;

  /// Yuborilgan shikoyat holatlari.
  static const filedStatuses = {'open', 'pending', 'submitted', 'in_review', 'under_review', 'created'};

  factory OrderComplaint.fromJson(Map<String, dynamic> d, Map<String, dynamic> details) {
    final raw = d['complaint'] ?? details['complaint'];
    final c = dict(raw);
    final status = str(c['status']).toLowerCase();
    return OrderComplaint(
      available: firstBool([
            c['available'],
            c['can_complain'],
            d['can_complain'],
            d['complaint_available'],
            details['can_complain'],
          ]) ==
          true,
      submitted: c['submitted'] is bool ? c['submitted'] as bool : null,
      status: status.isNotEmpty ? status : (raw is String ? raw.toLowerCase() : ''),
      reason: str(c['reason']),
      deadlineAt: dateOf(c['deadline_at'] ?? d['complaint_deadline_at'] ?? details['complaint_deadline_at']),
      url: str(c['url'] ?? d['complaint_url']),
      resolution: str(c['resolution'] ?? c['action']).toLowerCase(),
      resolutionNote: str(c['resolution_note'] ?? c['note']),
      resolvedAt: dateOf(c['resolved_at']),
      reworkRequired: c['rework_required'] == true,
      reworkIteration: intOf(c['rework_iteration']),
      reworkDeadlineAt: dateOf(c['rework_deadline_at']),
    );
  }
}
