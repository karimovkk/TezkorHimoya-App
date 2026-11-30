import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_meta.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';

/// `GET /marketplace/lawyers?limit=100&offset=&sort=&include_meta=` sahifasi.
///
/// Ommaviy ro'yxatda faqat TASDIQLANGAN va `userId` si bor sotuvchilar
/// qoladi (web buni mijoz tomonda qiladi, serverga tayanmaydi).
/// Keyingi sahifa offseti — serverdan kelgan XOM qatorlar soni ([rawCount]),
/// filtrlangan ro'yxat uzunligi emas.
///
/// Web: `marketplace.ts` → `listMarketplace`.
class MarketListPage {
  const MarketListPage({required this.items, required this.rawCount, required this.total, required this.meta});

  final List<MarketSeller> items;

  /// Serverdan kelgan qatorlar soni (tasdiqlanmaganlar bilan birga).
  final int rawCount;

  /// Server `total`; bo'lmasa [rawCount].
  final int total;
  final MarketMeta? meta;

  factory MarketListPage.fromJson(Object? body) {
    final j = dict(body);
    final raw = listOf(j['items']);
    final items = mapList(raw, MarketSeller.fromJson).where((s) => s.userId.isNotEmpty && s.verified).toList();
    return MarketListPage(
      items: items,
      rawCount: raw.length,
      total: intOrNull(j['total']) ?? raw.length,
      meta: MarketMeta.fromJsonOrNull(j['meta']),
    );
  }
}
