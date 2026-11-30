import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Buyurtma holati tarixining qatori (`GET /orders/{id}/status-history`).
///
/// Web: `getOrderStatusHistory` (`law/lib/services/backend.ts`).
class OrderStatusEntry {
  const OrderStatusEntry({required this.status, required this.note, required this.at});

  final String status;
  final String note;
  final DateTime? at;

  factory OrderStatusEntry.fromJson(Map<String, dynamic> d) => OrderStatusEntry(
        status: str(d['status'] ?? d['stage']),
        note: str(d['note']),
        at: dateOf(d['created_at'] ?? d['at']),
      );
}
