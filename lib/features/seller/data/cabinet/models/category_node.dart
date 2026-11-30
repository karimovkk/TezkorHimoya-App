import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Kategoriya daraxti tuguni (`GET /service-categories/tree`): ildiz
/// kategoriyaning bolalari — tajriba formasidagi subkategoriyalar.
class CategoryNode {
  const CategoryNode({
    required this.id,
    required this.parentId,
    required this.slug,
    required this.title,
    required this.children,
  });

  final String id;
  final String parentId;
  final String slug;
  final String title;
  final List<CategoryNode> children;

  factory CategoryNode.fromJson(Map<String, dynamic> j) => CategoryNode(
        id: str(j['id']).trim(),
        parentId: str(j['parent_id']).trim(),
        slug: str(j['slug']).trim(),
        title: str(firstNonNull([j['title'], j['name']])).trim(),
        children: mapList(j['children'], CategoryNode.fromJson).where((c) => c.id.isNotEmpty).toList(),
      );

  /// Javob ro'yxat yoki `{items}`.
  static List<CategoryNode> listOfJson(Object? body) =>
      mapList(listFrom(body, const ['items']), CategoryNode.fromJson).where((n) => n.id.isNotEmpty).toList();
}
