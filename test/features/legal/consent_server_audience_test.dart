import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_audience.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';

/// 2026-11-23: backend `/legal/consents` da `audience` (backend rollari) va
/// `acceptance_required` ni to'ldirdi — production namunasi
/// `test/features/legal/fixtures/legal_consents_2026_11_23.json`. Ilova mahalliy slug
/// jadvali o'rniga shu maydonlarni oladi; eski javobda (hammasi bo'sh) — avvalgidek.
void main() {
  final live = [
    for (final j
        in jsonDecode(File('test/features/legal/fixtures/legal_consents_2026_11_23.json').readAsStringSync()) as List)
      ConsentDoc.fromJson(j as Map<String, dynamic>),
  ];

  Set<String> slugs(Iterable<ConsentDoc> docs) => {for (final d in docs) d.slug};

  test('audience and acceptance_required are read from the list', () {
    final offer = live.firstWhere((d) => d.slug == 'user_offer');
    expect(offer.audience, ['client', 'yurist', 'advokat', 'advokat_tashkiloti']);
    expect(offer.acceptanceRequired, isTrue);
    final cookie = live.firstWhere((d) => d.slug == 'cookie');
    expect(cookie.acceptanceRequired, isFalse);
    final template = live.firstWhere((d) => d.slug == 'client_advocate_contract_template');
    expect(template.audience, isEmpty);
    expect(ConsentDoc.fromJson(const {'id': 'x', 'slug': 'privacy'}).acceptanceRequired, isNull);
    expect(ConsentRules.serverAudience(live), isTrue);
  });

  test('who gets which documents follows the server audience', () {
    final client = slugs(ConsentRules.consentsFor(live, ConsentAudience.client));
    expect(client, {
      'user_offer',
      'privacy',
      'personal_data_consent',
      'platform_rules',
      'cookie',
      'remote_assistance_consent',
    });
    final lawyer = slugs(ConsentRules.consentsFor(live, ConsentAudience.lawyer));
    expect(lawyer, {
      'user_offer',
      'privacy',
      'personal_data_consent',
      'platform_rules',
      'cookie',
      'lawyer_partnership_offer',
    });
    // Oddiy advokat — tashkilot shartnomasisiz (u faqat advokat_tashkiloti uchun).
    expect(slugs(ConsentRules.consentsFor(live, ConsentAudience.advocate)), lawyer);
    final org = slugs(ConsentRules.consentsFor(live, ConsentAudience.advocate, role: 'advokat_tashkiloti'));
    expect(org, {
      'user_offer',
      'privacy',
      'personal_data_consent',
      'platform_rules',
      'cookie',
      'organization_agreement',
    });
    // Har buyurtmada imzolanadigan shablon hech kimga ro'yxatdan o'tishda chiqmaydi.
    for (final a in ConsentAudience.values) {
      expect(slugs(ConsentRules.consentsFor(live, a)), isNot(contains('client_advocate_contract_template')));
    }
  });

  test('the gate requires only acceptance_required documents', () {
    final required = slugs(ConsentRules.requiredFor(live, ConsentAudience.client));
    expect(required, {'user_offer', 'privacy', 'personal_data_consent', 'platform_rules'});
    for (final hidden in ConsentRules.hiddenSlugs) {
      expect(required, isNot(contains(hidden)), reason: 'a hidden document is never required: $hidden');
    }
    expect(required, isNot(contains('cookie')));
    expect(required, isNot(contains('remote_assistance_consent')));
    final lawyer = slugs(ConsentRules.requiredFor(live, ConsentAudience.lawyer, role: 'yurist'));
    expect(lawyer, {'user_offer', 'privacy', 'personal_data_consent', 'platform_rules', 'lawyer_partnership_offer'});
  });

  test('an old answer (empty audience, acceptance_required false everywhere) keeps the local slug rules', () {
    final old = [
      for (final d in live)
        ConsentDoc.fromJson({
          'id': d.id,
          'slug': d.slug,
          'version': d.version,
          'audience': const [],
          'acceptance_required': false,
        }),
    ];
    expect(ConsentRules.serverAudience(old), isFalse);
    final client = slugs(ConsentRules.requiredFor(old, ConsentAudience.client));
    // Mahalliy jadval: hamkorlik va tashkilot hujjatlari mijozga emas; qolgani — hammaga, majburiy.
    expect(client, contains('cookie'));
    expect(client, contains('remote_assistance_consent'));
    expect(client, isNot(contains('lawyer_partnership_offer')));
    expect(client, isNot(contains('organization_agreement')));
    expect(slugs(ConsentRules.consentsFor(old, ConsentAudience.advocate)), contains('organization_agreement'));
  });

  test('the settings list keeps the terms grouping but filters it by the server audience', () {
    // Sozlamalar ro'yxati `currentConsents` dan o'tadi (legal_documents_controller).
    final current = ConsentRules.currentConsents(live);
    final client = slugs(ConsentRules.listFor(current, ConsentAudience.client));
    expect(client, isNot(contains('lawyer_partnership_offer')));
    expect(client, contains('privacy'));
    final lawyer = slugs(ConsentRules.listFor(current, ConsentAudience.lawyer, role: 'yurist'));
    expect(lawyer, contains('lawyer_partnership_offer'));
    for (final hidden in ConsentRules.hiddenSlugs) {
      expect(client, isNot(contains(hidden)), reason: hidden);
      expect(lawyer, isNot(contains(hidden)), reason: hidden);
    }
    // Guruhdan tashqari hujjatlar o'zgarmaydi.
    expect(lawyer, contains('client_advocate_contract_template'));
  });
}
