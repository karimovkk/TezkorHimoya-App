import 'package:tezkor_himoya_app/features/lawyers/data/models/category_node.dart';

/// Daraxtning tekis qatori: tugun, chuqurligi, yo'li (nomlar) va ota-bobolari.
///
/// Web: `categoryTree.ts` → `flattenCategoryTree`, `descendantIds`,
/// `categoryPathLabel`.
class CategoryRow {
  const CategoryRow({required this.node, required this.depth, required this.path, required this.ancestors});

  final CategoryNode node;
  final int depth;

  /// Ildizdan shu tugungacha nomlar.
  final List<String> path;

  /// Ota-bobolar ID'lari.
  final List<String> ancestors;

  static const pathSeparator = ' › ';

  /// "A › B" ko'rinishidagi nom ([format] — har bo'lak nomini tarjima qilish).
  String pathLabel([String Function(String title)? format]) =>
      path.map(format ?? (s) => s).join(pathSeparator);

  static List<CategoryRow> flatten(List<CategoryNode> nodes) {
    final rows = <CategoryRow>[];
    final seen = <String>{};
    void walk(List<CategoryNode> list, int depth, List<String> path, List<String> ancestors) {
      for (final node in list) {
        if (node.id.isEmpty || !seen.add(node.id)) continue;
        final here = [...path, node.title];
        rows.add(CategoryRow(node: node, depth: depth, path: here, ancestors: ancestors));
        if (node.children.isNotEmpty && depth < CategoryNode.maxDepth) {
          walk(node.children, depth + 1, here, [...ancestors, node.id]);
        }
      }
    }

    walk(nodes, 0, const [], const []);
    return rows;
  }

  /// Faol qatorlar: o'chirilgan tugun va uning barcha avlodlari tashlanadi.
  static List<CategoryRow> activeOnly(List<CategoryRow> rows) {
    final off = {for (final r in rows) if (!r.node.isActive) r.node.id};
    return rows.where((r) => !off.contains(r.node.id) && !r.ancestors.any(off.contains)).toList();
  }

  /// [id] ning barcha avlodlari.
  static Set<String> descendantIds(String id, List<CategoryRow> rows) {
    if (id.isEmpty) return {};
    return {for (final r in rows) if (r.ancestors.contains(id)) r.node.id};
  }
}
