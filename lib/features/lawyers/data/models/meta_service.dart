import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';

/// Filtr va AI tavsiyasi uchun xizmat: `{id, title, category_id}`.
///
/// Web: `marketplace.ts` → `normMeta.services`, `aiSearchMarketplace.suggestedServices`.
class MetaService {
  const MetaService({required this.id, required this.title, required this.categoryId});

  final String id;
  final String title;
  final String categoryId;

  /// `meta.services[]` elementi.
  factory MetaService.fromJson(Map<String, dynamic> j) =>
      MetaService(id: str(j['id']), title: cleanDocTitle(str(j['title'])), categoryId: str(j['category_id']));

  /// AI javobidagi `suggested_services[]` (`id|service_id`, `title|name`).
  factory MetaService.fromSuggested(Map<String, dynamic> j) => MetaService(
    id: str(j['id'] ?? j['service_id']),
    title: cleanDocTitle(str(j['title'] ?? j['name'])),
    categoryId: str(j['category_id']),
  );
}
