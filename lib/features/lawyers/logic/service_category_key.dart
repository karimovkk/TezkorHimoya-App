import 'package:tezkor_himoya_app/features/lawyers/data/models/category_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';

/// Xizmat kategoriyasining kaliti (sahifa boshidagi belgi uchun —
/// `categoryImage`/`categoryIcon`):
///
/// 1. [cats] (Xizmatlar tabidagi kategoriyalar) orasida shu ID — uning kaliti;
/// 2. bo'lmasa daraxtdagi ([rows]) ota-bobolari (ildizdan boshlab) — birinchi
///    ko'rinadigan kategoriyaning kaliti, u ham bo'lmasa ildizning slug'i;
/// 3. topilmasa — '' (umumiy belgi).
String serviceCategoryKey(String categoryId, {required List<ServiceCategory> cats, required List<CategoryRow> rows}) {
  if (categoryId.isEmpty) return '';
  final byId = {for (final c in cats) c.id: c};
  final direct = byId[categoryId];
  if (direct != null) return direct.key;
  for (final r in rows) {
    if (r.node.id != categoryId) continue;
    final chain = [...r.ancestors, r.node.id];
    for (final id in chain) {
      final c = byId[id];
      if (c != null) return c.key;
    }
    for (final x in rows) {
      if (x.node.id == chain.first) return ServiceCategory.keyOf(x.node.slug);
    }
    return ServiceCategory.keyOf(r.node.slug);
  }
  return '';
}
