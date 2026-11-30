import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/regions/region_catalog.dart';
import 'package:tezkor_himoya_app/core/regions/region_keys.dart';
import 'package:tezkor_himoya_app/core/regions/region_label.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/uz_region.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/region_field.dart';
import 'package:tezkor_himoya_app/features/home/ui/home_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/regions.dart' as lawyers;
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart' as lawyers_ui;
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_options.dart';
import 'package:tezkor_himoya_app/features/seller_clients/ui/widgets/client_labels.dart';

/// 14 ta hudud (2026-11-18, foydalanuvchi qarori) — hamma ro'yxatda bir xil
/// tartib va bir xil backend kalitlari (2026-11-21: backend faqat shularni
/// qabul qiladi, `GET /regions`).
/// Bugungi qisqa nomlar (egasi qarori 4 ochiq — o'zgarmagan).
const _uzNames = [
  'Toshkent shahri',
  'Andijon',
  'Buxoro',
  "Farg'ona",
  'Jizzax',
  'Namangan',
  'Navoiy',
  'Qashqadaryo',
  "Qoraqalpog'iston Respublikasi",
  'Samarqand',
  'Sirdaryo',
  'Surxondaryo',
  'Toshkent viloyati',
  'Xorazm',
];

const _keys = [
  'tashkent',
  'andijan',
  'bukhara',
  'fergana',
  'jizzakh',
  'namangan',
  'navoi',
  'kashkadarya',
  'karakalpakstan',
  'samarkand',
  'syrdarya',
  'surkhandarya',
  'tashkent_region',
  'khorezm',
];

/// `test/core/fixtures/regions.json`: kalit → til → nom.
Map<String, Map<String, String>> _sample() {
  final body = jsonDecode(File('test/core/fixtures/regions.json').readAsStringSync()) as Map;
  return {
    for (final it in (body['items'] as List).cast<Map>())
      it['key'] as String: (it['labels'] as Map).cast<String, String>(),
  };
}

Future<AppLocalizations> _l(String tag) => AppLocalizations.delegate.load(switch (tag) {
  'uz_Cyrl' => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
  'uz_Latn' => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn'),
  _ => Locale(tag),
});

void main() {
  setUp(RegionCatalog.reset);
  tearDown(RegionCatalog.reset);

  test('registration, seller profile, specialists and home share the same 14 keys in the owner\'s order', () {
    expect(UzRegion.values.map((r) => r.wire), _keys);
    expect(regionKeyOrder, _keys);
    expect(regionKeys, _keys);
    expect(lawyers.regionKeys, _keys);
    expect(homeRegions, _keys, reason: 'dead code, kept for home_screen_test');
    // Backend namunasidagi kalitlar — aynan shu 14 ta (tartibi boshqacha).
    expect(_sample().keys.toSet(), _keys.toSet());
    expect(UzRegion.fromWire('tashkent_region'), UzRegion.tashkentRegion);
    expect(UzRegion.fromWire(' samarkand '), UzRegion.samarkand);
    expect(UzRegion.fromWire('Samarqand'), isNull);
  });

  test('every helper shows one name per region, the same everywhere, in all 5 languages (core label)', () async {
    for (final tag in ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
      final l = await _l(tag);
      final auth = [for (final r in UzRegion.values) uzRegionLabel(l, r)];
      final seller = [for (final k in regionKeys) regionLabel(l, k)];
      final specialists = [for (final k in _keys) lawyers_ui.regionName(l, k)];
      final cards = [for (final k in _keys) lawyers_ui.regionLabel(l, k)];
      final clients = [for (final k in _keys) ClientLabels.region(l, k)];
      expect(auth.toSet(), hasLength(14), reason: tag);
      expect(auth.any(_keys.contains), isFalse, reason: '$tag: no raw keys');
      for (final names in [seller, specialists, cards, clients]) {
        expect(names, auth, reason: tag);
      }
      if (tag == 'uz') expect(auth, _uzNames, reason: 'owner decision 4 open: today\'s short names');
    }
  });

  test('owner decision 4 (full backend names) is ready behind regionFullLabels: equals GET /regions', () async {
    final sample = _sample();
    expect(regionFullLabels, isFalse);
    for (final (tag, label) in [('uz', 'uz_latn'), ('uz_Cyrl', 'uz_cyrl'), ('ru', 'ru'), ('en', 'en')]) {
      final l = await _l(tag);
      expect([for (final k in _keys) regionLabelOf(l, k, full: true)], [for (final k in _keys) sample[k]![label]!]);
    }
    // Yangi lotin — uz_latn dan o'girilgan (Ğ, Ş).
    final latn = await _l('uz_Latn');
    expect(regionLabelOf(latn, 'fergana', full: true), 'Farğona viloyati');
    expect(regionLabelOf(latn, 'tashkent', full: true), 'Toşkent şahri');
  });

  test('old free text resolves to the right key (city vs region, short and long forms, centre cities)', () async {
    final uz = await _l('uz');
    final ru = await _l('ru');
    final en = await _l('en');
    // Eski sotuvchi yozuvlari — "Toshkent shahri" va h.k.
    expect(regionKeyOf(uz, 'Toshkent shahri'), 'tashkent');
    expect(regionKeyOf(uz, 'Toshkent'), 'tashkent');
    expect(regionKeyOf(uz, 'Toshkent viloyati'), 'tashkent_region');
    expect(regionKeyOf(uz, 'Toshkent viloyati, Chirchiq'), 'tashkent_region');
    expect(regionKeyOf(uz, 'tashkent_region'), 'tashkent_region');
    expect(regionKeyOf(en, 'Tashkent region'), 'tashkent_region');
    expect(regionKeyOf(en, 'Tashkent city'), 'tashkent');
    expect(regionKeyOf(ru, 'Ташкентская область'), 'tashkent_region');
    expect(regionKeyOf(uz, "Qoraqalpog'iston"), 'karakalpakstan');
    expect(regionKeyOf(uz, 'Sirdaryo viloyati'), 'syrdarya');
    expect(regionKeyOf(uz, 'Surxondaryo'), 'surkhandarya');
    // Markaz shahri — viloyat kaliti (avval matn o'zicha qolardi).
    expect(regionKeyOf(uz, 'Olmaliq'), 'tashkent_region');
    // Noma'lum matn — o'zicha qoladi.
    expect(regionKeyOf(uz, 'Moskva'), 'Moskva');
    expect(regionLabel(uz, 'tashkent_region'), 'Toshkent viloyati');
    expect(regionLabel(ru, 'karakalpakstan'), 'Республика Каракалпакстан');
    expect(regionLabel(uz, 'Samarqand viloyati'), 'Samarqand');
    expect(regionLabel(uz, 'Moskva'), 'Moskva');
  });

  test('client base: only a key becomes a label; a typed address stays as typed', () async {
    final uz = await _l('uz');
    expect(ClientLabels.region(uz, 'tashkent_city'), 'Toshkent shahri');
    expect(ClientLabels.region(uz, 'SAMARKAND'), 'Samarqand');
    expect(ClientLabels.region(uz, 'Toshkent, Chilonzor 5'), 'Toshkent, Chilonzor 5');
    expect(ClientLabels.region(uz, ''), '');
  });

  test('home labels (no screen uses them any more) still answer their own test', () async {
    final uz = await _l('uz');
    final en = await _l('en');
    expect(homeRegionLabel(uz, 'Toshkent'), 'Toshkent shahri');
    expect(homeRegionLabel(uz, 'Toshkent viloyati'), 'Toshkent viloyati');
    expect(homeRegionLabel(uz, 'Tashkent region'), 'Toshkent viloyati');
    expect(homeRegionLabel(en, 'surkhandarya'), 'Surkhandarya');
  });
}
