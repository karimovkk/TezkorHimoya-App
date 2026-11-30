import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/order_realtime_event.dart';
import 'package:tezkor_himoya_app/features/orders/data/orders_repository.dart';
import 'package:tezkor_himoya_app/features/orders/logic/orders_state.dart';

/// Mijozning marketplace buyurtmalari (`role_view=client`, 20 tadan).
/// Buyurtma hodisalarida ro'yxat yangilanadi.
///
/// Web: `law/components/marketplace/MarketOrders.tsx` (mijoz ko'rinishi).
final ordersProvider = AsyncNotifierProvider.autoDispose<OrdersController, OrdersState>(OrdersController.new);

class OrdersController extends AsyncNotifier<OrdersState> {
  Timer? _later;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  /// Oxirgi boshlangan [refresh] raqami: eskiroq javob yangisini bosmaydi.
  int _seq = 0;

  OrdersRepository get _repo => ref.read(ordersRepositoryProvider);

  @override
  Future<OrdersState> build() async {
    ref.onDispose(() {
      _later?.cancel();
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((ev) {
      if (OrderRealtimeEvent.tryParse(ev) != null) _refreshSoon();
    });
    _reconnects = socket.reconnected.listen((_) => _refreshSoon());
    return _load();
  }

  Future<OrdersState> _load() async {
    final page = await ref.read(ordersRepositoryProvider).list(offset: 0);
    return OrdersState(items: page.items, hasMore: page.hasMore, firstPage: page.items.length);
  }

  void _refreshSoon() {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 600), () => unawaited(refresh().catchError((_) {})));
  }

  /// Pastga tortib yangilash. Ro'yxat bor bo'lsa, xato tashlanadi (ro'yxat qoladi).
  /// Faqat oxirgi boshlangan chaqiruvning natijasi qo'llanadi.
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

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(s.copyWith(loadingMore: true, clearMoreError: true));
    try {
      final page = await _repo.list(offset: s.items.length);
      if (!ref.mounted) return;
      final cur = state.value ?? s;
      // Shu orada ro'yxat qayta yuklangan: bu sahifa eski ro'yxatniki (yangi
      // holatda `loadingMore` allaqachon o'chiq).
      if (!identical(cur.items, s.items)) return;
      final seen = {for (final o in cur.items) o.id};
      final fresh = page.items.where((o) => seen.add(o.id)).toList();
      state = AsyncData(
        cur.copyWith(items: [...cur.items, ...fresh], hasMore: page.hasMore && fresh.isNotEmpty, loadingMore: false),
      );
    } catch (e) {
      if (!ref.mounted) return;
      final cur = state.value ?? s;
      if (!identical(cur.items, s.items)) return;
      state = AsyncData(cur.copyWith(loadingMore: false, moreError: e));
    }
  }
}
