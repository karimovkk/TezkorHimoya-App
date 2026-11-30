import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_realtime_event.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_result_file.dart';
import 'package:tezkor_himoya_app/features/orders/data/orders_repository.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_live_activity.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_resolution_view.dart';

/// Buyurtma topilmadi (kodli 404 yoki ro'yxatda ham yo'q).
class OrderNotFoundException implements Exception {
  const OrderNotFoundException();

  @override
  String toString() => 'OrderNotFoundException';
}

/// Buyurtma tafsiloti va mijoz amallari (bekor qilish, bekor qilishni
/// so'rash, baholash, shikoyat, call-markaz taklifiga javob, natija faylini
/// yuklab olish). Har amaldan
/// keyin buyurtma qayta o'qiladi (server haqiqati). Shu buyurtmaga oid
/// `/ws/users/me` hodisalarida ham yangilanadi.
///
/// Web: `law/components/marketplace/order/OrderDetailPage.tsx`.
final orderDetailProvider = AsyncNotifierProvider.autoDispose.family<OrderDetailController, MarketOrder, String>(
  OrderDetailController.new,
);

class OrderDetailController extends AsyncNotifier<MarketOrder> {
  OrderDetailController(this.orderId);

  final String orderId;

  Timer? _later;

  /// Oxirgi boshlangan [refresh] raqami: eskiroq javob yangisini bosmaydi.
  int _seq = 0;

  /// Oxirgi tanlov so'rovining imzosi va kaliti (javobi yo'qolgan so'rov
  /// o'sha kalit bilan qayta yuboriladi).
  ({String sig, String key})? _idem;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  OrdersRepository get _repo => ref.read(ordersRepositoryProvider);

  @override
  Future<MarketOrder> build() async {
    ref.onDispose(() {
      _later?.cancel();
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((ev) {
      final e = OrderRealtimeEvent.tryParse(ev);
      if (e != null && e.concerns(orderId, state.value?.workId ?? '')) _refreshSoon();
    });
    _reconnects = socket.reconnected.listen((_) => _refreshSoon());
    return _load();
  }

  Future<MarketOrder> _load() async {
    final o = await ref.read(ordersRepositoryProvider).detail(orderId);
    // Saytda rasmiylashtirilishi kutilayotgan buyurtma ilovada ochilmaydi ([OrderCase.shown]).
    if (o == null || !OrderCase.shown(o)) throw const OrderNotFoundException();
    _toIsland(o);
    return o;
  }

  /// iOS Live Activity ([orderLiveActivityProvider]): sahifadagi yangi holat
  /// orolga darhol (javob kutish sanog'i, "qabul qildi", baholash). Live
  /// Activity yo'q joyda (Android, testlar) — tegilmaydi.
  void _toIsland(MarketOrder o) {
    if (!ref.mounted || !ref.read(liveActivityProvider).enabled) return;
    unawaited(ref.read(orderLiveActivityProvider.notifier).track(o));
  }

  void _refreshSoon() {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 700), () => unawaited(refresh().catchError((_) {})));
  }

  /// Qayta o'qish. Buyurtma ko'rinib turgan bo'lsa, xato tashlanadi.
  /// Bir vaqtda bir nechta chaqiruv bo'lsa (hodisa, amaldan keyin, qo'lda),
  /// faqat oxirgi boshlanganining natijasi qo'llanadi (web: `useOrderDetail`).
  Future<void> refresh() async {
    final my = ++_seq;
    try {
      final next = await _load();
      if (ref.mounted && my == _seq) state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted || my != _seq) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  Future<void> _after() async {
    try {
      await refresh();
    } catch (_) {
      // Amal bajarildi; yangilash keyinroq (hodisa yoki qo'lda).
    }
  }

  MarketOrder get _order => state.requireValue;

  /// Bekor qilish (sabab ixtiyoriy).
  Future<void> cancel(String reason) async {
    await _repo.cancel(_order, reason);
    await _after();
  }

  /// Bekor qilishni so'rash (kamida 3 belgi).
  Future<void> requestCancellationReview(String reason) async {
    await _repo.requestCancellationReview(_order, reason);
    await _after();
  }

  /// Baholash: 1–5.
  Future<void> rate(int rating, String comment) async {
    await _repo.rate(_order, rating: rating, comment: comment);
    await _after();
  }

  /// Shikoyat (kamida 10 belgi).
  Future<void> complain(String reason) async {
    await _repo.complain(_order, reason);
    await _after();
  }

  /// Call-markaz taklifiga javob: [choice] — `reassign`.
  /// Har foydalanuvchi amali — yangi `Idempotency-Key`; faqat javobi
  /// yo'qolgan (tarmoq) so'rov o'zgarishsiz, o'sha kalit bilan qayta ketadi.
  Future<void> chooseResolution(String choice, String note) async {
    final sig = '$orderId:$choice:${note.trim()}';
    final slot = _idem;
    final key = slot != null && slot.sig == sig ? slot.key : newIdempotencyKey();
    _idem = (sig: sig, key: key);
    try {
      await _repo.chooseResolution(_order, choice: choice, reason: note, idemKey: key);
      _idem = null;
    } catch (e) {
      if (!isIdempotencyLost(e)) _idem = null;
      rethrow;
    }
    await _after();
  }

  /// Natija fayli (havola backend yo'li bo'lmasa — null).
  Future<DownloadedFile?> downloadResult(OrderResultFile f) => _repo.downloadResult(f);
}
