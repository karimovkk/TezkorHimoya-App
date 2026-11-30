import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_node.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_meta.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/legal_areas.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/regions.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/search_text.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/seller_filter.dart';

const _regionNames = {'tashkent': 'Toshkent shahri', 'samarkand': 'Samarqand', 'bukhara': 'Buxoro'};

final labels = SellerLabels(regionName: (k) => _regionNames[k] ?? k, specName: humanizeSlug);

MarketSeller s(String id, Map<String, dynamic> extra) =>
    MarketSeller.fromJson({'user_id': id, 'name': 'Sotuvchi $id', 'lexgo_verified': true, ...extra});

final items = [
  s('u1', {
    'seller_type': 'advokat',
    'region': 'Toshkent',
    'specializations': ['labor-disputes'],
    'rating': 4.8,
    'reviews_count': 9,
    'experience_years': 12,
    'languages': ['uz', 'ru'],
    'services': [
      {'id': 'svc-labor', 'title': 'Ishdan bo\'shatish bo\'yicha maslahat', 'category_id': 'c-labor'},
    ],
    'categories': [
      {'id': 'c-labor', 'title': 'Меҳнат ва иш ҳақи'},
    ],
  }),
  s('u2', {
    'seller_type': 'yurist',
    'region': 'samarkand',
    'specializations': ['family'],
    'rating': 4.2,
    'reviews_count': 2,
    'experience_years': 4,
    'languages': ['ru'],
    'services': [
      {'id': 'svc-aliment', 'title': 'Aliment undirish', 'category_id': 'c-family'},
    ],
  }),
  s('u3', {
    'seller_type': 'advokat',
    'region': 'Nukus',
    'bio': 'Jinoyat ishlari',
    'organization_name': 'Himoya MChJ',
    'rating': 5,
    'rating_status': 'rated',
    'experience_years': 6,
    'services': [
      {'id': 'svc-crim', 'title': 'Tergovda himoya', 'category_id': 'c-child'},
    ],
  }),
];

List<String> ids(List<MarketSeller> list) => list.map((x) => x.userId).toList();

List<MarketSeller> run(LawyersFilter f, {MarketAiResult? ai, List<CategoryRow> rows = const []}) =>
    filterSellers(items: items, filter: f, aiHit: aiHitFor(ai, f.query), labels: labels, treeRows: rows);

void main() {
  group('filterSellers', () {
    test('no filter keeps backend order', () {
      expect(ids(run(const LawyersFilter())), ['u1', 'u2', 'u3']);
    });

    test('region by key: free text resolved to one of the 14 regions (the Nukus city → Karakalpakstan)', () {
      expect(ids(run(const LawyersFilter(region: 'tashkent'))), ['u1']);
      expect(ids(run(const LawyersFilter(region: 'samarkand'))), ['u2']);
      expect(ids(run(const LawyersFilter(region: 'karakalpakstan'))), ['u3']);
      expect(ids(run(const LawyersFilter(region: 'tashkent_region'))), isEmpty);
    });

    test('BUG (2026-11-18): the region did not depend on the UI language — "Toshkent shahri", "tashkent" and '
        '"г. Ташкент" were different regions in ru/en and the filter dropped some of them', () {
      final mixed = [
        s('a', {'region': 'Toshkent shahri'}),
        s('b', {'region': 'tashkent'}),
        s('c', {'region': 'г. Ташкент'}),
        s('d', {'region': 'Toshkent viloyati'}),
        s('e', {'region': 'Ташкентская область'}),
      ];
      // Rus tilidagi yorliqlar bilan ham (avval moslik joriy til yorlig'i bilan edi).
      final ru = SellerLabels(regionName: (k) => k == 'tashkent' ? 'город Ташкент' : k, specName: humanizeSlug);
      for (final l in [labels, ru]) {
        expect(
          ids(
            filterSellers(
              items: mixed,
              filter: const LawyersFilter(region: 'tashkent'),
              aiHit: null,
              labels: l,
            ),
          ),
          ['a', 'b', 'c'],
        );
        expect(
          ids(
            filterSellers(
              items: mixed,
              filter: const LawyersFilter(region: 'tashkent_region'),
              aiHit: null,
              labels: l,
            ),
          ),
          ['d', 'e'],
          reason: 'Toshkent viloyati is not the city',
        );
      }
    });

    test('BUG (2026-11-18): "O‘zbekcha"/"uz" and "Ruscha"/"ru" were separate languages — each found a part', () {
      final mixed = [
        s('a', {
          'languages': ['O‘zbekcha', 'Ruscha'],
        }),
        s('b', {
          'languages': ['uz', 'ru'],
        }),
        s('c', {
          'languages': ['Ўзбекча'],
        }),
        s('d', {
          'languages': ['English'],
        }),
      ];
      List<String> lang(String v) => ids(
        filterSellers(
          items: mixed,
          filter: LawyersFilter(language: v),
          aiHit: null,
          labels: labels,
        ),
      );
      expect(lang('ru'), ['a', 'b']);
      expect(lang('uz'), ['a', 'b', 'c']);
      expect(lang('en'), ['d']);
      expect(
        languageOptions(
          mixed,
          MarketMeta.fromJsonOrNull({
            'languages': ['O‘zbekcha', 'Ruscha', 'ru', 'uz'],
          }),
        ),
        ['uz', 'ru', 'en'],
        reason: 'one option per language',
      );
    });

    test('type, area, language, service, rating, experience', () {
      expect(ids(run(const LawyersFilter(sellerType: 'advokat'))), ['u1', 'u3']);
      expect(ids(run(const LawyersFilter(area: 'labor'))), ['u1']);
      expect(ids(run(const LawyersFilter(area: 'family'))), ['u2']);
      expect(ids(run(const LawyersFilter(language: 'ru'))), ['u1', 'u2']);
      expect(ids(run(const LawyersFilter(service: 'svc-aliment'))), ['u2']);
      expect(ids(run(const LawyersFilter(minRating: '4.5'))), ['u1', 'u3'], reason: 'u2 is not rated (2 reviews)');
      expect(ids(run(const LawyersFilter(minExp: '5'))), ['u1', 'u3']);
    });

    test('category includes descendants of the tree', () {
      final rows = CategoryRow.flatten(
        CategoryNode.treeFromJson([
          {
            'id': 'c-root',
            'title': 'Jinoyat',
            'discovery_terms': ['tergov'],
          },
          {'id': 'c-child', 'title': 'Tergov', 'parent_id': 'c-root', 'discovery_terms': 'qamoq, hibsga olish'},
        ]),
      );
      expect(ids(run(const LawyersFilter(category: 'c-root'), rows: rows)), ['u3']);
      expect(ids(run(const LawyersFilter(query: 'qamoq'), rows: rows)), [
        'u3',
      ], reason: 'discovery terms are searchable');
    });

    test('text search: every word must match (Latin/Cyrillic), else 4+ letter hits', () {
      expect(ids(run(const LawyersFilter(query: 'aliment'))), ['u2']);
      expect(ids(run(const LawyersFilter(query: 'Himoya MChJ'))), ['u3']);
      expect(ids(run(const LawyersFilter(query: 'меҳнат'))), ['u1'], reason: 'Cyrillic category title transliterated');
      expect(ids(run(const LawyersFilter(query: 'aliment tergovda himoya'))), [
        'u3',
        'u2',
      ], reason: 'fallback ranks by the number of 4+ letter words found');
      expect(run(const LawyersFilter(query: 'xyz')), isEmpty);
    });

    test('AI result narrows and re-ranks; unknown verified sellers are added', () {
      final ai = MarketAiResult.fromJson({
        'items': [
          {'user_id': 'u3', 'score': 0.9},
          {'user_id': 'u9', 'score': 0.8, 'name': 'Yangi', 'lexgo_verified': true},
          {'user_id': 'u1', 'score': 0.5},
        ],
      }, query: 'jinoyat');
      expect(ids(run(const LawyersFilter(query: 'jinoyat'), ai: ai)), ['u3', 'u9', 'u1']);
      expect(
        ids(
          run(
            const LawyersFilter(query: 'jinoyat', sellerType: 'advokat'),
            ai: ai,
          ),
        ),
        ['u3', 'u1'],
      );
      expect(
        ids(run(const LawyersFilter(query: 'boshqa'), ai: ai)),
        isEmpty,
        reason: 'AI result of another query is ignored',
      );
    });
  });

  test('option builders', () {
    final meta = MarketMeta.fromJsonOrNull({
      'seller_types': ['yurist', 'advokat_tashkiloti'],
      'regions': ['Buxoro'],
      'languages': ['UZ'],
      'services': [
        {'id': 'm1', 'title': 'Meta xizmat', 'category_id': 'c-x'},
      ],
    });
    // Hudud — doim 14 ta, belgilangan tartibda (sotuvchilarga bog'liq emas).
    expect(regionOptions(labels).map((r) => r.value), regionKeys);
    expect(regionKeys, hasLength(14));
    expect(sellerTypeOptions(items, meta), ['yurist']);
    expect(sellerTypeOptions(items, null), ['advokat', 'yurist']);
    expect(languageOptions(items, meta), ['uz', 'ru'], reason: '"UZ" and "uz" are one language');
    expect(serviceOptions(items, meta, const []).map((x) => x.id), ['m1']);
    expect(serviceOptions(items, null, const []).map((x) => x.id), ['svc-labor', 'svc-aliment', 'svc-crim']);
    expect(categoryOptions(items, null, const []).map((c) => c.id), ['c-labor']);
    expect(regionRawFor(items, 'tashkent', labels), 'Toshkent');
  });

  test('LawyersFilter counts and clears', () {
    const f = LawyersFilter(query: 'q', region: 'tashkent', area: 'labor');
    expect(f.activeCount, 2);
    expect(f.isFiltering, isTrue);
    expect(f.clearedFilters(), const LawyersFilter(query: 'q'));
    expect(f.copyWith(region: ''), const LawyersFilter(query: 'q', area: 'labor'));

    // Filtrlar oynasi: kategoriya sahifasida yo'nalish oynada yo'q — sanalmaydi va tozalanmaydi.
    const g = LawyersFilter(query: 'q', category: 'c1', service: 's1', region: 'tashkent', minRating: '4');
    expect(g.sheetCount(), 3);
    expect(g.sheetCount(withCategory: false), 2);
    expect(g.clearedSheet(), const LawyersFilter(query: 'q', service: 's1'));
    expect(g.clearedSheet(keepCategory: true), const LawyersFilter(query: 'q', category: 'c1', service: 's1'));
  });

  group('helpers', () {
    test('normalizeSearchText / matchesSearch', () {
      expect(normalizeSearchText("O'zbekiston — Ҳуқуқ!"), 'ozbekiston huquq');
      expect(searchTerms('  Mehnat  nizosi '), ['mehnat', 'nizosi']);
      expect(matchesSearch('Меҳнат низолари', 'mehnat'), isTrue);
      expect(matchesSearch('anything', ''), isTrue);
    });

    test('regionKeyOf: keys, free text in uz (Latin/Cyrillic), ru, en, centre cities; unknown → ""', () {
      const cases = {
        'tashkent': 'tashkent',
        'Toshkent': 'tashkent',
        'Toshkent shahri': 'tashkent',
        'tashkent_city': 'tashkent',
        'Тошкент шаҳри': 'tashkent',
        'Tashkent city': 'tashkent',
        'Toshkent viloyati': 'tashkent_region',
        'Тошкент вилояти': 'tashkent_region',
        'Ташкентская обл.': 'tashkent_region',
        'Chirchiq': 'tashkent_region',
        'Samarqand viloyati': 'samarkand',
        'Самарканд': 'samarkand',
        "Farg'ona": 'fergana',
        'Фарғона': 'fergana',
        "Qo'qon": 'fergana',
        'Andijon': 'andijan',
        'Buxoro': 'bukhara',
        'Бухарская область': 'bukhara',
        'Jizzax': 'jizzakh',
        'Джизак': 'jizzakh',
        'Namangan': 'namangan',
        'Navoiy': 'navoi',
        'Qashqadaryo': 'kashkadarya',
        'Qarshi': 'kashkadarya',
        "Qoraqalpog'iston Respublikasi": 'karakalpakstan',
        'Республика Каракалпакстан': 'karakalpakstan',
        'Nukus': 'karakalpakstan',
        'Sirdaryo': 'syrdarya',
        'Сырдарья': 'syrdarya',
        'Surxondaryo': 'surkhandarya',
        'Termiz': 'surkhandarya',
        'Xorazm': 'khorezm',
        'Хорезм': 'khorezm',
        'Urganch': 'khorezm',
      };
      for (final MapEntry(key: raw, value: key) in cases.entries) {
        expect(regionKeyOf(raw), key, reason: raw);
      }
      expect(regionKeyOf('Moskva'), '');
      expect(regionKeyOf(''), '');
      expect(regionKeyOf(null), '');
    });

    test('LegalArea.matches across scripts', () {
      expect(LegalArea.byKey('family')!.matches(['Алимент ундириш']), isTrue);
      expect(LegalArea.byKey('property')!.matches(['Ko‘chmas mulk']), isTrue);
      expect(LegalArea.byKey('labor')!.matches(['Soliq']), isFalse);
      expect(LegalArea.byKey('nope'), isNull);
    });

    test('personName, initials, humanizeSlug, uzLatin', () {
      expect(personName('Iqtisodiy Advokat 81ebba64'), 'Iqtisodiy Advokat');
      expect(personName('Decade'), 'Decade');
      expect(personName(' b03c26ef '), 'b03c26ef');
      expect(initials('ali  valiyev karimov'), 'AV');
      expect(humanizeSlug('fixture-nikoh-shartnomasi'), 'Nikoh shartnomasi');
      expect(uzLatin('Жиноят ишлари'), 'Jinoyat ishlari');
      expect(uzLatin('Ер участкалари'), 'Yer uchastkalari');
      expect(uzLatin('Latin'), 'Latin');
    });
  });
}
