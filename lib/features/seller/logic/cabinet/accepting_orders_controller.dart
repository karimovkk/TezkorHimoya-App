import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Advokat/yurist yangi buyurtma qabul qilyaptimi (2026-11-23,
/// BACKEND_FIXES_LIVE "Accepting orders"): `GET` / `PUT
/// /lawyers/me/accepting-orders {enabled}`. Pauzada sotuvchiga yangi
/// avto-biriktirilgan buyurtma va Tezkor so'rov kelmaydi.
///
/// - Qiymat: serverdan; o'qib bo'lmasa — sessiyadagi kabinet
///   (`accepting_orders`). Ikkalasi ham noma'lum (yo'l yo'q) — null: kalit
///   ko'rsatilmaydi.
/// - [AcceptingOrdersController.set] — darhol (optimistik) almashadi; server
///   rad etsa, oldingi qiymat qaytadi va xato chaqiruvchiga tashlanadi.
///   Saqlangach kabinet qayta o'qiladi: `available_actions.accept_orders`
///   ham shu kalitga bog'liq (Buyurtmalar tabi, javob tugmalari).
final acceptingOrdersProvider = AsyncNotifierProvider.autoDispose<AcceptingOrdersController, bool?>(
  AcceptingOrdersController.new,
);

class AcceptingOrdersController extends AsyncNotifier<bool?> {
  /// Kabinetdagi qiymat (`accepting_orders`; bool bo'lmasa null).
  bool? _cabinetValue() {
    final v = ref.read(sessionProvider).seller?.raw['accepting_orders'];
    return v is bool ? v : null;
  }

  @override
  Future<bool?> build() async {
    try {
      return await ref.read(sellerServicesRepositoryProvider).acceptingOrders() ?? _cabinetValue();
    } catch (_) {
      // Tarmoq yoki server xatosi: kabinetdagi qiymat; u ham bo'lmasa — xato.
      final cached = _cabinetValue();
      if (cached != null) return cached;
      rethrow;
    }
  }

  /// Yoqadi yoki pauzaga qo'yadi. Xato bo'lsa oldingi holat qaytadi va xato
  /// tashlanadi (UI qisqa xabar ko'rsatadi).
  Future<void> set(bool enabled) async {
    final before = state.value;
    state = AsyncData(enabled);
    try {
      final saved = await ref.read(sellerServicesRepositoryProvider).setAcceptingOrders(enabled);
      if (!ref.mounted) return;
      state = AsyncData(saved);
      // Kabinet (va `accept_orders`) yangilanadi — xato bo'lsa jim.
      unawaited(ref.read(sessionProvider.notifier).reloadSellerAccess().then((_) {}, onError: (_) {}));
    } catch (_) {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    }
  }
}
