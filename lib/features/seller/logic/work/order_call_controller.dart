import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';

/// Buyurtmadagi qo'ng'iroq tugmalari holati: tugmalar, "buyurtma
/// tasdiqlangach ochiladi" (qulf izohi) yoki hech narsa.
enum OrderCallView { buttons, notYet, none }

/// Shu sessiyada server qo'ng'iroqni rad etgan (403) buyurtmalar — shu
/// buyurtmada tugmalar qaytib chiqmaydi.
final orderCallRefusalsProvider = NotifierProvider<OrderCallRefusals, Set<String>>(OrderCallRefusals.new);

class OrderCallRefusals extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    // Boshqa hisobga o'tilsa — qaytadan.
    ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    return const {};
  }

  void refuse(String orderId) {
    if (!state.contains(orderId)) state = {...state, orderId};
  }
}

/// Buyurtma sahifasidan mijozga audio/video qo'ng'iroq (buyurtma tasdiqlangach).
///
/// Web: `components/marketplace/order/OrderActions.tsx` (`calls`, `call`),
/// `ContactAdvocate.tsx` (`callStateOf`).
abstract final class OrderCalls {
  /// Qaysi ko'rinish: yopilgan buyurtma, rad etilgan (403) yoki xabarlar
  /// hisobga yopiq ([chatLocked]) — hech narsa; bayroqlar ruxsat bersa —
  /// tugmalar; buyurtma hali tasdiqlanmagan — qulf izohi.
  static OrderCallView viewOf(SellerOrder o, {bool refused = false, bool chatLocked = false}) {
    if (closedPhases.contains(marketPhaseOf(o)) || refused || chatLocked) return OrderCallView.none;
    final f = o.callFlags;
    if (f.canCreateCall && f.callsAllowed && o.roomId.isNotEmpty && f.types.isNotEmpty) return OrderCallView.buttons;
    if (!o.cleared) return OrderCallView.notYet;
    return OrderCallView.none;
  }

  /// Qo'ng'iroq: xonadagi jonli qo'ng'iroqqa qo'shiladi yoki yangisini
  /// yaratadi (`POST /secure-chats/{room}/calls`, mijoz taklif qilinadi).
  /// [title] — qo'ng'iroq ekranidagi nom.
  static Future<CallSession> start(Ref ref, SellerOrder o, {required bool video, required String title}) => ref
      .read(sellerOrdersRepositoryProvider)
      .startCall(o, video: video, title: title, me: ref.read(sessionProvider).user?.id ?? '');
}

/// Qo'ng'iroq boshlash (UI `WidgetRef` dan chaqiradi; testlarda soxta ombor).
final orderCallStarterProvider = Provider<OrderCallStarter>(OrderCallStarter.new);

class OrderCallStarter {
  OrderCallStarter(this._ref);

  final Ref _ref;

  Future<CallSession> start(SellerOrder o, {required bool video, required String title}) =>
      OrderCalls.start(_ref, o, video: video, title: title);
}
