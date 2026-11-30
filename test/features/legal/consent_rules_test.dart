import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_audience.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_ref.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';

ConsentDoc doc(String id, String slug, String version, {bool active = true, String created = ''}) =>
    ConsentDoc.fromJson({'id': id, 'slug': slug, 'version': version, 'is_active': active, 'created_at': created});

void main() {
  test('versions compare by numeric segments', () {
    expect(ConsentRules.compareVersions('1.10', '1.9'), greaterThan(0));
    expect(ConsentRules.compareVersions('2.0', '10.0'), lessThan(0));
    expect(ConsentRules.compareVersions('1', '1.0'), 0);
    expect(ConsentRules.sameVersion('1', '1.0'), isTrue);
    expect(ConsentRules.sameVersion('v1.0', '1'), isTrue);
    expect(ConsentRules.sameVersion('draft', 'draft'), isTrue);
    expect(ConsentRules.sameVersion('draft', '1.0'), isFalse);
    expect(ConsentRules.sameVersion('1.1', '1.0'), isFalse);
  });

  test('current: active only, newest version per slug, tie → later created_at, reading order; no age_18', () {
    final docs = [
      doc('p1', 'privacy', '1.0'),
      doc('p2', 'privacy', '1.10'),
      doc('p3', 'privacy', '1.9'),
      doc('c1', 'cookie', '1.0', created: '2026-01-01T00:00:00Z'),
      doc('c2', 'cookie', '1.0', created: '2026-02-01T00:00:00Z'),
      doc('o1', 'user_offer', '3.0', active: false),
      doc('o2', 'user_offer', '2.0'),
      doc('r1', 'platform_rules', '1.0'),
      doc('a1', 'age_18', '1.0'),
    ];
    final current = ConsentRules.currentConsents(docs);
    // Yosh tasdig'i (age_18) mobil ilovada umuman yo'q (2026-11-18).
    expect(current.map((d) => d.id), ['o2', 'p2', 'r1', 'c2']);
  });

  test('audience by slug: the web map plus the renamed production slugs', () {
    final raw = jsonDecode(File('test/features/legal/fixtures/legal_consents.json').readAsStringSync()) as List;
    final current = ConsentRules.currentConsents([for (final m in raw) ConsentDoc.fromJson(dict(m))]);
    List<String> slugs(ConsentAudience a) => ConsentRules.consentsFor(current, a).map((d) => d.slug).toList();

    expect(current.first.slug, 'user_offer');
    expect(slugs(ConsentAudience.client), isNot(contains('organization_agreement')));
    expect(slugs(ConsentAudience.client), containsAll(['user_offer', 'privacy']));
    // Yashirilgan hujjatlar (yosh tasdig'i, qaytarish qoidalari) hech kimga.
    for (final a in ConsentAudience.values) {
      for (final hidden in ConsentRules.hiddenSlugs) {
        expect(slugs(a), isNot(contains(hidden)), reason: '$a $hidden');
      }
    }
    expect(slugs(ConsentAudience.advocate), contains('organization_agreement'));
    expect(slugs(ConsentAudience.lawyer), isNot(contains('organization_agreement')));
    // Backend qayta nomlagan hujjatlar: hamkorlik ofertasi — faqat yurist va
    // advokat; mijoz-advokat shartnoma shabloni — ro'yxatdan o'tishda hech kimga.
    expect(slugs(ConsentAudience.client), isNot(contains('lawyer_partnership_offer')));
    expect(slugs(ConsentAudience.lawyer), contains('lawyer_partnership_offer'));
    expect(slugs(ConsentAudience.advocate), contains('lawyer_partnership_offer'));
    for (final a in ConsentAudience.values) {
      expect(slugs(a), isNot(contains('client_advocate_contract_template')));
    }

    final perOrder = [doc('x', 'client_provider_contract', '1.0'), doc('y', 'advocate_partnership', '1.0')];
    expect(ConsentRules.consentsFor(perOrder, ConsentAudience.client), isEmpty);
    expect(ConsentRules.consentsFor(perOrder, ConsentAudience.lawyer).single.slug, 'advocate_partnership');
  });

  test('covered by the same id and version, or the same slug and version', () {
    final privacy = doc('p2', 'privacy', '1.1');
    expect(ConsentRules.isCovered(privacy, const [ConsentRef(id: 'p2', version: '1.1')]), isTrue);
    expect(ConsentRules.isCovered(privacy, const [ConsentRef(id: 'p2')]), isTrue);
    expect(ConsentRules.isCovered(privacy, const [ConsentRef(id: 'p2', version: '1.0')]), isFalse);
    expect(ConsentRules.isCovered(privacy, const [ConsentRef(id: 'other', slug: 'privacy', version: '1.1')]), isTrue);
    expect(ConsentRules.isCovered(privacy, const [ConsentRef(id: 'other', slug: 'privacy')]), isFalse);

    final missing = ConsentRules.missing(
      [privacy, doc('o', 'user_offer', '1.0')],
      const [ConsentRef(id: 'o', version: '1')],
    );
    expect(missing.map((d) => d.id), ['p2']);
  });
}
