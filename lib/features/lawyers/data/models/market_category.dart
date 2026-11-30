import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Sotuvchi yoki meta ichidagi kategoriya: `{id, title|name, slug}`.
///
/// Web: `law/lib/services/marketplace.ts` → `normCategory`.
class MarketCategory {
  const MarketCategory({required this.id, required this.title, required this.slug});

  final String id;
  final String title;
  final String slug;

  factory MarketCategory.fromJson(Map<String, dynamic> j) => MarketCategory(
        id: str(j['id']),
        title: str(j['title'] ?? j['name']),
        slug: str(j['slug']),
      );
}
