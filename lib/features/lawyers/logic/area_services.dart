import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/meta_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/legal_areas.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/search_text.dart';

/// Yo'nalish (kategoriya) bo'yicha xizmat: kimdir taklif qilayotgan yoki
/// katalogdagi xizmat va uni taklif qilayotgan mutaxassislar soni.
class AreaService {
  const AreaService({required this.service, required this.sellers, this.catalog});

  final MetaService service;

  /// Ko'rsatilayotgan (filtrdan o'tgan) mutaxassislardan nechtasi taklif qiladi.
  /// 0 — faqat katalogda: mutaxassisni Tezkor Himoya tanlaydi.
  final int sellers;

  /// Katalogdagi yozuvi (nomi tarjimalari bilan); null — katalog o'qilmagan.
  final CatalogService? catalog;

  /// Hech kim taklif qilmagan katalog xizmati.
  bool get autoPick => sellers == 0;
}

/// Tanlangan kategoriyadagi xizmatlar (2026-11-18): faqat ANIQ a'zolik —
/// xizmatning `category_id` si kategoriya yoki uning avlodi ([categoryIds]).
/// Kalit so'zlar bilan taxmin qilinmaydi: avvalgi yo'nalish mosligi
/// "Avtoavariya"ga bank va sug'urta, "Ko'chmas mulk"ka intellektual mulk
/// xizmatlarini ham qo'shib yuborardi.
///
/// - Xizmatlar `meta.services` dan ([options]), bo'lmasa sotuvchilarnikidan —
///   bir martadan; faqat kimdir taklif qilayotganlari.
/// - [sellers] — ko'rsatilayotgan (boshqa filtrlardan o'tgan) mutaxassislar.
/// - Ko'p taklif qilinganlari oldin, keyin nomi bo'yicha.
List<AreaService> categoryServices({
  required List<MarketSeller> sellers,
  required List<MetaService> options,
  required Set<String> categoryIds,
}) {
  final count = <String, int>{};
  final offered = <String, MarketService>{};
  for (final s in sellers) {
    final seen = <String>{};
    for (final x in s.services) {
      if (x.id.isEmpty || !categoryIds.contains(x.categoryId) || !seen.add(x.id)) continue;
      count[x.id] = (count[x.id] ?? 0) + 1;
      offered.putIfAbsent(x.id, () => x);
    }
  }
  final byId = {for (final x in options) x.id: x};
  final out = [
    for (final e in offered.entries)
      AreaService(
        service: byId[e.key] ?? MetaService(id: e.key, title: e.value.title, categoryId: e.value.categoryId),
        sellers: count[e.key]!,
      ),
  ];
  _sort(out);
  return out;
}

/// Kategoriya xizmatlari — katalog asosida (2026-11-21, MOBILE §10: ro'yxat
/// birinchi 100 mutaxassisga bog'liq emas). [offered] ([categoryServices]
/// natijasi) bilan boyitiladi: taklif qilinganida — mutaxassislar soni;
/// taklif yo'q — "Mutaxassisni Tezkor Himoya tanlaydi" ([AreaService.autoPick]).
///
/// [offeredOnly] — mutaxassisga tegishli filtr (hudud, tur, til, baho,
/// tajriba) tanlangan: faqat shu filtrlarga mos mutaxassislar taklif
/// qilayotgan xizmatlar qoladi (katalogdagi taklifsiz xizmatda mutaxassis yo'q).
///
/// Takliflar ichida katalogda yo'qlari (eski xizmat, kategoriya avlodi) ham
/// qoladi. Tartib — [categoryServices] dagidek (taklif qilinganlari oldin).
List<AreaService> withCatalog({
  required List<AreaService> offered,
  required List<CatalogService> catalog,
  bool offeredOnly = false,
}) {
  final byId = {for (final x in offered) x.service.id: x};
  final seen = <String>{};
  final out = <AreaService>[];
  for (final c in catalog) {
    if (!c.offerable || !seen.add(c.id)) continue;
    final o = byId[c.id];
    if (o != null) {
      out.add(AreaService(service: o.service, sellers: o.sellers, catalog: c));
      continue;
    }
    if (offeredOnly) continue;
    out.add(
      AreaService(
        service: MetaService(id: c.id, title: c.title, categoryId: c.categoryId),
        sellers: 0,
        catalog: c,
      ),
    );
  }
  for (final o in offered) {
    if (!seen.contains(o.service.id)) out.add(o);
  }
  _sort(out);
  return out;
}

/// Ko'p taklif qilinganlari oldin, keyin nomi bo'yicha — lotin alifbosida
/// (backend nomlari kirillda keladi, ilovada lotinda ko'rinadi).
void _sort(List<AreaService> list) => list.sort((a, b) {
  final c = b.sellers.compareTo(a.sellers);
  return c != 0 ? c : normalizeSearchText(a.service.title).compareTo(normalizeSearchText(b.service.title));
});

/// Tanlangan huquqiy yo'nalishdagi xizmatlar — kategoriyalar yuklanmasa
/// yoki bosh sahifa havolasidagi kategoriya topilmasa (zaxira yo'l).
///
/// Web qoidasi (`MarketDirectory.tsx`: `allServices`, `svcStats`): xizmatlar
/// `meta.services` dan (bo'lmasa sotuvchilarnikidan) bir martadan olinadi;
/// faqat kimdir taklif qilayotganlari. Yo'nalishga moslik — xizmat nomi, kategoriyasining nomi,
/// yo'li va slug'i bo'yicha ([LegalArea.matches]).
///
/// [sellers] — ko'rsatilayotgan mutaxassislar (boshqa filtrlar bilan);
/// [options] — `serviceOptions` natijasi. Ko'p taklif qilinganlari oldin.
List<AreaService> areaServices({
  required List<MarketSeller> sellers,
  required List<MetaService> options,
  required List<CategoryRow> treeRows,
  required LegalArea area,
}) {
  // Kategoriya → uning nomi, yo'li va slug'i.
  final categoryTexts = <String, List<String>>{};
  for (final r in treeRows) {
    categoryTexts[r.node.id] = [...r.path, r.node.title, r.node.slug];
  }
  for (final s in sellers) {
    for (final x in s.services) {
      if (x.categoryId.isNotEmpty && x.categoryTitle.isNotEmpty) {
        (categoryTexts[x.categoryId] ??= []).add(x.categoryTitle);
      }
    }
  }

  // Xizmat → taklif qilayotganlar soni.
  final count = <String, int>{};
  for (final s in sellers) {
    final seen = <String>{};
    for (final x in s.services) {
      if (x.id.isEmpty || !seen.add(x.id)) continue;
      count[x.id] = (count[x.id] ?? 0) + 1;
    }
  }

  final out = [
    for (final x in options)
      if ((count[x.id] ?? 0) > 0 && area.matches([x.title, ...?categoryTexts[x.categoryId]]))
        AreaService(service: x, sellers: count[x.id]!),
  ];
  _sort(out);
  return out;
}
