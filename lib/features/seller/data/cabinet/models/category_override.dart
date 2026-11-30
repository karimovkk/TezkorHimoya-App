import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';

/// Admin tahrirlagan xizmat kategoriyasi (web `law/lib/catalogOverlay.ts`):
/// yashirilgan yoki boshqa nom berilgan. Manba — `GET /platform/policies`
/// javobidagi `order.catalog.categories` (`{<id>: {hidden?, title?}}`).
class CategoryOverride {
  const CategoryOverride({required this.hidden, required this.title});

  /// Yashirilgan kategoriya formalarda tanlanmaydi.
  final bool hidden;

  /// Admin bergan nom ('' — o'zgarmagan).
  final String title;

  factory CategoryOverride.fromJson(Map<String, dynamic> j) =>
      CategoryOverride(hidden: j['hidden'] == true, title: j['title'] is String ? j['title'] as String : '');

  /// Siyosat javobi (`items` yoki `sections` ichida, yoki tekis) → kategoriya id → sozlama.
  static Map<String, CategoryOverride> mapOf(Object? body) {
    final d = dict(body);
    final items = dict(pickDefined(d, const ['items', 'sections']) ?? d);
    final cats = dict(dict(dict(items['order'])['catalog'])['categories']);
    return {for (final e in cats.entries) e.key: CategoryOverride.fromJson(dict(e.value))};
  }

  /// Yashirilganlar olib tashlanadi, admin nomi bo'lsa — o'sha nom.
  static List<ServiceCategory> apply(List<ServiceCategory> categories, Map<String, CategoryOverride> overrides) => [
    for (final c in categories)
      if (overrides[c.id]?.hidden != true)
        switch (overrides[c.id]?.title ?? '') {
          '' => c,
          final title => ServiceCategory(id: c.id, title: title, slug: c.slug),
        },
  ];
}
