import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Buyurtma kimga biriktirilgani va mutaxassis javob berish muddati.
///
/// Web: `assignmentOf` (`law/lib/services/marketplace.ts`).
class OrderAssignment {
  const OrderAssignment({
    required this.status,
    required this.mode,
    required this.deadlineAt,
    required this.responseMinutes,
  });

  /// `waiting_seller_response`, `waiting_seller_acceptance`, ...
  final String status;
  final String mode;

  /// Mutaxassis javob berishi kerak bo'lgan vaqt (`acceptance_deadline_at`).
  final DateTime? deadlineAt;
  final num? responseMinutes;

  /// Holat ham, muddat ham bo'lmasa — null.
  static OrderAssignment? tryParse(Map<String, dynamic> d, Map<String, dynamic> details) {
    final status = str(details['assignment_status'] ?? d['assignment_status']);
    final deadlineRaw = details['acceptance_deadline_at'] ?? d['acceptance_deadline_at'];
    if (status.isEmpty && strOrNull(deadlineRaw) == null) return null;
    final minutes = details['seller_response_minutes'] ?? d['seller_response_minutes'];
    return OrderAssignment(
      status: status,
      mode: str(details['assignment_mode']),
      deadlineAt: dateOf(deadlineRaw),
      responseMinutes: minutes == null ? null : numOf(minutes),
    );
  }
}
