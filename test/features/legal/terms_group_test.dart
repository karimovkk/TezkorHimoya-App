import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_audience.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_items.dart';
import 'package:tezkor_himoya_app/features/legal/logic/legal_text.dart';

ConsentDoc _doc(String slug, {String id = ''}) =>
    ConsentDoc.fromJson({'id': id.isEmpty ? slug : id, 'slug': slug, 'version': '1.0', 'title': slug});

/// Production ro'yxati (`GET /legal/consents?lang=uz`, 11 ta hujjat).
List<ConsentDoc> _production() {
  final raw = jsonDecode(File('test/features/legal/fixtures/legal_consents.json').readAsStringSync()) as List;
  return ConsentRules.currentConsents([for (final m in raw) ConsentDoc.fromJson(dict(m))]);
}

void main() {
  group('hidden documents (age_18 and the refund rules are never shown or accepted)', () {
    test('current documents never include a hidden one', () {
      final current = _production();
      expect(current, hasLength(9));
      for (final hidden in ConsentRules.hiddenSlugs) {
        expect(current.map((d) => d.slug), isNot(contains(hidden)), reason: hidden);
      }
    });

    test('no role is asked to accept a hidden document, every other required document stays', () {
      final current = _production();
      List<String> slugs(ConsentAudience a) => ConsentRules.consentsFor(current, a).map((d) => d.slug).toList();
      for (final a in ConsentAudience.values) {
        for (final hidden in ConsentRules.hiddenSlugs) {
          expect(slugs(a), isNot(contains(hidden)), reason: '$a $hidden');
        }
      }
      // Mijoz: yashirilganlardan boshqa hamma hujjat avvalgidek.
      expect(slugs(ConsentAudience.client), [
        'user_offer',
        'privacy',
        'platform_rules',
        'cookie',
        'personal_data_consent',
        'remote_assistance_consent',
      ]);
      expect(slugs(ConsentAudience.advocate), containsAll(['organization_agreement', 'lawyer_partnership_offer']));
      // Xom ro'yxat berilsa ham (currentConsents'siz) — yosh hujjati yo'q.
      expect(ConsentRules.consentsFor([_doc('age_18'), _doc('privacy')], ConsentAudience.client).map((d) => d.slug), [
        'privacy',
      ]);
    });

    test('registration placeholders carry no hidden document', () {
      for (final hidden in ConsentRules.hiddenSlugs) {
        expect(ConsentRules.placeholderSlugs, isNot(contains(hidden)), reason: hidden);
      }
      // Mijozning "Foydalanish shartlari" hujjatlari to'liq (hamkorlik hujjatlari mijozga berilmaydi).
      expect(ConsentRules.placeholderSlugs, containsAll(['user_offer', 'cookie', 'remote_assistance_consent']));
    });
  });

  group('"Foydalanish shartlari" group', () {
    test('the three terms documents become one item at the position of the first one', () {
      final current = ConsentRules.consentsFor(_production(), ConsentAudience.client);
      final items = LegalItem.of(current);
      expect(items, hasLength(4));
      final terms = items.first as LegalTermsItem;
      expect(terms.docs.map((d) => d.slug), ['user_offer', 'cookie', 'remote_assistance_consent']);
      expect(
        [for (final i in items.skip(1)) (i as LegalDocItem).doc.slug],
        ['privacy', 'platform_rules', 'personal_data_consent'],
      );
      // Hech bir hujjat yo'qolmaydi va takrorlanmaydi: qabul qilish ro'yxati o'zgarmaydi.
      expect(items.expand((i) => i.docs).map((d) => d.slug).toSet(), current.map((d) => d.slug).toSet());
      expect(items.expand((i) => i.docs), hasLength(current.length));
    });

    test('advocate and lawyer (2026-11-20): the partnership documents go into the same group — four items like '
        'the client', () {
      for (final (audience, partner) in [
        (ConsentAudience.advocate, ['lawyer_partnership_offer', 'organization_agreement']),
        (ConsentAudience.lawyer, ['lawyer_partnership_offer']),
      ]) {
        final current = ConsentRules.consentsFor(_production(), audience);
        final items = LegalItem.of(current);
        expect(items, hasLength(4), reason: '$audience');
        final terms = items.first as LegalTermsItem;
        expect(terms.docs.map((d) => d.slug), [
          'user_offer',
          ...partner,
          'cookie',
          'remote_assistance_consent',
        ], reason: '$audience');
        expect(
          [for (final i in items.skip(1)) (i as LegalDocItem).doc.slug],
          ['privacy', 'platform_rules', 'personal_data_consent'],
          reason: '$audience',
        );
        // Qabul qilinadigan ro'yxat o'zgarmaydi: hech bir hujjat yo'qolmaydi va takrorlanmaydi.
        expect(items.expand((i) => i.docs), hasLength(current.length));
        expect(items.expand((i) => i.docs).map((d) => d.slug).toSet(), current.map((d) => d.slug).toSet());
      }
    });

    test('a single missing terms document is still shown as the group; none — no group', () {
      final items = LegalItem.of([_doc('privacy'), _doc('cookie')]);
      expect(items.first, isA<LegalDocItem>());
      expect((items.last as LegalTermsItem).docs.single.slug, 'cookie');
      expect(LegalItem.of([_doc('privacy'), _doc('platform_rules')]).whereType<LegalTermsItem>(), isEmpty);
      expect(LegalItem.of(const []), isEmpty);
    });

    test('the old "terms" alias counts as the offer', () {
      final items = LegalItem.of([_doc('cookie'), _doc('terms'), _doc('privacy')]);
      expect((items.first as LegalTermsItem).docs.map((d) => d.slug), ['terms', 'cookie']);
      expect(ConsentRules.isTerms(_doc('terms')), isTrue);
      expect(ConsentRules.isTerms(_doc('privacy')), isFalse);
    });
  });

  group('document text blocks (viewer)', () {
    /// Blok matni, sarlavhami (qalin) va tekislanishi.
    List<(String, bool, DocAlign)> shape(List<DocBlock> blocks) => [
      for (final b in blocks.cast<DocParagraph>()) (b.text, b.runs.every((r) => r.bold), b.align),
    ];

    test('production-style text: one clause per line, upper-case lines are headings', () {
      const body =
          'COOKIE SIYOSATI\n'
          'Tezkor Himoya.uz va «Tezkor Himoya» ilovasida cookie • Tahrir 1.0\n'
          '1. COOKIE NIMA\n'
          '1.1. Cookie — veb-sayt qurilmangizga joylashtiradigan kichik matn fayli.\n'
          '  \n'
          'TOʻLOV, QAYTARISH VA KAFOLAT QOIDALARI';
      expect(shape(LegalText.docBlocks(body)), const [
        ('COOKIE SIYOSATI', true, DocAlign.center),
        ('Tezkor Himoya.uz va «Tezkor Himoya» ilovasida cookie • Tahrir 1.0', false, DocAlign.center),
        ('1. COOKIE NIMA', true, DocAlign.center),
        ('1.1. Cookie — veb-sayt qurilmangizga joylashtiradigan kichik matn fayli.', false, DocAlign.justify),
        ('TOʻLOV, QAYTARISH VA KAFOLAT QOIDALARI', true, DocAlign.center),
      ]);
    });

    test('short codes and numbers are not headings; blank-line paragraphs still work', () {
      expect(
        shape(LegalText.docBlocks('Kirish matni bu yerda boshlanadi va davom etadi.\n\n1.2.\n\nOK\n\nMChJ «Tezkor»')),
        const [
          ('Kirish matni bu yerda boshlanadi va davom etadi.', false, DocAlign.justify),
          // Matnsiz raqam — oddiy band (sarlavha emas).
          ('1.2.', false, DocAlign.justify),
          ('OK', false, DocAlign.start),
          ('MChJ «Tezkor»', false, DocAlign.start),
        ],
      );
    });
  });
}
