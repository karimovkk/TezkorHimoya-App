import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';

/// Buyurtmalar qidiruvi (2026-11-23, web `MarketOrders` — `haystackOf`):
/// xizmat (yoki paket) nomi, ISH raqami va mijoz; kirill/lotin farqi yo'q.
bool sellerOrderMatches(SellerOrder o, String query) =>
    workMatches([o.title, o.workId, o.clientName].join(' '), query);

/// Sotuvchi buyurtmalari ro'yxati (sahifalangan).
class SellerOrdersState {
  const SellerOrdersState({
    required this.items,
    required this.hasMore,
    required this.pagedCount,
    this.loadingMore = false,
    this.moreError,
  });

  /// Javob kutayotgan biriktirishlar boshida.
  final List<SellerOrder> items;
  final bool hasMore;

  /// Sahifalardan kelgan qatorlar soni (keyingi sahifa `offset` i).
  final int pagedCount;
  final bool loadingMore;
  final Object? moreError;

  SellerOrdersState copyWith({
    List<SellerOrder>? items,
    bool? hasMore,
    int? pagedCount,
    bool? loadingMore,
    Object? moreError,
    bool clearMoreError = false,
  }) => SellerOrdersState(
    items: items ?? this.items,
    hasMore: hasMore ?? this.hasMore,
    pagedCount: pagedCount ?? this.pagedCount,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: clearMoreError ? null : (moreError ?? this.moreError),
  );
}
