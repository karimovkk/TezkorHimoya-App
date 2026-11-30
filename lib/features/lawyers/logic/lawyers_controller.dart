import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_meta.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';

/// Yuklangan ro'yxat holati.
class LawyersListState {
  const LawyersListState({
    required this.items,
    required this.rawCount,
    required this.total,
    required this.meta,
    this.loadingMore = false,
  });

  /// Tasdiqlangan sotuvchilar, `userId` bo'yicha takrorlarsiz, backend tartibida.
  final List<MarketSeller> items;

  /// Serverdan olingan qatorlar soni — keyingi sahifa offseti.
  final int rawCount;
  final int total;
  final MarketMeta? meta;
  final bool loadingMore;

  bool get hasMore => rawCount < total;

  LawyersListState copyWith({
    List<MarketSeller>? items,
    int? rawCount,
    int? total,
    MarketMeta? meta,
    bool? loadingMore,
  }) =>
      LawyersListState(
        items: items ?? this.items,
        rawCount: rawCount ?? this.rawCount,
        total: total ?? this.total,
        meta: meta ?? this.meta,
        loadingMore: loadingMore ?? this.loadingMore,
      );
}

/// `GET /marketplace/lawyers`: birinchi sahifa `include_meta=true` bilan,
/// keyingilari `offset = rawCount` bilan. Filtr va qidiruv mijoz tomonda.
final lawyersListProvider =
    AsyncNotifierProvider.autoDispose<LawyersController, LawyersListState>(LawyersController.new);

class LawyersController extends AsyncNotifier<LawyersListState> {
  /// Har doim `recommended`: backend tartibi (pullik reklama bo'yicha) saqlanadi.
  /// `meta.sort_options` dagi boshqa qiymatlar backendda tasdiqlanmagan (web ham
  /// faqat shuni yuboradi).
  static const sort = 'recommended';

  MarketMeta? _meta;

  LawyersRepository get _repo => ref.read(lawyersRepositoryProvider);

  @override
  Future<LawyersListState> build() => _firstPage();

  Future<LawyersListState> _firstPage() async {
    final page = await _repo.sellers(offset: 0, sort: sort, includeMeta: _meta == null);
    _meta = page.meta ?? _meta;
    return LawyersListState(
      items: _dedupe(page.items),
      rawCount: page.rawCount,
      total: page.total,
      meta: _meta,
    );
  }

  static List<MarketSeller> _dedupe(Iterable<MarketSeller> list) {
    final seen = <String>{};
    return [for (final s in list) if (seen.add(s.userId)) s];
  }

  /// Tortib yangilash: birinchi sahifa qayta yuklanadi (meta keshda qoladi).
  Future<void> refresh() async {
    final next = await AsyncValue.guard(_firstPage);
    if (!ref.mounted) return;
    if (next.hasError && state.hasValue) {
      // Eski ro'yxat qoladi, xato chaqiruvchiga qaytariladi.
      Error.throwWithStackTrace(next.error!, next.stackTrace ?? StackTrace.current);
    }
    state = next;
  }

  /// Keyingi sahifa. Xato bo'lsa tashlanadi (ro'yxat o'zgarmaydi).
  ///
  /// Sahifa faqat ro'yxat hali so'ralgan offsetda tugasa qo'shiladi: yo'lda
  /// tortib yangilash ro'yxatni almashtirgan bo'lsa, bu sahifa unga ulanmaydi.
  Future<void> loadMore() async {
    final cur = state.value;
    if (cur == null || cur.loadingMore || !cur.hasMore) return;
    state = AsyncData(cur.copyWith(loadingMore: true));
    try {
      final page = await _repo.sellers(offset: cur.rawCount, sort: sort, includeMeta: false);
      if (!ref.mounted) return;
      final now = state.value;
      if (now == null || now.rawCount != cur.rawCount) return;
      final loaded = now.rawCount + page.rawCount;
      state = AsyncData(now.copyWith(
        items: _dedupe([...now.items, ...page.items]),
        rawCount: loaded,
        // Bo'sh sahifa yoki `total` yuklanganidan kichik — boshqa sahifa yo'q.
        total: page.rawCount == 0 || page.total < loaded ? loaded : page.total,
        loadingMore: false,
      ));
    } catch (_) {
      final now = state.value;
      if (!ref.mounted || now == null || now.rawCount != cur.rawCount) return;
      state = AsyncData(now.copyWith(loadingMore: false));
      rethrow;
    }
  }
}
