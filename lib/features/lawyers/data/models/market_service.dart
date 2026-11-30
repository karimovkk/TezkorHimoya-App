import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';

/// Sotuvchining xizmati (profil, ro'yxat kartasi,
/// `GET /marketplace/lawyers/{id}/services`).
///
/// Web: `marketplace.ts` → `normMarketService`.
class MarketService {
  const MarketService({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.categoryTitle,
    required this.deliveryMinutes,
    required this.experienceNote,
    required this.advokatRequired,
  });

  final String id;
  final String title;
  final String categoryId;
  final String categoryTitle;
  final num deliveryMinutes;
  final String experienceNote;
  final bool advokatRequired;

  factory MarketService.fromJson(Map<String, dynamic> j) => MarketService(
    id: str(j['id'] ?? j['service_id']),
    title: cleanDocTitle(str(j['title'] ?? j['name'])),
    categoryId: str(j['category_id']),
    categoryTitle: str(j['category_title']),
    deliveryMinutes: numOf(j['delivery_minutes']),
    experienceNote: str(j['experience_note']),
    advokatRequired: j['advokat_required'] == true,
  );
}
