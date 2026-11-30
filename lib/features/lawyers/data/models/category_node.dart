import 'dart:math' as math;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';

/// Xizmat kategoriyalari daraxtining tuguni
/// (`GET /marketplace/service-category-tree`).
///
/// Javob massiv yoki `{items|data|categories|results}`; tugun:
/// `id|category_id|uuid`, `parent_id|parentId`, `slug`, `title|name|label`,
/// `discovery_terms` (massiv yoki vergul/nuqtali vergul/qator bilan ajratilgan
/// matn), `sort_order`, `is_active|active|isActive`, `children|subcategories`.
/// Tekis ro'yxat `parent_id` bo'yicha joylashtiriladi va `sort_order` bo'yicha
/// saralanadi.
///
/// Web: `law/lib/services/categoryTree.ts` → `normCategoryTree`.
class CategoryNode {
  const CategoryNode({
    required this.id,
    required this.parentId,
    required this.slug,
    required this.title,
    required this.description,
    required this.discoveryTerms,
    required this.sortOrder,
    required this.isActive,
    required this.childrenCount,
    required this.children,
  });

  final String id;
  final String parentId;
  final String slug;
  final String title;
  final String description;

  /// Qidiruv uchun qo'shimcha so'zlar (kirill va lotin).
  final List<String> discoveryTerms;
  final num sortOrder;
  final bool isActive;
  final int childrenCount;
  final List<CategoryNode> children;

  static const maxDepth = 32;

  /// Javobdan daraxt ildizlari.
  static List<CategoryNode> treeFromJson(Object? body) {
    final List<dynamic> list;
    if (body is List) {
      list = body;
    } else {
      final j = dict(body);
      list = listOf(j['items'] ?? j['data'] ?? j['categories'] ?? j['results']);
    }
    final seen = <String>{};
    final roots = _sortDrafts([
      for (final x in list) ?_draftOf(x, '', 0, seen),
    ]);
    return _nestFlatRoots(roots).map((d) => d.freeze()).toList();
  }
}

class _Draft {
  _Draft({
    required this.id,
    required this.parentId,
    required this.slug,
    required this.title,
    required this.description,
    required this.terms,
    required this.sortOrder,
    required this.isActive,
    required this.childrenCount,
    required this.children,
  });

  final String id;
  final String parentId;
  final String slug;
  final String title;
  final String description;
  final List<String> terms;
  final num sortOrder;
  final bool isActive;
  int childrenCount;
  List<_Draft> children;

  CategoryNode freeze() => CategoryNode(
        id: id,
        parentId: parentId,
        slug: slug,
        title: title,
        description: description,
        discoveryTerms: terms,
        sortOrder: sortOrder,
        isActive: isActive,
        childrenCount: childrenCount,
        children: children.map((c) => c.freeze()).toList(),
      );
}

List<_Draft> _sortDrafts(List<_Draft> list) => stableSorted(list, (a, b) => a.sortOrder.compareTo(b.sortOrder));

List<String> _termsOf(Object? v) {
  final List<dynamic> list = v is List ? v : (v is String ? v.split(RegExp('[,;\n]')) : const []);
  final seen = <String>{};
  final out = <String>[];
  for (final x in list) {
    final d = dict(x);
    final s = (x is String || x is num ? '$x' : str(d['value'] ?? d['term'] ?? d['text'] ?? d['label'])).trim();
    if (s.isEmpty || !seen.add(s.toLowerCase())) continue;
    out.add(s);
  }
  return out;
}

bool _activeOf(Map<String, dynamic> d) {
  final v = d['is_active'] ?? d['active'] ?? d['isActive'];
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return !RegExp(r'^(false|0|no|off|inactive)$', caseSensitive: false).hasMatch(v.trim());
  return true;
}

_Draft? _draftOf(Object? v, String parentId, int depth, Set<String> seen) {
  if (v is! Map) return null;
  final d = dict(v);
  final id = str(d['id'] ?? d['category_id'] ?? d['uuid']).trim();
  if (id.isEmpty || seen.contains(id)) return null;
  seen.add(id);
  final raw = listOf(d['children'] ?? d['subcategories']);
  final children = depth >= CategoryNode.maxDepth
      ? <_Draft>[]
      : _sortDrafts([for (final c in raw) ?_draftOf(c, id, depth + 1, seen)]);
  final slug = str(d['slug']).trim();
  final title = str(d['title'] ?? d['name'] ?? d['label']).trim();
  final ownParent = str(d['parent_id'] ?? d['parentId']).trim();
  return _Draft(
    id: id,
    parentId: ownParent.isNotEmpty && ownParent != id ? ownParent : parentId,
    slug: slug,
    title: title.isNotEmpty ? title : (slug.isNotEmpty ? slug : id),
    description: str(d['description']).trim(),
    terms: _termsOf(d['discovery_terms'] ?? d['discoveryTerms']),
    sortOrder: numOf(d['sort_order'] ?? d['sortOrder'], 0),
    isActive: _activeOf(d),
    childrenCount: math.max(0, intOf(d['children_count'] ?? d['childrenCount'], children.length)),
    children: children,
  );
}

/// Tekis ro'yxatdagi (ildiz sifatida kelgan) tugunlarni `parentId` bo'yicha
/// ota tugun ichiga joylaydi. Aylana bog'lanish bo'lsa, ildizda qoladi.
List<_Draft> _nestFlatRoots(List<_Draft> roots) {
  final byId = {for (final n in roots) n.id: n};
  bool reaches(String from, String target) {
    final seen = <String>{};
    for (var cur = byId[from]; cur != null && !seen.contains(cur.id); cur = byId[cur.parentId]) {
      if (cur.id == target) return true;
      seen.add(cur.id);
    }
    return false;
  }

  final touched = <_Draft>{};
  final out = <_Draft>[];
  for (final n in roots) {
    final parent = n.parentId.isNotEmpty ? byId[n.parentId] : null;
    if (parent == null || identical(parent, n) || reaches(parent.id, n.id)) {
      out.add(n);
      continue;
    }
    parent.children = [...parent.children, n];
    touched.add(parent);
  }
  for (final p in touched) {
    p.children = _sortDrafts(p.children);
    p.childrenCount = math.max(p.childrenCount, p.children.length);
  }
  return out;
}
