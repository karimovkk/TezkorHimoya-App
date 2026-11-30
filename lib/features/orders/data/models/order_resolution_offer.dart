import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/orders/data/order_text.dart';

/// Call-markazning mijozga taklifi (`resolution.offer`): boshqa mutaxassis.
/// Muddat serverniki, ilova faqat qolgan vaqtni ko'rsatadi.
///
/// Web: `offerOf` (`law/lib/services/resolution.ts`).
class OrderResolutionOffer {
  const OrderResolutionOffer({
    required this.id,
    required this.status,
    required this.options,
    required this.deadlineAt,
    required this.message,
    required this.selectedChoice,
    required this.selectedAt,
  });

  final String id;

  /// `pending_client_choice`, `selected`, `expired`, ...
  final String status;

  /// Taklif qilingan yo'llar (ilovada faqat `reassign` tanlanadi).
  final List<String> options;
  final DateTime? deadlineAt;

  /// Operatorning mijozga yozgan matni.
  final String message;
  final String selectedChoice;
  final DateTime? selectedAt;

  /// `id` ham, `status` ham bo'lmasa — null.
  static OrderResolutionOffer? tryParse(Object? v) {
    final d = dict(v);
    final id = str(d['id']);
    if (id.isEmpty && str(d['status']).isEmpty) return null;
    return OrderResolutionOffer(
      id: id,
      status: str(d['status']),
      options: listOf(d['options']).map((x) => str(x)).where((s) => s.isNotEmpty).toList(),
      deadlineAt: dateOf(d['deadline_at']),
      message: withoutSettlement(str(d['message'])),
      selectedChoice: str(d['selected_choice']),
      selectedAt: dateOf(d['selected_at']),
    );
  }
}
