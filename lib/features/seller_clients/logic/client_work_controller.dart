import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller_clients/data/client_work_repository.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_checklist.dart';
import 'package:tezkor_himoya_app/features/seller_clients/data/models/client_work_order.dart';
import 'package:tezkor_himoya_app/features/seller_clients/logic/seller_client_controller.dart';

/// Mijoz kartasidagi buyurtmalar (shu mijozning shu advokat bilan hammasi):
/// faollari — nazorat ro'yxati bilan, qolgani — "Xizmatlari"da.
/// Mijoz kartasi qayta o'qilsa (tortib yangilash) — bu ham qayta o'qiladi.
/// Qo'lda qo'shilgan, buyurtmasiz mijozda so'rov yuborilmaydi.
final clientWorkProvider = AsyncNotifierProvider.autoDispose
    .family<ClientWorkController, List<ClientWorkOrder>, String>(ClientWorkController.new);

class ClientWorkController extends AsyncNotifier<List<ClientWorkOrder>> {
  ClientWorkController(this.clientId);

  final String clientId;

  @override
  Future<List<ClientWorkOrder>> build() async {
    final d = await ref.watch(sellerClientProvider(clientId).future);
    if (d == null || (d.orders.isEmpty && d.userId.isEmpty)) return const [];
    return ref.read(clientWorkRepositoryProvider).orders(d);
  }
}

/// Nazorat ro'yxati kaliti: buyurtma va server bergan havola.
typedef ClientChecklistKey = ({String orderId, String url});

/// Bitta buyurtmaning nazorat ro'yxati (null — ro'yxat yo'q). Bandni
/// belgilash darhol ko'rinadi, server javobi bilan almashadi; xato bo'lsa
/// faqat shu band avvalgi holatiga qaytadi va xato tashlanadi.
final clientChecklistProvider = AsyncNotifierProvider.autoDispose
    .family<ClientChecklistController, ClientChecklist?, ClientChecklistKey>(ClientChecklistController.new);

class ClientChecklistController extends AsyncNotifier<ClientChecklist?> {
  ClientChecklistController(this.key);

  final ClientChecklistKey key;

  ClientWorkRepository get _repo => ref.read(clientWorkRepositoryProvider);

  @override
  Future<ClientChecklist?> build() => _repo.checklist(key.orderId, key.url);

  /// Bandning holatini o'zgartiradi ([comment] — izohli bandda yozilgan matn).
  Future<void> setStatus(ClientCheckItem item, ClientCheckStatus next, {String? comment}) async {
    final before = state.value;
    if (before == null) return;
    state = AsyncData(before.withItem(item.withStatus(next, comment: comment)));
    try {
      final fresh = await _repo.setStatus(key.orderId, item, next, comment: comment);
      if (!ref.mounted) return;
      if (fresh != null && fresh.items.isNotEmpty) {
        state = AsyncData(fresh);
      } else {
        await _quietReload();
      }
    } catch (_) {
      final now = state.value;
      if (ref.mounted && now != null) state = AsyncData(now.withItem(item));
      rethrow;
    }
  }

  Future<void> _quietReload() async {
    try {
      final next = await _repo.checklist(key.orderId, key.url);
      if (ref.mounted && next != null) state = AsyncData(next);
    } catch (_) {}
  }
}
