import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';

/// `GET /service-categories` javobidan (production, 2026-11-18) qisqartirilgan namuna.
const _sample = [
  {
    'slug': 'uy-joy-va-kochmas-mulk',
    'title': 'Уй-жой ва кўчмас мулк',
    'description': 'Уй ва квартира олди-сотдиси, ҳужжатларни текшириш.',
    'parent_id': null,
    'discovery_terms': ['уй', 'kvartira', 'недвижимость'],
    'sort_order': 2,
    'id': 'b2e71809-8fec-45ff-8276-a091679fcac6',
    'is_active': true,
    'subcategories': [],
    'subcategories_count': 0,
    'services_count': 12,
  },
  {
    'slug': "cat-bank-kredit-va-sug'urta-fd4e0e04dd",
    'title': 'Банк, кредит ва суғурта',
    'sort_order': 25,
    'id': '74d98a1b-0000-0000-0000-000000000000',
    'is_active': true,
    'services_count': 7,
  },
  {
    'slug': 'cat-shoshilinch-yordam-sos-0a47680773',
    'title': 'Шошилинч ёрдам (SOS)',
    'sort_order': 19,
    'id': 'a46a2ba5-0000-0000-0000-000000000000',
    'is_active': true,
    'services_count': 5,
  },
];

void main() {
  test('fromJson: fields, Cyrillic title kept as is, services_count', () {
    final c = ServiceCategory.fromJson(_sample.first);
    expect(c.id, 'b2e71809-8fec-45ff-8276-a091679fcac6');
    expect(c.slug, 'uy-joy-va-kochmas-mulk');
    expect(c.title, 'Уй-жой ва кўчмас мулк');
    expect(c.description, startsWith('Уй ва квартира'));
    expect(c.parentId, '');
    expect(c.sortOrder, 2);
    expect(c.isActive, isTrue);
    expect(c.servicesCount, 12);
    expect(c.discoveryTerms, ['уй', 'kvartira', 'недвижимость']);
    expect(c.isSos, isFalse);

    // Zaxira kalitlari va yo'q maydonlar.
    final old = ServiceCategory.fromJson({'category_id': 'x', 'name': 'Nomi', 'active': 0, 'sortOrder': '4'});
    expect((old.id, old.title, old.isActive, old.sortOrder, old.servicesCount), ('x', 'Nomi', false, 4, null));
  });

  test('key: "cat-" prefix and the 10-hex hash dropped, "-" and apostrophes → "_"', () {
    expect(ServiceCategory.keyOf("cat-bank-kredit-va-sug'urta-fd4e0e04dd"), 'bank_kredit_va_sug_urta');
    expect(ServiceCategory.keyOf('uy-joy-va-kochmas-mulk'), 'uy_joy_va_kochmas_mulk');
    expect(ServiceCategory.keyOf('jinoyat-ishlari'), 'jinoyat_ishlari');
    expect(
      ServiceCategory.keyOf('cat-xodimlar-va-kadrlar-ish-beruvchi-uchun-ac3d0332f5'),
      'xodimlar_va_kadrlar_ish_beruvchi_uchun',
    );
    // Xesh almashsa ham kalit o'sha.
    expect(
      ServiceCategory.keyOf('cat-mehnat-va-ish-haqi-3131530f61'),
      ServiceCategory.keyOf('cat-mehnat-va-ish-haqi-0000000000'),
    );
    expect(ServiceCategory.fromJson(_sample[2]).isSos, isTrue);
    expect(ServiceCategory.sosKey, 'shoshilinch_yordam_sos');
  });

  test('listFromJson: a list or {categories|items|data}; rows without id and duplicates dropped', () {
    expect(ServiceCategory.listFromJson(_sample).map((c) => c.sortOrder), [2, 25, 19]);
    expect(ServiceCategory.listFromJson({'categories': _sample}), hasLength(3));
    expect(ServiceCategory.listFromJson({'items': _sample}), hasLength(3));
    expect(
      ServiceCategory.listFromJson([
        ..._sample,
        _sample.first,
        {'title': 'IDsiz'},
        'not a map',
      ]),
      hasLength(3),
    );
    expect(ServiceCategory.listFromJson(null), isEmpty);
  });

  test('visible: active, named, with services (count unknown is shown), top-level; by sort_order (stable)', () {
    final all = ServiceCategory.listFromJson([
      ..._sample,
      {'id': 'off', 'title': "O'chirilgan", 'sort_order': 0, 'is_active': false, 'services_count': 3},
      {'id': 'empty', 'title': "Bo'sh", 'sort_order': 0, 'services_count': 0},
      {'id': 'unknown', 'title': 'Soni noma\'lum', 'sort_order': 25},
      {'id': 'child', 'title': 'Ichki', 'parent_id': 'b2e71809-8fec-45ff-8276-a091679fcac6', 'services_count': 2},
      {'id': 'orphan', 'title': 'Otasi yo\'q', 'parent_id': 'missing', 'sort_order': 30, 'services_count': 1},
      {'id': 'noname', 'title': '', 'sort_order': 1, 'services_count': 1},
    ]);
    expect(ServiceCategory.visible(all).map((c) => c.id), [
      'b2e71809-8fec-45ff-8276-a091679fcac6',
      'a46a2ba5-0000-0000-0000-000000000000',
      '74d98a1b-0000-0000-0000-000000000000',
      'unknown',
      'orphan',
    ]);
  });

  group('GET /marketplace/service-categories (2026-11-21, MOBILE §10)', () {
    final body = jsonDecode(File('docs/backend_samples/marketplace_service-categories.json').readAsStringSync());

    test('the production sample: 33 visible categories, each with its own services_url', () {
      final all = ServiceCategory.listFromJson(body);
      expect(all, hasLength(33));
      final visible = ServiceCategory.visible(all);
      expect(visible, hasLength(33));
      for (final c in all) {
        expect(c.servicesUrl, '/services?category_id=${c.id}&catalog_only=true&summary=true', reason: c.slug);
      }
      final it = all.firstWhere((c) => c.slug.startsWith('cat-it-startap'));
      expect(it.title, 'IT, стартап ва онлайн бизнес');
      expect(it.titleI18n['uz_latn'], 'IT, startap va onlayn biznes');
      expect(it.titleI18n['uz_cyrl'], 'ИТ, стартап ва онлайн бизнес');
      expect(it.descriptionI18n['uz_latn'], startsWith('IT Park rezidentligi'));
      expect(it.key, 'it_startap_va_onlayn_biznes');
      expect(all.where((c) => c.isSos), hasLength(1));
    });

    test('services_url: only the backend\'s own catalog path is followed (web catalogPath)', () {
      String url(Object? v) => ServiceCategory.fromJson({'id': 'c', 'services_url': v}).servicesUrl;
      expect(url('/services?category_id=c&catalog_only=true'), '/services?category_id=c&catalog_only=true');
      expect(url(' /services?category_id=c '), '/services?category_id=c');
      for (final bad in [
        'https://evil.example/services?x=1',
        '//evil.example/services?x=1',
        '/services/../admin?x=1',
        '/admin?x=1',
        '/services',
        '',
        null,
        42,
      ]) {
        expect(url(bad), '', reason: '$bad');
      }
      expect(ServiceCategory.catalogPath('/document-templates?x=1', prefix: '/document-templates'), isNotEmpty);
    });

    test('i18n maps drop blank values; an old answer without them keeps empty maps', () {
      final c = ServiceCategory.fromJson({
        'id': 'c',
        'title': 'Т',
        'title_i18n': {'uz_latn': 'T', 'uz_cyrl': ' ', 'ru': null},
      });
      expect(c.titleI18n, {'uz_latn': 'T'});
      expect(ServiceCategory.fromJson(const {'id': 'c'}).titleI18n, isEmpty);
      expect(ServiceCategory.fromJson(const {'id': 'c'}).servicesUrl, '');
    });
  });
}
