import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/meta_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/area_services.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/legal_areas.dart';

MarketSeller _seller(String id, List<Map<String, dynamic>> services) =>
    MarketSeller.fromJson({'user_id': id, 'lawyer_name': 'Seller $id', 'lexgo_verified': true, 'services': services});

void main() {
  final labor = LegalArea.byKey('labor')!;
  const options = [
    MetaService(id: 's-fire', title: "Ishdan bo'shatish bo'yicha maslahat", categoryId: 'c-work'),
    MetaService(id: 's-pay', title: 'Ish haqi undirish', categoryId: 'c-work'),
    MetaService(id: 's-divorce', title: 'Ajrashish', categoryId: 'c-family'),
    MetaService(id: 's-none', title: 'Mehnat shartnomasi tahlili', categoryId: 'c-work'),
  ];

  test('services of the area, offered by someone, most offered first', () {
    final sellers = [
      _seller('a', [
        {'id': 's-fire', 'title': "Ishdan bo'shatish", 'category_id': 'c-work', 'category_title': 'Mehnat'},
        {'id': 's-pay', 'title': 'Ish haqi undirish', 'category_id': 'c-work', 'category_title': 'Mehnat'},
        {'id': 's-divorce', 'title': 'Ajrashish', 'category_id': 'c-family', 'category_title': 'Oila'},
      ]),
      _seller('b', [
        {'id': 's-fire', 'title': "Ishdan bo'shatish", 'category_id': 'c-work', 'category_title': 'Mehnat'},
      ]),
    ];
    final out = areaServices(sellers: sellers, options: options, treeRows: const [], area: labor);
    // "Ish haqi undirish" — nomida yo'nalish so'zi yo'q, lekin kategoriyasi "Mehnat".
    expect([for (final x in out) x.service.id], ['s-fire', 's-pay']);
    expect(out.first.sellers, 2);
    // Hech kim taklif qilmagan xizmat ("s-none") va boshqa yo'nalish ("s-divorce") yo'q.
  });

  test('nothing offered → empty', () {
    expect(areaServices(sellers: const [], options: options, treeRows: const [], area: labor), isEmpty);
  });

  group('categoryServices (2026-11-18: exact category membership)', () {
    // Production slug'lari va kirill nomlari (`GET /service-categories`, `meta.services`).
    Map<String, dynamic> offer(String id, String title, String category) => {
      'id': id,
      'title': title,
      'category_id': category,
    };
    final bank = offer('s-loan', 'Кредит бўйича низо', 'c-bank');
    final insurance = offer('s-ins', "Sug'urta kompensatsiyasini undirish", 'c-bank');
    final crash = offer('s-crash', 'Авариядан кейин зарарни ундириш', 'c-auto');
    final fine = offer('s-fine', 'Йўл жаримасига эътироз', 'c-auto');
    final ip = offer('s-brand', 'Товар белгисини рўйхатдан ўтказиш', 'c-brand');
    final sellers = [
      _seller('a', [bank, insurance, crash, fine, ip]),
      _seller('b', [
        {...fine},
        crash,
      ]),
    ];
    const metaOptions = [
      MetaService(id: 's-crash', title: 'Авариядан кейин зарарни ундириш', categoryId: 'c-auto'),
      MetaService(id: 's-fine', title: 'Йўл жаримасига эътироз', categoryId: 'c-auto'),
    ];

    test('BUG: the "traffic" keywords put bank/insurance services into Avtoavariya — '
        'a category lists only services whose category_id is that category', () {
      // Avvalgi yo'l: "sug'urta" so'zi (bank kategoriyasi slug'ida) avtoavariyaga mos kelardi.
      final keyword = areaServices(
        sellers: sellers,
        options: [
          ...metaOptions,
          const MetaService(id: 's-ins', title: "Sug'urta kompensatsiyasini undirish", categoryId: 'c-bank'),
        ],
        treeRows: const [],
        area: LegalArea.byKey('traffic')!,
      );
      expect([for (final x in keyword) x.service.id], contains('s-ins'), reason: 'the old keyword false positive');

      final out = categoryServices(sellers: sellers, options: metaOptions, categoryIds: const {'c-auto'});
      expect([for (final x in out) x.service.id], ['s-crash', 's-fine']);
      expect(out.map((x) => x.sellers), [2, 2]);
    });

    test('an offer missing from meta.services is still listed (title from the offer), Latin alphabet order', () {
      final out = categoryServices(sellers: [sellers.first], options: const [], categoryIds: const {'c-bank'});
      // "Kredit…" (kirill К) va "Sug'urta…" (lotin S): lotin alifbosida K < S.
      expect([for (final x in out) x.service.title], ['Кредит бўйича низо', "Sug'urta kompensatsiyasini undirish"]);
      expect(categoryServices(sellers: sellers, options: metaOptions, categoryIds: const {'c-none'}), isEmpty);
    });
  });

  group('withCatalog (2026-11-21, MOBILE §10: the catalog is the base)', () {
    const catalog = [
      CatalogService(id: 's-fire', title: 'Ишдан бўшатиш', categoryId: 'c-work'),
      CatalogService(id: 's-new', title: 'Меҳнат низоси', categoryId: 'c-work', titleUzLatn: 'Mehnat nizosi'),
      CatalogService(id: 's-cheap', title: 'Маслаҳат', categoryId: 'c-work'),
      CatalogService(id: 's-free', title: 'Нарх келишилади', categoryId: 'c-work'),
    ];
    final offered = [
      const AreaService(
        service: MetaService(id: 's-fire', title: "Ishdan bo'shatish", categoryId: 'c-work'),
        sellers: 2,
      ),
      const AreaService(
        service: MetaService(id: 's-old', title: 'Eski xizmat', categoryId: 'c-sub'),
        sellers: 1,
      ),
    ];

    test('offered ones keep their count; the rest come from the catalog', () {
      final out = withCatalog(offered: offered, catalog: catalog);
      expect(out.map((x) => x.service.id), ['s-fire', 's-old', 's-cheap', 's-new', 's-free']);
      final fire = out.first;
      expect((fire.sellers, fire.autoPick), (2, false));
      expect(fire.catalog?.id, 's-fire', reason: 'the catalog row is attached');
      final fresh = out.firstWhere((x) => x.service.id == 's-new');
      expect((fresh.sellers, fresh.autoPick), (0, true));
      expect(fresh.catalog?.titleUzLatn, 'Mehnat nizosi');
      // Katalogda yo'q taklif ham qoladi.
      expect(out.any((x) => x.service.id == 's-old' && x.catalog == null), isTrue);
    });

    test('seller filters (region, type, language, rating, experience) keep only offered services', () {
      final out = withCatalog(offered: offered, catalog: catalog, offeredOnly: true);
      expect(out.map((x) => x.service.id), ['s-fire', 's-old']);
      expect(out.every((x) => !x.autoPick), isTrue);
    });

    test('a document template or inactive row is never listed; duplicates once', () {
      final out = withCatalog(
        offered: const [],
        catalog: const [
          CatalogService(id: 'tpl', title: 'Шаблон', categoryId: 'c', documentTemplateId: 't-1'),
          CatalogService(id: 'off', title: 'Ёпиқ', categoryId: 'c', isActive: false),
          CatalogService(id: 'x', title: 'X', categoryId: 'c'),
          CatalogService(id: 'x', title: 'X2', categoryId: 'c'),
        ],
      );
      expect(out.map((x) => x.service.title), ['X']);
    });
  });
}
