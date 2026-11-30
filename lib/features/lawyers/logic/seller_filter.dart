import 'package:tezkor_himoya_app/features/lawyers/data/models/category_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_match.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_meta.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/meta_service.dart';

import 'package:tezkor_himoya_app/features/lawyers/logic/languages.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/legal_areas.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/regions.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/search_text.dart';

/// Joriy tildagi nomlar (mantiq BuildContext'siz ishlashi uchun).
class SellerLabels {
  const SellerLabels({required this.regionName, required this.specName});

  /// Hudud kaliti → nomi.
  final String Function(String key) regionName;

  /// Mutaxassislik slug'i → nomi.
  final String Function(String raw) specName;

  /// Hudud kaliti (interfeys tiliga bog'liq emas). Topilmasa ''.
  String regionKey(String raw) => regionKeyOf(raw);

  String regionLabel(String raw) {
    final k = regionKey(raw);
    return k.isNotEmpty ? regionName(k) : raw;
  }

  /// Hudud filtri qiymati — [regionKeys] dan biri ('' — noma'lum hudud).
  String regionValue(String raw) => regionKey(raw);
}

/// Filtr varianti: qiymat va ko'rsatiladigan nom.
typedef FilterOption = ({String value, String label});

/// Kategoriya varianti: daraxtdan (yo'li bilan) yoki meta/sotuvchilardan.
typedef CategoryOption = ({String id, String title, String slug, List<String> path});

/// AI natijasi joriy so'rovga tegishli va bo'sh emasmi.
MarketAiResult? aiHitFor(MarketAiResult? ai, String query) =>
    ai != null && ai.query == query.trim() && ai.matches.isNotEmpty ? ai : null;

/// Kategoriya filtri to'plami: kategoriya va uning avlodlari (daraxtdan).
Set<String>? categorySetOf(String category, List<CategoryRow> treeRows) =>
    category.isEmpty ? null : {category, ...CategoryRow.descendantIds(category, treeRows)};

/// Ro'yxatni filtrlaydi va (kerak bo'lsa) AI yoki matn bo'yicha tartiblaydi.
///
/// Web (`MarketDirectory.tsx` → `list`, `ClientSpecialists.tsx` → yo'nalish filtri):
/// 1. Filtrlar: hudud, tur, yo'nalish, kategoriya (avlodlari bilan), xizmat,
///    reyting (faqat baholanganlar), tajriba, til.
/// 2. AI natijasi bo'lsa — faqat AI topganlar, AI tartibida (AI topgan, lekin
///    yuklanmagan tasdiqlangan sotuvchilar ham qo'shiladi).
/// 3. Aks holda matn: har bir so'z mos kelganlar; hech kim bo'lmasa — 4+
///    harfli so'zlar soni bo'yicha.
/// Boshqa hollarda backend tartibi (`recommended`) saqlanadi.
List<MarketSeller> filterSellers({
  required List<MarketSeller> items,
  required LawyersFilter filter,
  required MarketAiResult? aiHit,
  required SellerLabels labels,
  List<CategoryRow> treeRows = const [],
}) {
  final minR = num.tryParse(filter.minRating) ?? 0;
  final minExp = num.tryParse(filter.minExp) ?? 0;
  final area = LegalArea.byKey(filter.area);
  final language = languageKeyOf(filter.language);
  final treeById = {for (final r in treeRows) r.node.id: r};
  final categorySet = categorySetOf(filter.category, treeRows);

  final rank = <String, int>{};
  if (aiHit != null) {
    for (var i = 0; i < aiHit.matches.length; i++) {
      rank.putIfAbsent(aiHit.matches[i].userId, () => i);
    }
  }
  final known = {for (final s in items) s.userId};
  final extra = [
    for (final m in aiHit?.matches ?? const <MarketAiMatch>[])
      if (m.seller != null && m.seller!.verified && !known.contains(m.userId)) m.seller!,
  ];

  List<String> termsOf(String id) {
    final row = treeById[id];
    return row == null ? const [] : [row.node.title, ...row.node.discoveryTerms];
  }

  String hayOf(MarketSeller s) => [
    s.name,
    s.organizationName,
    labels.regionLabel(s.region),
    s.district,
    ...s.specializations.map(labels.specName),
    ...s.serviceTitles,
    ...s.services.map((x) => x.title),
    ...s.categories.map((c) => c.title),
    ...{...s.categories.map((c) => c.id), ...s.services.map((x) => x.categoryId)}.expand(termsOf),
  ].join(' ');

  bool keep(MarketSeller s) {
    if (filter.region.isNotEmpty && labels.regionValue(s.region) != filter.region) return false;
    if (filter.sellerType.isNotEmpty && s.sellerType != filter.sellerType) return false;
    if (area != null) {
      final texts = [
        ...s.specializations,
        ...s.serviceTitles,
        ...s.services.map((x) => '${x.title} ${x.categoryTitle}'),
        ...s.categories.map((c) => '${c.title} ${c.slug}'),
      ];
      if (!area.matches(texts)) return false;
    }
    if (language.isNotEmpty && !s.languages.any((l) => languageKeyOf(l) == language)) return false;
    if (categorySet != null &&
        !s.categories.any((c) => categorySet.contains(c.id)) &&
        !s.services.any((x) => categorySet.contains(x.categoryId))) {
      return false;
    }
    if (filter.service.isNotEmpty && !s.services.any((x) => x.id == filter.service)) return false;
    if (minR > 0 && !(s.rated && s.rating >= minR)) return false;
    if (minExp > 0 && s.experienceYears < minExp) return false;
    return true;
  }

  final pool = [...items, ...extra].where(keep).toList();
  if (aiHit != null) {
    return stableSorted(
      pool.where((s) => rank.containsKey(s.userId)),
      (a, b) => rank[a.userId]!.compareTo(rank[b.userId]!),
    );
  }
  final q = filter.query.trim();
  if (q.isEmpty) return pool;
  final strict = pool.where((s) => matchesSearch(hayOf(s), q)).toList();
  if (strict.isNotEmpty) return strict;
  final words = searchTerms(q).where((w) => w.length >= 4).toList();
  if (words.isEmpty) return const [];
  final scored = [for (final s in pool) (s: s, hits: words.where(normalizeSearchText(hayOf(s)).contains).length)]
      .where((x) => x.hits > 0);
  return stableSorted(scored, (a, b) => b.hits.compareTo(a.hits)).map((x) => x.s).toList();
}

/// AI so'roviga yuboriladigan hudud: tanlangan hududdagi yuklangan
/// sotuvchining XOM hudud matni.
String regionRawFor(List<MarketSeller> items, String region, SellerLabels labels) {
  if (region.isEmpty) return '';
  for (final s in items) {
    if (labels.regionValue(s.region) == region) return s.region;
  }
  return '';
}

/// Hudud variantlari: doim 14 ta hudud, belgilangan tartibda (2026-11-18,
/// foydalanuvchi qarori). Qaysi hududda mutaxassis borligidan qat'i nazar —
/// natija soni filtr tugmasida ko'rinadi.
List<FilterOption> regionOptions(SellerLabels labels) => [
  for (final k in regionKeys) (value: k, label: labels.regionName(k)),
];

/// Tur variantlari: faqat `advokat` va `yurist` (tashkilot faqat "Hammasi" da).
List<String> sellerTypeOptions(List<MarketSeller> items, MarketMeta? meta) {
  final src = (meta?.sellerTypes.isNotEmpty ?? false) ? meta!.sellerTypes : items.map((s) => s.sellerType);
  final seen = src.where((v) => v == 'advokat' || v == 'yurist').toSet();
  return [
    for (final v in const ['advokat', 'yurist'])
      if (seen.contains(v)) v,
  ];
}

/// Kategoriya variantlari: daraxt (faol qatorlar), bo'lmasa meta, bo'lmasa sotuvchilar.
List<CategoryOption> categoryOptions(List<MarketSeller> items, MarketMeta? meta, List<CategoryRow> treeRows) {
  if (treeRows.isNotEmpty) {
    return [for (final r in treeRows) (id: r.node.id, title: r.node.title, slug: r.node.slug, path: r.path)];
  }
  final List<MarketCategory> src = (meta?.categories.isNotEmpty ?? false)
      ? meta!.categories
      : [for (final s in items) ...s.categories];
  final seen = <String>{};
  return [
    for (final c in src)
      if (c.id.isNotEmpty && seen.add(c.id)) (id: c.id, title: c.title, slug: c.slug, path: const <String>[]),
  ];
}

/// Xizmat variantlari (daraxt bo'lsa — faqat daraxtdagi kategoriyalar xizmatlari),
/// tanlangan kategoriya bo'yicha toraytiriladi.
List<MetaService> serviceOptions(
  List<MarketSeller> items,
  MarketMeta? meta,
  List<CategoryRow> treeRows, {
  String category = '',
}) {
  final src = (meta?.services.isNotEmpty ?? false)
      ? meta!.services
      : [
          for (final s in items)
            for (final x in s.services) MetaService(id: x.id, title: x.title, categoryId: x.categoryId),
        ];
  final treeIds = {for (final r in treeRows) r.node.id};
  final seen = <String>{};
  final all = [
    for (final x in src)
      if (x.id.isNotEmpty && (treeIds.isEmpty || treeIds.contains(x.categoryId)) && seen.add(x.id)) x,
  ];
  if (category.isEmpty) return all;
  final set = {category, ...CategoryRow.descendantIds(category, treeRows)};
  return all.where((x) => set.contains(x.categoryId)).toList();
}

/// Til variantlari — kodlar ([languageKeyOf]): meta va sotuvchilardan,
/// takrorlarsiz; ma'lum tillar oldin ([languageKeys] tartibida).
List<String> languageOptions(List<MarketSeller> items, MarketMeta? meta) {
  final seen = <String>{
    for (final l in [...?meta?.languages, for (final s in items) ...s.languages])
      if (languageKeyOf(l).isNotEmpty) languageKeyOf(l),
  };
  return [
    for (final k in languageKeys)
      if (seen.contains(k)) k,
    ...(seen.where((k) => !languageKeys.contains(k)).toList()..sort()),
  ];
}
