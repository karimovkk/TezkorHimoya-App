import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';

/// Buyurtmalar ro'yxati holati (sahifalab yuklanadi).
class OrdersState {
  const OrdersState({
    required this.items,
    required this.hasMore,
    this.firstPage = -1,
    this.loadingMore = false,
    this.moreError,
  });

  /// Yuklangan hamma buyurtmalar (sahifalash shu ro'yxat bo'yicha).
  final List<MarketOrder> items;
  final bool hasMore;

  /// Birinchi sahifadagi buyurtmalar soni ([items] boshi; -1 — hammasi).
  /// "Navbat sizda" buyurtmalari faqat shular ichidan tepaga chiqadi: keyingi
  /// sahifa yuklanganda ro'yxat tepasi sakramaydi (yangi sahifa faqat pastga qo'shiladi).
  final int firstPage;
  final bool loadingMore;

  /// Keyingi sahifani yuklashdagi xato (ro'yxat ko'rinib turadi).
  final Object? moreError;

  /// Birinchi sahifadagi buyurtmalar.
  Iterable<MarketOrder> get head => firstPage < 0 ? items : items.take(firstPage);

  /// Ilovada ko'rsatiladigan buyurtmalar ([OrderCase.shown]): saytda
  /// rasmiylashtirilishi kutilayotganlari chiqmaydi.
  List<MarketOrder> get visible => [
    for (final o in items)
      if (OrderCase.shown(o)) o,
  ];

  OrdersState copyWith({
    List<MarketOrder>? items,
    bool? hasMore,
    bool? loadingMore,
    Object? moreError,
    bool clearMoreError = false,
  }) => OrdersState(
    items: items ?? this.items,
    hasMore: hasMore ?? this.hasMore,
    firstPage: firstPage,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: clearMoreError ? null : (moreError ?? this.moreError),
  );
}
