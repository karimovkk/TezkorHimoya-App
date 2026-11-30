import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/meta_service.dart';

/// Ro'yxat metama'lumoti (`include_meta=true` bo'lganda, faqat birinchi
/// sahifada so'raladi): filtr variantlari.
///
/// Web: `marketplace.ts` → `normMeta`.
class MarketMeta {
  const MarketMeta({
    required this.sellerTypes,
    required this.regions,
    required this.languages,
    required this.categories,
    required this.services,
    required this.sortOptions,
  });

  final List<String> sellerTypes;
  final List<String> regions;
  final List<String> languages;
  final List<MarketCategory> categories;

  /// ID bo'yicha takrorlarsiz.
  final List<MetaService> services;

  /// Backend e'lon qilgan saralash qiymatlari (masalan `recommended`).
  final List<String> sortOptions;

  /// `meta` obyekt bo'lmasa null.
  static MarketMeta? fromJsonOrNull(Object? v) {
    if (v is! Map) return null;
    final j = dict(v);
    final seen = <String>{};
    final services = mapList(j['services'], MetaService.fromJson)
        .where((s) => s.id.isNotEmpty && seen.add(s.id))
        .toList();
    return MarketMeta(
      sellerTypes: strList(j['seller_types']).map((s) => s.toLowerCase()).toList(),
      regions: strList(j['regions']),
      languages: strList(j['languages']),
      categories: mapList(j['categories'], MarketCategory.fromJson).where((c) => c.id.isNotEmpty).toList(),
      services: services,
      sortOptions: strList(j['sort_options']),
    );
  }
}
