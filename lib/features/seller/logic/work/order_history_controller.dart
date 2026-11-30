import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/cases_repository.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_status_entry.dart';

/// Ishga bog'langan buyurtma holati tarixi (eng yangisi birinchi) va
/// advokatning holat o'zgartirishi (`PATCH /orders/{id}/status`; 409 —
/// o'tish mumkin emas).
///
/// Web: `components/portal/OrderStatusPanel.tsx`.
final orderHistoryProvider = AsyncNotifierProvider.autoDispose
    .family<OrderHistoryController, List<OrderStatusEntry>, String>(OrderHistoryController.new);

class OrderHistoryController extends AsyncNotifier<List<OrderStatusEntry>> {
  OrderHistoryController(this.orderId);

  final String orderId;

  @override
  Future<List<OrderStatusEntry>> build() async {
    final rows = await ref.read(casesRepositoryProvider).orderHistory(orderId);
    int at(OrderStatusEntry e) => e.at?.millisecondsSinceEpoch ?? 0;
    return rows..sort((a, b) => at(b) - at(a));
  }

  /// Holatni o'zgartiradi va tarixni qayta o'qiydi.
  Future<void> move(String status, {String note = ''}) async {
    await ref.read(casesRepositoryProvider).moveOrder(orderId, status, note: note);
    if (ref.mounted) ref.invalidateSelf();
  }
}
