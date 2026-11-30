import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Buyurtmadagi bitta mutaxassis almashtirish (`reassignment_history[]`):
/// qachon, kim qaror qildi, mijoz ko'radigan sabab, avvalgi va yangi
/// mutaxassis, yangi mutaxassisning javob muddati va qabul qilingan vaqt.
/// Operatorning ichki izohlari bu javobga kelmaydi.
///
/// Web: `reassignmentOf` (`law/lib/services/marketplace.ts`),
/// `components/marketplace/order/ReassignmentHistory.tsx`.
class ReassignmentEntry {
  const ReassignmentEntry({
    required this.id,
    required this.status,
    required this.previousSeller,
    required this.newSeller,
    required this.operator,
    required this.reason,
    required this.reassignedAt,
    required this.deadlineAt,
    required this.acceptedAt,
  });

  final String id;

  /// Kichik harflarda (`accepted`, `waiting_seller_response`, `declined`, ...).
  final String status;

  /// Ismlar ('' — backend bermagan).
  final String previousSeller;
  final String newSeller;
  final String operator;

  /// Mijoz ko'radigan sabab (`client_visible_reason`).
  final String reason;
  final DateTime? reassignedAt;
  final DateTime? deadlineAt;
  final DateTime? acceptedAt;

  static String _name(Object? v) {
    final d = dict(v);
    return trimmed(d['name'] ?? d['full_name']);
  }

  factory ReassignmentEntry.fromJson(Map<String, dynamic> d) => ReassignmentEntry(
    id: trimmed(d['id']),
    status: trimmed(d['status']).toLowerCase(),
    previousSeller: _name(d['previous_seller']),
    newSeller: _name(d['new_seller']),
    operator: _name(d['operator']),
    reason: trimmed(d['client_visible_reason']),
    reassignedAt: dateOf(d['reassigned_at']),
    deadlineAt: dateOf(d['acceptance_deadline_at']),
    acceptedAt: dateOf(d['accepted_at']),
  );

  /// Buyurtma qatoridan, eng yangisi birinchi (sanasizlari oxirida).
  static List<ReassignmentEntry> listOfOrder(Map<String, dynamic> d, Map<String, dynamic> details) {
    final rows = mapList(d['reassignment_history'] ?? details['reassignment_history'], ReassignmentEntry.fromJson);
    final indexed = [for (var i = 0; i < rows.length; i++) (i, rows[i])]
      ..sort((a, b) {
        final x = a.$2.reassignedAt;
        final y = b.$2.reassignedAt;
        final c = x == null ? (y == null ? 0 : 1) : (y == null ? -1 : y.compareTo(x));
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final x in indexed) x.$2];
  }
}
