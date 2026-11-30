import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

/// Sotuvchining marketplace buyurtmalari (`role_view=seller`, 20 tadan).
/// Birinchi sahifaga `GET /orders` dagi javob kutayotgan biriktirishlar
/// qo'shiladi (sotuvchi ro'yxatida bo'lmaydi). Hodisalarda yangilanadi:
/// ochilgan sahifalar qayta o'qiladi, eskirgan javob yangisining ustiga
/// yozilmaydi (web `MarketOrders` `seq`).
///
/// Web: `components/marketplace/MarketOrders.tsx` (`view="seller"`).
final sellerOrdersProvider = AsyncNotifierProvider.autoDispose<SellerOrdersController, SellerOrdersState>(
  SellerOrdersController.new,
);

class SellerOrdersController extends AsyncNotifier<SellerOrdersState> {
  Timer? _later;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  /// Har yuklashda oshadi: kech qolgan `refresh` yoki `loadMore` javobi
  /// keyingi (yangiroq) ro'yxatni almashtirmaydi.
  int _gen = 0;

  SellerOrdersRepository get _repo => ref.read(sellerOrdersRepositoryProvider);

  @override
  Future<SellerOrdersState> build() async {
    _gen++;
    ref.onDispose(() {
      _later?.cancel();
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((ev) {
      if (WorkEvents.isMarketplace(ev)) _refreshSoon();
    });
    _reconnects = socket.reconnected.listen((_) => _refreshSoon());
    // Siyosat yuklangach (`opportunities` ochilsa) biriktirishlar qo'shiladi.
    _discover = ref.watch(sessionProvider.select(canDiscoverAssignments));
    return _load();
  }

  bool _discover = false;

  /// Ro'yxat boshidan kamida [rows] qator (birinchi sahifa har doim).
  Future<SellerOrdersState> _load({int rows = 0}) async {
    final page = await _repo.head(rows);
    var extra = <SellerOrder>[];
    if (_discover) {
      try {
        extra = (await _repo.assignments({for (final o in page.items) o.id})).where(awaitingSeller).toList();
      } catch (_) {
        // Qo'shimcha ro'yxat bo'lmasa ham asosiy ro'yxat ko'rinadi.
      }
    }
    final seen = <String>{};
    final items = [...extra, ...page.items].where((o) => seen.add(o.id)).toList();
    return SellerOrdersState(items: items, hasMore: page.hasMore, pagedCount: page.items.length);
  }

  void _refreshSoon() {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 600), () => unawaited(refresh().catchError((_) {})));
  }

  /// Ketayotgan yangilash va uning tugashini kutayotgan yana bitta so'rov.
  Future<void>? _running;
  bool _again = false;

  /// Pastga tortib yangilash. Ro'yxat bor bo'lsa, xato tashlanadi.
  /// Allaqachon ochilgan sahifalar ham qayta o'qiladi (ro'yxat qisqarmaydi).
  ///
  /// Bir vaqtda kelgan chaqiruvlar birlashadi (bir nechta kartaning muddati
  /// birga tugadi, hodisa va tortib yangilash): yangilash ketayotganda
  /// kelgani o'sha so'rovni kutadi va tugagach BITTA qo'shimcha yangilash
  /// bo'ladi (orada o'zgargan ma'lumot yo'qolmaydi) — production'ga so'rovlar
  /// to'lqini ketmaydi.
  Future<void> refresh() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    final future = _refresh();
    _running = future;
    return future.whenComplete(() {
      if (!identical(_running, future)) return;
      _running = null;
      if (_again && ref.mounted) {
        _again = false;
        unawaited(refresh().catchError((_) {}));
      }
    });
  }

  Future<void> _refresh() async {
    final gen = ++_gen;
    try {
      final next = await _load(rows: state.value?.pagedCount ?? 0);
      if (!ref.mounted || gen != _gen) return;
      state = AsyncData(next);
    } catch (e, st) {
      if (!ref.mounted || gen != _gen) return;
      final cur = state.value;
      if (cur == null) {
        state = AsyncError(e, st);
        return;
      }
      // Shu yangilash tashlagan `loadMore` belgisi qolib ketmasin.
      if (cur.loadingMore) state = AsyncData(cur.copyWith(loadingMore: false));
      rethrow;
    }
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    final gen = _gen;
    state = AsyncData(s.copyWith(loadingMore: true, clearMoreError: true));
    try {
      final page = await _repo.page(offset: s.pagedCount);
      if (!ref.mounted) return;
      final cur = state.value ?? s;
      // Shu orada ro'yxat yangilangan (yoki yangilanmoqda): bu sahifa eski
      // `offset` bo'yicha olingan — tashlanadi, yangilash o'zi to'liq o'qiydi.
      if (gen != _gen || cur.pagedCount != s.pagedCount) return;
      final seen = {for (final o in cur.items) o.id};
      final fresh = page.items.where((o) => seen.add(o.id)).toList();
      state = AsyncData(
        cur.copyWith(
          items: [...cur.items, ...fresh],
          hasMore: page.hasMore && fresh.isNotEmpty,
          pagedCount: cur.pagedCount + page.items.length,
          loadingMore: false,
        ),
      );
    } catch (e) {
      if (!ref.mounted || gen != _gen) return;
      state = AsyncData((state.value ?? s).copyWith(loadingMore: false, moreError: e));
    }
  }
}
