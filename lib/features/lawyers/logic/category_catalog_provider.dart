import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_categories_provider.dart';

/// Kategoriya xizmatlari katalogdan (`services_url`, 2026-11-21, MOBILE §10) —
/// kategoriya ID si bo'yicha. "Xizmatlar" sahifasidagi kategoriya ro'yxatining
/// asosi: birinchi 100 mutaxassisning takliflariga bog'liq emas.
///
/// Ommaviy katalog kamdan-kam o'zgaradi: ilova ishlab turguncha keshda.
/// Tortib yangilash — `ref.invalidate(categoryCatalogProvider(id))`. Xato
/// bo'lsa sahifa takliflardan yig'ilgan ro'yxatni ko'rsatadi (avvalgidek).
final categoryCatalogProvider = FutureProvider.family<List<CatalogService>, String>((ref, categoryId) async {
  // Kategoriyalar o'qilgan bo'lsa — backend bergan `services_url` (faqat
  // qaraladi: o'qilmagan bo'lsa bu yerda so'ralmaydi, zaxira manzil ishlaydi).
  ServiceCategory? category;
  final cats = ref.read(serviceCategoriesProvider.exists) ? ref.read(serviceCategoriesProvider).value : null;
  for (final c in cats ?? const <ServiceCategory>[]) {
    if (c.id == categoryId) category = c;
  }
  final list = await ref
      .read(lawyersRepositoryProvider)
      .categoryServices(category ?? ServiceCategory.fromJson({'id': categoryId}));
  ref.read(catalogServicesIndexProvider.notifier).add(list);
  return list;
});

/// O'qilgan katalog xizmatlari (ID → xizmat) — xizmat sahifasi uchun:
/// mutaxassislar taklif qilmagan xizmat ham ochiladi (`serviceInfoProvider`).
/// Ilova ishlab turguncha.
final catalogServicesIndexProvider = NotifierProvider<CatalogServicesIndex, Map<String, CatalogService>>(
  CatalogServicesIndex.new,
);

class CatalogServicesIndex extends Notifier<Map<String, CatalogService>> {
  @override
  Map<String, CatalogService> build() => const {};

  /// Yangi o'qilganlar qo'shiladi (bir xil ID — yangisi).
  void add(List<CatalogService> list) {
    if (list.isEmpty) return;
    state = Map.unmodifiable({...state, for (final s in list) s.id: s});
  }
}
