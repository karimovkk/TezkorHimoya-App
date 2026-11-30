import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Xizmat kategoriyasi (`GET /service-categories`, web `getServiceCategories`).
class ServiceCategory {
  const ServiceCategory({required this.id, required this.title, required this.slug});

  final String id;
  final String title;
  final String slug;

  factory ServiceCategory.fromJson(Map<String, dynamic> j) => ServiceCategory(
    id: str(j['id']).trim(),
    title: str(firstNonNull([j['title'], j['name']])).trim(),
    slug: str(j['slug']).trim(),
  );

  /// Javob ro'yxat, `categories`, `items` yoki `data` ichida keladi.
  static List<ServiceCategory> listOfJson(Object? body) => mapList(
    listFrom(body, const ['categories', 'items', 'data']),
    ServiceCategory.fromJson,
  ).where((c) => c.id.isNotEmpty).toList();
}
