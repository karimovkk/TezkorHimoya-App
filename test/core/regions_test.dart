import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/regions/region_catalog.dart';
import 'package:tezkor_himoya_app/core/regions/region_error.dart';
import 'package:tezkor_himoya_app/core/regions/region_item.dart';
import 'package:tezkor_himoya_app/core/regions/region_keys.dart';
import 'package:tezkor_himoya_app/core/regions/region_label.dart';
import 'package:tezkor_himoya_app/core/regions/regions_provider.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

/// `GET /regions` javobi (production, 2026-11-23).
Object? _sampleBody() => jsonDecode(File('test/core/fixtures/regions.json').readAsStringSync());

/// Tarmoqsiz mijoz: `GET /regions` ga [reply] (yoki xato) beradi, hamma
/// so'rovlarni yozib oladi.
class _Api extends ApiClient {
  _Api(this.reply) : super(tokens: SecureStore());

  final Object? Function() reply;
  final calls = <({String method, String path, bool authorized})>[];

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    calls.add((method: method, path: path, authorized: authorized));
    return reply();
  }
}

Future<AppLocalizations> _l(String tag) => AppLocalizations.delegate.load(switch (tag) {
  'uz_Cyrl' => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
  'uz_Latn' => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn'),
  _ => Locale(tag),
});

void main() {
  setUp(RegionCatalog.reset);
  tearDown(RegionCatalog.reset);

  group('RegionItem (GET /regions)', () {
    test('the production sample: 14 keys with 4 labels each', () {
      final items = RegionItem.listFromJson(_sampleBody());
      expect(items, hasLength(14));
      expect(items.map((r) => r.key).toSet(), regionKeyOrder.toSet());
      final tashkent = items.firstWhere((r) => r.key == 'tashkent');
      expect(tashkent.labels, {
        'uz_latn': 'Toshkent shahri',
        'uz_cyrl': 'Тошкент шаҳри',
        'ru': 'Город Ташкент',
        'en': 'Tashkent city',
      });
    });

    test('fallbacks: a plain list, `regions`, `label` text; keyless and repeated rows are dropped', () {
      final items = RegionItem.listFromJson({
        'regions': [
          {'key': 'navoi', 'label': 'Navoiy viloyati'},
          {
            'id': 'bukhara',
            'label_i18n': {'uz-latn': ' Buxoro viloyati ', 'ru': ''},
          },
          {'label': 'Kalitsiz'},
          {'key': 'navoi', 'label': 'Takror'},
          'matn',
        ],
      });
      expect(items.map((r) => r.key), ['navoi', 'bukhara']);
      expect(items.first.labels, {'uz_latn': 'Navoiy viloyati'});
      expect(items.last.labels, {'uz_latn': 'Buxoro viloyati'});
      expect(
        RegionItem.listFromJson([
          {
            'key': 'andijan',
            'labels': {'en': 'Andijan region'},
          },
        ]).single.key,
        'andijan',
      );
      expect(RegionItem.listFromJson(null), isEmpty);
    });
  });

  group('RegionCatalog', () {
    test('the owner\'s order stays; an unknown backend key goes last', () {
      final items = [
        ...RegionItem.listFromJson(_sampleBody()),
        const RegionItem(key: 'new_city', labels: {'uz_latn': 'Yangi shahar'}),
      ];
      final c = RegionCatalog.of(items);
      expect(c.loaded, isTrue);
      expect(c.keys, [...regionKeyOrder, 'new_city']);
      expect(c.has('new_city'), isTrue);
      expect(RegionCatalog.empty.keys, regionKeyOrder);
      expect(RegionCatalog.empty.loaded, isFalse);
      expect(RegionCatalog.of(const []).loaded, isFalse);
    });
  });

  group('regionLabelOf', () {
    test('owner decision 4 is open: the switch is OFF — today\'s short names; the backend names are ready', () async {
      expect(regionFullLabels, isFalse);
      final uz = await _l('uz');
      final ru = await _l('ru');
      expect(regionLabelOf(uz, 'samarkand'), 'Samarqand');
      expect(regionLabelOf(ru, 'surkhandarya'), 'Сурхандарья');
      expect(regionLabelOf(uz, 'samarkand', full: true), 'Samarqand viloyati');
      expect(regionLabelOf(ru, 'surkhandarya', full: true), 'Сурхандарьинская область');
      // Qisqa nom ham hech qachon xom kalit emas va 14 tasi har xil.
      for (final tag in ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
        final l = await _l(tag);
        final names = [for (final k in regionKeyOrder) regionLabelOf(l, k)];
        expect(names.toSet(), hasLength(14), reason: tag);
        expect(names.any(regionKeyOrder.contains), isFalse, reason: tag);
      }
    });

    test('full, offline (no catalog): the ARB names equal the backend labels in uz, uz_Cyrl, ru, en', () async {
      final sample = {for (final r in RegionItem.listFromJson(_sampleBody())) r.key: r.labels};
      for (final (tag, label) in [('uz', 'uz_latn'), ('uz_Cyrl', 'uz_cyrl'), ('ru', 'ru'), ('en', 'en')]) {
        final l = await _l(tag);
        for (final k in regionKeyOrder) {
          expect(regionLabelOf(l, k, full: true), sample[k]![label], reason: '$tag $k');
          expect(regionArbLabel(l, k), sample[k]![label], reason: '$tag $k (ARB)');
        }
      }
    });

    test('full, loaded: the backend label in every script; new Latin is converted from uz_latn', () async {
      RegionCatalog.current.value = RegionCatalog.of([
        const RegionItem(
          key: 'fergana',
          labels: {
            'uz_latn': 'Farg‘ona vil.',
            'uz_cyrl': 'Фарғона вил.',
            'ru': 'Ферганская обл.',
            'en': 'Fergana reg.',
          },
        ),
      ]);
      expect(regionLabelOf(await _l('uz'), 'fergana', full: true), 'Farg‘ona vil.');
      expect(regionLabelOf(await _l('uz_Latn'), 'fergana', full: true), 'Farğona vil.');
      expect(regionLabelOf(await _l('uz_Cyrl'), 'fergana', full: true), 'Фарғона вил.');
      expect(regionLabelOf(await _l('ru'), 'fergana', full: true), 'Ферганская обл.');
      expect(regionLabelOf(await _l('en'), 'fergana', full: true), 'Fergana reg.');
      // Backend bermagan kalit — ARB nomi; qisqa ko'rinish o'zgarmaydi.
      expect(regionLabelOf(await _l('uz'), 'navoi', full: true), 'Navoiy viloyati');
      expect(regionLabelOf(await _l('uz'), 'fergana'), "Farg'ona");
    });

    test('a raw key is never shown; old free text maps to its key; unknown text stays (in the app script)', () async {
      final uz = await _l('uz');
      final cyr = await _l('uz_Cyrl');
      expect(regionLabelOf(uz, 'tashkent'), 'Toshkent shahri');
      expect(regionLabelOf(uz, ' tashkent_region '), 'Toshkent viloyati');
      expect(regionLabelOf(uz, 'г. Ташкент'), 'Toshkent shahri');
      expect(regionLabelOf(uz, 'Samarqand viloyati'), 'Samarqand');
      expect(regionLabelOf(uz, 'Termiz'), 'Surxondaryo');
      expect(regionLabelOf(uz, 'Moskva'), 'Moskva');
      expect(regionLabelOf(cyr, 'Moskva'), 'Москва');
      expect(regionLabelOf(uz, '  '), '');
      // Backend bergan qo'shimcha kalit — o'z nomi.
      RegionCatalog.current.value = RegionCatalog.of([
        const RegionItem(key: 'new_city', labels: {'uz_latn': 'Yangi shahar', 'ru': 'Новый город'}),
      ]);
      expect(regionLabelOf(uz, 'new_city'), 'Yangi shahar');
      expect(regionLabelOf(await _l('ru'), 'new_city'), 'Новый город');
    });

    test('strict: only keys (and other systems\' keys) become labels; typed text is not guessed', () async {
      final uz = await _l('uz');
      expect(regionLabelOf(uz, 'tashkent_city', strict: true), 'Toshkent shahri');
      expect(regionLabelOf(uz, 'SAMARKAND', strict: true), 'Samarqand');
      expect(regionLabelOf(uz, 'Toshkent, Chilonzor', strict: true), 'Toshkent, Chilonzor');
      expect(regionLabelOf(uz, 'Toshkent, Chilonzor'), 'Toshkent shahri');
    });
  });

  group('keys', () {
    test('isRegionKey: exactly the 14 keys', () {
      for (final k in regionKeyOrder) {
        expect(isRegionKey(k), isTrue, reason: k);
      }
      for (final bad in ['', 'Tashkent', 'tashkent_city', 'toshkent', ' tashkent']) {
        expect(isRegionKey(bad), isFalse, reason: bad);
      }
    });

    test('regionKeyFrom: keys, aliases, free text in uz (Latin/Cyrillic), ru, en, centre cities', () {
      const cases = {
        'tashkent': 'tashkent',
        'Toshkent shahri': 'tashkent',
        'Тошкент шаҳри': 'tashkent',
        'Город Ташкент': 'tashkent',
        'tashkent_city': 'tashkent',
        'Tashkent region': 'tashkent_region',
        'Ташкентская обл.': 'tashkent_region',
        'Chirchiq': 'tashkent_region',
        'Qoraqalpog‘iston Respublikasi': 'karakalpakstan',
        'Nukus': 'karakalpakstan',
        'Фарғона вилояти': 'fergana',
        'Qarshi': 'kashkadarya',
        'Xiva': 'khorezm',
        'Sirdaryo': 'syrdarya',
      };
      cases.forEach((raw, key) => expect(regionKeyFrom(raw), key, reason: raw));
      expect(regionKeyFrom('Moskva'), '');
      expect(regionKeyFrom(null), '');
      expect(regionKeyExact('Toshkent shahri'), '', reason: 'exact: text is not guessed');
      expect(regionKeyExact('KHOREZM'), 'khorezm');
    });

    test('422 region_invalid: on top (docs) and inside detail', () {
      expect(
        isRegionInvalid(ApiError.fromResponse(422, {'code': 'region_invalid', 'allowed': regionKeyOrder})),
        isTrue,
      );
      expect(
        isRegionInvalid(
          ApiError.fromResponse(422, {
            'detail': {'code': 'region_invalid'},
          }),
        ),
        isTrue,
      );
      expect(isRegionInvalid(ApiError.fromResponse(422, {'code': 'category_not_found'})), isFalse);
      expect(isRegionInvalid(null), isFalse);
    });
  });

  group('regionsProvider', () {
    ProviderContainer containerWith(_Api api, {bool fetch = true}) {
      final c = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(api), regionsFetchEnabledProvider.overrideWithValue(fetch)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('reads GET /regions once, without a token, and fills the shared catalog', () async {
      final api = _Api(_sampleBody);
      final c = containerWith(api);
      final catalog = await c.read(regionsProvider.future);
      expect(catalog.loaded, isTrue);
      expect(identical(RegionCatalog.current.value, catalog), isTrue);
      expect(api.calls.single, (method: 'GET', path: '/regions', authorized: false));
      await c.read(regionsProvider.future);
      expect(api.calls, hasLength(1), reason: 'kept for the app lifetime');
      expect(regionLabelOf(await _l('ru'), 'tashkent', full: true), 'Город Ташкент');
    });

    test('a failure keeps the ARB names and does not throw', () async {
      final api = _Api(() => throw ApiError.network());
      final c = containerWith(api);
      final catalog = await c.read(regionsProvider.future);
      expect(catalog.loaded, isFalse);
      expect(regionLabelOf(await _l('uz'), 'andijan', full: true), 'Andijon viloyati');
    });

    test('an empty or odd answer keeps the ARB names', () async {
      final c = containerWith(_Api(() => {'items': 'x'}));
      expect((await c.read(regionsProvider.future)).loaded, isFalse);
    });

    test('switched off (widget tests) — nothing is asked', () async {
      final api = _Api(_sampleBody);
      final c = containerWith(api, fetch: false);
      expect((await c.read(regionsProvider.future)).loaded, isFalse);
      expect(api.calls, isEmpty);
    });
  });
}
