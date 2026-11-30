import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_audience.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_ref.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/pending_consent.dart';

void main() {
  group('MyConsentRow.fromJson (GET /legal/consents/me)', () {
    test('summary row nested under consent', () {
      final r = MyConsentRow.fromJson({
        'consent': {
          'id': 'c1',
          'slug': 'privacy',
          'version': '1.0',
          'title': 'Maxfiylik siyosati',
          'language': 'uz',
        },
        'accepted': true,
        'requires_reaccept': false,
        'accepted_at': '2026-11-01T10:00:00Z',
        'detail_url': '/legal/consents/c1',
      });
      expect(r.id, 'c1');
      expect(r.slug, 'privacy');
      expect(r.version, '1.0');
      expect(r.title, 'Maxfiylik siyosati');
      expect(r.accepted, isTrue);
      expect(r.requiresReaccept, isFalse);
      expect(r.isCurrent, isTrue);
      expect(r.acceptedAt, DateTime.utc(2026, 11, 1, 10));
      expect(r.detailUrl, '/legal/consents/c1');
    });

    test('flat row: consent_id wins, missing accepted means accepted, default detail url', () {
      final r = MyConsentRow.fromJson({
        'consent_id': 'c2',
        'id': 'row-9',
        'slug': 'User_Offer',
        'version': '2.0',
        'requires_reaccept': true,
        'title_i18n': {'ru': 'Оферта', 'uz': 'Oferta'},
      }, lang: 'ru');
      expect(r.id, 'c2');
      expect(r.slug, 'user_offer');
      expect(r.accepted, isTrue);
      expect(r.requiresReaccept, isTrue);
      expect(r.isCurrent, isFalse);
      expect(r.title, 'Оферта');
      expect(r.detailUrl, '/legal/consents/c2');
    });

    test('a flat field (even null) shadows the nested one; accepted false is respected', () {
      final r = MyConsentRow.fromJson({
        'consent': {'id': 'c3', 'version': '1.0'},
        'version': null,
        'accepted': false,
      });
      expect(r.id, 'c3');
      expect(r.version, '');
      expect(r.accepted, isFalse);
      expect(r.isCurrent, isFalse);
    });
  });

  group('ConsentRef', () {
    test('ids, numbers and maps with every id key', () {
      expect(ConsentRef.fromJson('abc')?.id, 'abc');
      expect(ConsentRef.fromJson(42)?.id, '42');
      final m = ConsentRef.fromJson({'consent_document_id': 'd1', 'slug': 'PRIVACY', 'version': '1.0'});
      expect(m?.id, 'd1');
      expect(m?.slug, 'privacy');
      expect(m?.version, '1.0');
      expect(ConsentRef.fromJson({'document_id': 'd2'})?.id, 'd2');
      expect(ConsentRef.fromJson({'id': 'd3'})?.id, 'd3');
      expect(ConsentRef.fromJson({'slug': 'x'}), isNull);
      expect(ConsentRef.fromJson(null), isNull);
    });

    test('accepted consents from /auth/me (accepted_consents | user_consents | consents)', () {
      expect(ConsentRef.listFromUser({'accepted_consents': ['a', {'consent_id': 'b', 'version': '1.0'}]})
          .map((r) => r.id), ['a', 'b']);
      expect(ConsentRef.listFromUser({'user_consents': [{'id': 'c'}]}).single.id, 'c');
      expect(ConsentRef.listFromUser({'consents': 'x'}), isEmpty);
      expect(ConsentRef.listFromUser({'id': 'u1'}), isEmpty);
    });
  });

  group('PendingConsent ("<id>|<version>")', () {
    test('parse and encode', () {
      expect(PendingConsent.parse('d1|1.0'), const PendingConsent('d1', '1.0'));
      expect(PendingConsent.parse('d2|'), const PendingConsent('d2', ''));
      expect(PendingConsent.parse('d3'), const PendingConsent('d3', ''));
      expect(PendingConsent.parse('|1.0'), isNull);
      expect(PendingConsent.parse(''), isNull);
      expect(const PendingConsent('d1', '1.0').encode(), 'd1|1.0');
    });

    test('a refused record keeps its marker ("<id>|<version>|refused")', () {
      final r = PendingConsent.parse('d1|1.0|refused');
      expect(r, const PendingConsent('d1', '1.0', refused: true));
      expect(r!.encode(), 'd1|1.0|refused');
      expect(PendingConsent.parse('d2||refused'), const PendingConsent('d2', '', refused: true));
      expect(const PendingConsent('d1', '1.0').asRefused().encode(), 'd1|1.0|refused');
      expect(PendingConsent.parse('d1|1.0')!.refused, isFalse);
      expect(const PendingConsent('d1', '1.0') == const PendingConsent('d1', '1.0', refused: true), isFalse);
    });
  });

  group('ConsentAcceptResult.fromError', () {
    test('409 or "already" wording counts as recorded', () {
      expect(ConsentAcceptResult.fromError(409, '').outcome, ConsentAcceptOutcome.synced);
      expect(ConsentAcceptResult.fromError(400, 'Rozilik allaqachon qabul qilingan').outcome,
          ConsentAcceptOutcome.synced);
      expect(ConsentAcceptResult.fromError(422, 'Already accepted').outcome, ConsentAcceptOutcome.synced);
      expect(ConsentAcceptResult.fromError(400, 'Согласие уже принято').outcome, ConsentAcceptOutcome.synced);
    });

    test('0/401/408/425/429/5xx retry later; other 4xx are refused for good', () {
      for (final s in [0, 401, 408, 425, 429, 500, 502, 503]) {
        expect(ConsentAcceptResult.fromError(s, '').outcome, ConsentAcceptOutcome.retry, reason: '$s');
      }
      for (final s in [400, 403, 404, 422]) {
        expect(ConsentAcceptResult.fromError(s, '').outcome, ConsentAcceptOutcome.failed, reason: '$s');
      }
      expect(ConsentAcceptResult.fromError(0, '').unreachable, isTrue);
      expect(ConsentAcceptResult.fromError(502, '').unreachable, isTrue);
      expect(ConsentAcceptResult.fromError(500, '').unreachable, isFalse);
    });
  });

  test('ConsentAudience.ofUser maps app roles; staff has no gate', () {
    AppUser u(String role) => AppUser.fromJson({'id': '1', 'role': role});
    expect(ConsentAudience.ofUser(u('client')), ConsentAudience.client);
    expect(ConsentAudience.ofUser(u('yurist')), ConsentAudience.lawyer);
    expect(ConsentAudience.ofUser(u('advokat')), ConsentAudience.advocate);
    expect(ConsentAudience.ofUser(u('advokat_tashkiloti')), ConsentAudience.advocate);
    expect(ConsentAudience.ofUser(u('admin')), isNull);
  });
}
