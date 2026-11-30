import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';

void main() {
  group('ConsentDoc.fromJson — real GET /legal/consents?lang=uz sample', () {
    final raw = jsonDecode(File('test/features/legal/fixtures/legal_consents.json').readAsStringSync()) as List;
    final docs = [for (final m in raw) ConsentDoc.fromJson(dict(m), lang: 'uz')];

    test('every production document parses with id, slug and version', () {
      expect(docs.length, 11);
      expect(docs.every((d) => d.id.isNotEmpty && d.slug.isNotEmpty && d.version == '1.0'), isTrue);
      // Ilova yashiradigan ikkita hujjat ham keladi ([ConsentRules.hiddenSlugs]).
      expect(docs.map((d) => d.slug).toSet(), {
        'client_advocate_contract_template',
        'cookie',
        'lawyer_partnership_offer',
        'organization_agreement',
        'personal_data_consent',
        'platform_rules',
        'privacy',
        'remote_assistance_consent',
        'user_offer',
        ...ConsentRules.hiddenSlugs,
      });
    });

    test('summary rows: Uzbek title, no body, active, not a fallback', () {
      final age = docs.firstWhere((d) => d.slug == 'age_18');
      expect(age.id, 'ef5176ae-ae6c-41ba-a455-eacf1a9d46c3');
      expect(age.title, "18 yoshdan katta foydalanuvchi tasdig'i");
      expect(age.body, '');
      expect(age.language, 'uz');
      expect(age.requestedLanguage, 'uz');
      expect(age.fallback, isFalse);
      expect(age.active, isTrue);
      expect(age.availableLanguages, ['uz', 'ru']);
      expect(age.titleI18n['ru'], 'ВОЗРАСТНОЕ ОГРАНИЧЕНИЕ И УСЛОВИЯ ИСПОЛЬЗОВАНИЯ (18+)');
      expect(age.createdAtDate, DateTime.parse('2026-09-15T08:10:30.888632Z'));
    });
  });

  group('ConsentDoc.fromJson — language contract and fallbacks', () {
    test('honest Uzbek fallback for an English request', () {
      final d = ConsentDoc.fromJson({
        'id': 'd1',
        'slug': 'user_offer',
        'aliases': ['terms', ' TERMS2 '],
        'version': '2.0',
        'title': 'Foydalanuvchi ofertasi',
        'body': 'OFERTA\nMatn',
        'requested_language': 'en',
        'language': 'uz',
        'translation_fallback': true,
        'available_languages': ['uz', 'ru', 'uz'],
        'title_i18n': {'uz': 'Foydalanuvchi ofertasi', 'ru': 'Оферта'},
        'body_i18n': {'uz': 'OFERTA\nMatn', 'ru': 'ОФЕРТА'},
      }, lang: 'en');
      expect(d.title, 'Foydalanuvchi ofertasi');
      expect(d.body, 'OFERTA\nMatn');
      expect(d.language, 'uz');
      expect(d.requestedLanguage, 'en');
      expect(d.fallback, isTrue);
      expect(d.aliases, ['terms', 'terms2']);
      expect(d.availableLanguages, ['uz', 'ru']);
    });

    test('older response: title/body from the i18n maps in the asked language, else Uzbek', () {
      final ru = ConsentDoc.fromJson({
        'consent_id': 'd2',
        'type': 'Privacy',
        'version_label': 'v1.1',
        'title_i18n': {'uz': 'Maxfiylik', 'ru': 'Конфиденциальность'},
        'body_i18n': {'uz': 'Matn', 'ru': 'Текст'},
      }, lang: 'ru');
      expect(ru.id, 'd2');
      expect(ru.slug, 'privacy');
      expect(ru.version, 'v1.1');
      expect(ru.title, 'Конфиденциальность');
      expect(ru.language, 'ru');
      expect(ru.body, 'Текст');
      expect(ru.fallback, isFalse);
      // available_languages yo'q: sarlavha va matni bor tillar.
      expect(ru.availableLanguages, ['uz', 'ru']);

      final en = ConsentDoc.fromJson({
        'document_id': 'd3',
        'code': 'cookie',
        'title_json': {'uz_latn': 'Cookie siyosati', 'uz_cyrl': 'Куки'},
        'body_json': {'uz_latn': 'Cookie matni'},
      }, lang: 'en');
      expect(en.id, 'd3');
      expect(en.title, 'Cookie siyosati');
      expect(en.language, 'uz');
      expect(en.body, 'Cookie matni');
      expect(en.fallback, isTrue);
    });

    test('new *_i18n map wins over the legacy *_json for the same language', () {
      final d = ConsentDoc.fromJson({
        'id': 'd',
        'slug': 's',
        'title_i18n': {'uz': 'Yangi'},
        'title_json': {'uz_latn': 'Eski', 'ru': 'Старый'},
      });
      expect(d.titleI18n, {'uz': 'Yangi', 'ru': 'Старый'});
    });

    test('content/text and name fallbacks; a Map name is never shown', () {
      final a = ConsentDoc.fromJson({'id': 'a', 'slug': 's', 'name': 'Nomi', 'content': 'Mazmun'});
      expect(a.title, 'Nomi');
      expect(a.body, 'Mazmun');
      final b = ConsentDoc.fromJson({
        'id': 'b',
        'slug': 's',
        'name': {'uz': 'x'},
        'text': 'Matn',
      });
      expect(b.title, '');
      expect(b.body, 'Matn');
    });

    test('inactive variants', () {
      for (final v in [false, 'false', 0]) {
        expect(ConsentDoc.fromJson({'id': 'x', 'slug': 's', 'is_active': v}).active, isFalse);
      }
      expect(ConsentDoc.fromJson({'id': 'x', 'slug': 's', 'active': false}).active, isFalse);
      expect(ConsentDoc.fromJson({'id': 'x', 'slug': 's'}).active, isTrue);
    });

    test('created_at falls back to published_at and updated_at', () {
      expect(
        ConsentDoc.fromJson({'id': 'x', 'slug': 's', 'published_at': '2026-01-02T00:00:00Z'}).createdAt,
        '2026-01-02T00:00:00Z',
      );
      expect(
        ConsentDoc.fromJson({'id': 'x', 'slug': 's', 'updated_at': '2026-01-03T00:00:00Z'}).createdAt,
        '2026-01-03T00:00:00Z',
      );
    });

    test('placeholder rows have only a slug', () {
      const p = ConsentDoc.placeholder('terms');
      expect(p.isPlaceholder, isTrue);
      expect(p.slug, 'terms');
      expect(p.title, '');
    });
  });
}
