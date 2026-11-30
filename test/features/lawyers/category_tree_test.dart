import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_node.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_row.dart';

void main() {
  test('real production sample (docs/backend_samples)', () {
    final body = jsonDecode(File('docs/backend_samples/marketplace_service-category-tree.json').readAsStringSync());
    final roots = CategoryNode.treeFromJson(body);
    expect(roots.length, 33);
    expect(roots.first.slug, 'uy-joy-va-kochmas-mulk', reason: 'sorted by sort_order (2 first)');
    expect(roots.first.title, 'Уй-жой ва кўчмас мулк');
    expect(roots.first.discoveryTerms, contains('kvartira'));
    expect(roots.every((n) => n.isActive), isTrue);
    final rows = CategoryRow.flatten(roots);
    expect(rows.length, 33);
    expect(rows.first.pathLabel(), 'Уй-жой ва кўчмас мулк');
  });

  test('flat list nested by parent_id, sorted, inactive branches dropped', () {
    final roots = CategoryNode.treeFromJson({
      'categories': [
        {'id': 'b', 'name': 'Bola', 'parent_id': 'a', 'sort_order': 2},
        {'id': 'a', 'title': 'Ota', 'sort_order': 1, 'discovery_terms': 'uy; kvartira,\nijara'},
        {'id': 'c', 'label': 'Bola 2', 'parentId': 'a', 'sort_order': 1, 'is_active': 'inactive'},
        {'id': 'd', 'parent_id': 'c', 'sortOrder': 1, 'active': 1},
        {'uuid': 'e', 'slug': 'faqat-slug', 'sort_order': 9},
        {'id': 'a', 'title': 'Takror'},
        {'title': 'IDsiz'},
      ],
    });
    expect(roots.map((n) => n.id), ['a', 'e']);
    final a = roots.first;
    expect(a.discoveryTerms, ['uy', 'kvartira', 'ijara']);
    expect(a.children.map((n) => n.id), ['c', 'b'], reason: 'children sorted by sort_order');
    expect(a.childrenCount, 2);
    expect(a.children.first.isActive, isFalse);
    expect(roots.last.title, 'faqat-slug');

    final rows = CategoryRow.flatten(roots);
    expect(rows.map((r) => r.node.id), ['a', 'c', 'd', 'b', 'e']);
    final d = rows.firstWhere((r) => r.node.id == 'd');
    expect(d.ancestors, ['a', 'c']);
    expect(d.pathLabel(), 'Ota › Bola 2 › d');
    expect(CategoryRow.descendantIds('a', rows), {'c', 'd', 'b'});

    final active = CategoryRow.activeOnly(rows);
    expect(active.map((r) => r.node.id), ['a', 'b', 'e'], reason: 'inactive c and its child d dropped');
  });

  test('nested children and a parent cycle stay safe', () {
    final roots = CategoryNode.treeFromJson([
      {
        'id': 'x',
        'title': 'X',
        'children': [
          {'id': 'y', 'title': 'Y', 'subcategories': [{'id': 'z', 'title': 'Z'}]},
        ],
      },
      {'id': 'p', 'parent_id': 'q'},
      {'id': 'q', 'parent_id': 'p'},
    ]);
    expect(roots.first.children.single.children.single.id, 'z');
    final rows = CategoryRow.flatten(roots);
    expect(rows.map((r) => r.node.id), containsAll(['x', 'y', 'z', 'p', 'q']));
  });
}
