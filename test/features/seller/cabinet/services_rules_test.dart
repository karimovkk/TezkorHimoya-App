import 'dart:io' show File;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_node.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_rule.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/seller_services_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/rule_text.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_glyph_keys.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_groups.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_rules_controller.dart';

import 'cabinet_fake_api.dart';

// Xizmat qoidalari (2026-11-21 — ilovada qabul qilish; web `rulesGate.ts`,
// `marketRuntime.ts`): modellar, xato ichidagi qoidalar, matn, belgi
// kalitlari, "Xizmatlarim" guruhlari va qabul qilish kontrolleri.
void main() {
  group('ServiceRule.fromJson', () {
    test('main keys', () {
      final r = ServiceRule.fromJson(const {
        'id': 'r1',
        'rule_key': 'contact',
        'audience': 'executor',
        'title': 'Muloqot qoidasi',
        'version': 3,
        'body': '<p>Matn</p>',
        'scope_type': 'Global',
        'effective_at': '2026-11-01T00:00:00Z',
        'accepted': false,
      });
      expect(r.id, 'r1');
      expect(r.ruleKey, 'contact');
      expect(r.audience, RuleAudience.executor);
      expect(r.title, 'Muloqot qoidasi');
      expect(r.version, '3', reason: 'a numeric version is text');
      expect(r.body, '<p>Matn</p>');
      expect(r.scopeType, 'global');
      expect(r.effectiveAt, DateTime.utc(2026, 11, 1));
      expect(r.accepted, isFalse);
      expect(r.acceptedAt, isNull);
    });

    test('fallback keys, scope from the ids, accepted from accepted_at', () {
      final r = ServiceRule.fromJson(const {
        'rule_id': 'r2',
        'key': 'k2',
        'rule_audience': 'performer',
        'name': 'Nom',
        'rule_version': 'v1',
        'content': 'Mazmun',
        'service_id': 's1',
        'effective_from': '2026-10-01T00:00:00Z',
        'accepted_at': '2026-10-02T09:00:00Z',
      });
      expect(r.id, 'r2');
      expect(r.ruleKey, 'k2');
      expect(r.audience, RuleAudience.executor);
      expect(r.title, 'Nom');
      expect(r.version, 'v1');
      expect(r.body, 'Mazmun');
      expect(r.scopeType, 'service', reason: 'no scope_type, a service id');
      expect(r.serviceId, 's1');
      expect(r.effectiveAt, DateTime.utc(2026, 10, 1));
      expect(r.accepted, isTrue, reason: 'accepted_at without the flag');
      expect(r.acceptedAt, DateTime.utc(2026, 10, 2, 9));
      expect(ServiceRule.fromJson(const {'text': 'T', 'category_id': 'c1'}).scopeType, 'category');
      expect(ServiceRule.fromJson(const {'description': 'D'}).body, 'D');
      expect(ServiceRule.fromJson(const {'scope': 'service'}).scopeType, 'service');
      expect(ServiceRule.fromJson(const {'accepted': true, 'accepted_at': ''}).accepted, isTrue);
      expect(ServiceRule.fromJson(const {'accepted': false, 'accepted_at': '2026-01-01'}).accepted, isFalse);
      expect(ServiceRule.fromJson(const {'key': 'only_key'}).label, 'only_key', reason: 'the key when no title');
    });

    test('audience', () {
      for (final a in ['client', 'Customer', 'buyer']) {
        expect(ruleAudienceOf(a), RuleAudience.client, reason: a);
      }
      for (final a in ['executor', 'performer', 'seller', 'lawyer']) {
        expect(ruleAudienceOf(a), RuleAudience.executor, reason: a);
      }
      expect(ruleAudienceOf(null), RuleAudience.unspecified);
      expect(ruleAudienceOf(''), RuleAudience.unspecified);
    });
  });

  group('ServiceRules.fromJson', () {
    test('items, rules or a bare list; client rules and empty rows dropped', () {
      final a = ServiceRules.fromJson(const {
        'items': [
          {'id': 'r1', 'title': 'A', 'accepted': false},
          {'id': 'c1', 'title': 'Mijoz', 'audience': 'client'},
          {'version': '1'},
        ],
        'all_accepted': false,
        'count': 7,
      });
      expect(a.items.map((r) => r.id), ['r1']);
      expect(a.allAccepted, isFalse);
      expect(a.count, 7);
      expect(a.missing.single.id, 'r1');

      final b = ServiceRules.fromJson(const {
        'rules': [
          {'id': 'r1', 'accepted': true},
        ],
      });
      expect(b.items.single.id, 'r1');
      expect(b.allAccepted, isTrue, reason: 'no flag: every rule accepted');
      expect(b.count, 1);

      final c = ServiceRules.fromJson(const [
        {'id': 'r1', 'accepted': true},
        {'id': 'r2'},
      ]);
      expect(c.items, hasLength(2));
      expect(c.allAccepted, isFalse);
      expect(ServiceRules.fromJson(null).items, isEmpty);
      expect(ServiceRules.fromJson(null).allAccepted, isTrue);
    });
  });

  group('RuleAcceptance.fromJson', () {
    test('flat answer', () {
      final r = RuleAcceptance.fromJson(const {
        'rule_id': 'r1',
        'accepted': true,
        'accepted_at': '2026-11-21T10:00:00Z',
        'all_accepted': true,
      }, requestedId: 'x');
      expect(r.ruleId, 'r1');
      expect(r.accepted, isTrue);
      expect(r.acceptedAt, DateTime.utc(2026, 11, 21, 10));
      expect(r.allAccepted, isTrue);
      expect(r.rule, isNull);
    });

    test('nested rule and acceptance; the requested id as the last fallback', () {
      final r = RuleAcceptance.fromJson(const {
        'rule': {'id': 'r2', 'title': 'Qoida', 'accepted_at': '2026-11-20T08:00:00Z'},
        'acceptance': {'accepted_at': '2026-11-21T08:00:00Z'},
      }, requestedId: 'r9');
      expect(r.ruleId, 'r2');
      expect(r.accepted, isTrue, reason: 'the rule says accepted');
      expect(r.acceptedAt, DateTime.utc(2026, 11, 21, 8), reason: 'acceptance wins over the rule');
      expect(r.allAccepted, isNull);
      expect(r.rule!.title, 'Qoida');

      final empty = RuleAcceptance.fromJson(const <String, dynamic>{}, requestedId: 'r9');
      expect(empty.ruleId, 'r9');
      expect(empty.accepted, isTrue);
      expect(RuleAcceptance.fromJson(const {'accepted': false}, requestedId: 'r9').accepted, isFalse);
      expect(
        RuleAcceptance.fromJson(const {
          'acceptance': {'rule_id': 'r3'},
        }, requestedId: 'r9').ruleId,
        'r3',
      );
    });
  });

  group('ServiceError: rules', () {
    test('missing rule ids from the detail, the top level or objects', () {
      ApiError err(Map<String, dynamic> data) => ApiError(422, code: 'service_rules_acceptance_required', data: data);
      expect(
        ServiceError.of(
          err({
            'detail': {
              'missing_rule_ids': ['r1', 'r2'],
            },
          }),
        ).missingRuleIds,
        ['r1', 'r2'],
      );
      expect(
        ServiceError.of(
          err({
            'rule_ids': [7],
          }),
        ).missingRuleIds,
        ['7'],
      );
      expect(
        ServiceError.of(
          err({
            'detail': {
              'missing_rules': [
                {'id': 'r1'},
                {'rule_id': 'r2'},
                {'x': 1},
              ],
            },
          }),
        ).missingRuleIds,
        ['r1', 'r2'],
      );
      final none = ServiceError.of(err(const {}));
      expect(none.kind, ServiceErrorKind.rulesRequired);
      expect(none.missingRuleIds, isEmpty);
      expect(ServiceError.of(ApiError(500)).missingRuleIds, isEmpty);
    });
  });

  group('ruleParagraphs', () {
    test('plain text: paragraphs by blank lines, lines kept', () {
      expect(ruleParagraphs('  Birinchi.\n\nIkkinchi\nqator.  \n \n'), ['Birinchi.', 'Ikkinchi\nqator.']);
      expect(ruleParagraphs(''), isEmpty);
      expect(ruleParagraphs('   '), isEmpty);
    });

    test('HTML: blocks, list items, line breaks and entities; scripts dropped', () {
      final out = ruleParagraphs(
        '<h3>Sarlavha</h3><p>Birinchi &amp; <b>muhim</b>.<br>Yangi qator</p>'
        '<ul><li>Bir</li><li>Ikki &#39;belgi&#39;</li></ul>'
        '<script>alert(1)</script><style>p{}</style>'
        '<p><a href="https://example.uz">Havola</a> &laquo;iqtibos&raquo;&nbsp;oxiri &#x41;</p>',
      );
      expect(out, [
        'Sarlavha',
        'Birinchi & muhim.\nYangi qator',
        '• Bir',
        "• Ikki 'belgi'",
        'Havola «iqtibos» oxiri A',
      ]);
      expect(out.join(), isNot(contains('alert')));
    });
  });

  group('ServiceGlyphKeys', () {
    test('slug: prefix and hash dropped; separators', () {
      expect(ServiceGlyphKeys.ofSlug("cat-bank-kredit-va-sug'urta-fd4e0e04dd"), 'bank_kredit_va_sug_urta');
      expect(ServiceGlyphKeys.ofSlug('uy-joy-va-kochmas-mulk'), 'uy_joy_va_kochmas_mulk');
      expect(ServiceGlyphKeys.of(slug: 'cat-oila-nikoh-va-ajrashish-812e4cbf94'), 'oila_nikoh_va_ajrashish');
    });

    test('a Cyrillic or Latin category title gives the same key as its slug', () {
      expect(ServiceGlyphKeys.of(title: 'Банк, кредит ва суғурта'), 'bank_kredit_va_sug_urta');
      expect(ServiceGlyphKeys.of(title: 'Уй-жой ва кўчмас мулк'), 'uy_joy_va_kochmas_mulk');
      expect(ServiceGlyphKeys.of(title: 'Паспорт, прописка ва миграция'), 'pasport_propiska_va_migrasiya');
      expect(
        ServiceGlyphKeys.of(title: 'Ходимлар ва кадрлар (иш берувчи учун)'),
        'xodimlar_va_kadrlar_ish_beruvchi_uchun',
      );
      expect(ServiceGlyphKeys.of(title: 'Шаън, туҳмат ва шахсий маълумотлар'), 'shan_tuhmat_va_shaxsiy_malumotlar');
      expect(ServiceGlyphKeys.of(title: "Uy-joy va ko'chmas mulk"), 'uy_joy_va_kochmas_mulk');
      expect(ServiceGlyphKeys.of(title: 'Oila va nikoh'), 'oila_nikoh_va_ajrashish', reason: 'an old category');
      expect(ServiceGlyphKeys.of(title: 'Noma\'lum toifa'), isNull);
      expect(ServiceGlyphKeys.of(), isNull);
    });

    test('every known key has its picture', () {
      for (final k in ServiceGlyphKeys.known) {
        expect(File(ServiceGlyphKeys.asset(k)).existsSync(), isTrue, reason: k);
      }
      expect(ServiceGlyphKeys.known, hasLength(33));
    });

    test('tree: a sub-category without its own picture takes the parent\'s', () {
      final tree = [
        CategoryNode.fromJson(const {
          'id': 'c-family',
          'slug': 'cat-oila-nikoh-va-ajrashish-812e4cbf94',
          'title': 'Оила, никоҳ ва ажрашиш',
          'children': [
            {'id': 's-divorce', 'slug': 'ajrashish', 'title': 'Ажрашиш', 'parent_id': 'c-family'},
          ],
        }),
        CategoryNode.fromJson(const {'id': 'c-x', 'slug': 'nomalum', 'title': 'Номаълум'}),
      ];
      final byId = ServiceGlyphKeys.byCategoryId(tree);
      expect(byId['c-family'], 'oila_nikoh_va_ajrashish');
      expect(byId['s-divorce'], 'oila_nikoh_va_ajrashish');
      expect(byId.containsKey('c-x'), isFalse);
      final service = CatalogService.fromJson(const {'id': 's1', 'category_id': 's-divorce'});
      expect(ServiceGlyphKeys.ofService(service, byId), 'oila_nikoh_va_ajrashish');
      final byTitle = CatalogService.fromJson(const {'id': 's2', 'category_title': 'Мерос'});
      expect(ServiceGlyphKeys.ofService(byTitle, byId), 'meros', reason: 'not in the tree: the title');
    });
  });

  group('ServicesOverview', () {
    // Sozlamalari veb-kabinetda yakunlanmagan xizmat — backend yakuniy qiymatni bermagan.
    const unfinished = {'effective_price': 0};
    Map<String, dynamic> item(String id, Map<String, dynamic> extra) => {
      'id': id,
      'title': 'Xizmat $id',
      'is_active': true,
      'status': 'active',
      'effective_price': 250000,
      'is_marketplace_visible': false,
      ...extra,
    };
    ManagedServices data(List<Map<String, dynamic>> items, {bool verified = true}) => ManagedServices.fromJson({
      'profile': {'is_verified': verified, 'verification_status': verified ? 'approved' : 'pending'},
      'items': items,
    });

    test('hidden first with the exact reason and fix; then visible; the paused last', () {
      final d = data([
        item('visible', {'is_marketplace_visible': true}),
        item('paused', {'status': 'paused'}),
        item('setup', unfinished),
        item('rules', {'status': 'rules_pending'}),
        item('inactive', {'status': 'inactive'}),
        item('catalog', {'is_active': false}),
        item('other', {}),
        item('visible-rules', {'is_marketplace_visible': true, 'rules_pending': true}),
      ]);
      final o = ServicesOverview.of(d);
      expect(o.hidden.map((r) => r.item.id), ['setup', 'rules', 'inactive', 'catalog', 'other']);
      expect(o.visible.map((r) => r.item.id), ['visible', 'visible-rules']);
      expect(o.paused.map((r) => r.item.id), ['paused']);
      expect(o.total, 8);
      expect(o.shown, 2);
      ServiceRow row(String id) => [...o.hidden, ...o.visible, ...o.paused].firstWhere((r) => r.item.id == id);
      expect((row('setup').reason, row('setup').fix), (HiddenReason.setupPending, null), reason: 'finished on the web');
      expect((row('rules').reason, row('rules').fix), (HiddenReason.rulesPending, ServiceFix.rules));
      expect((row('inactive').reason, row('inactive').fix), (HiddenReason.inactive, ServiceFix.activate));
      expect((row('catalog').reason, row('catalog').fix), (HiddenReason.catalogOff, null));
      expect((row('other').reason, row('other').fix), (HiddenReason.other, ServiceFix.support));
      expect(row('visible-rules').fix, ServiceFix.rules);
      expect(row('visible').fix, isNull);
      expect(row('paused').reason, isNull);
    });

    test('catalog off wins; an unverified profile: the own reason first, a paused service stays paused', () {
      final o = ServicesOverview.of(
        data([
          item('a', {'is_active': false, ...unfinished}),
          item('b', unfinished),
          item('c', {'status': 'paused'}),
          item('d', {}),
        ], verified: false),
      );
      expect(o.profileVerified, isFalse);
      expect(o.hidden.map((r) => (r.item.id, r.reason)), [
        ('a', HiddenReason.catalogOff),
        ('b', HiddenReason.setupPending),
        ('d', HiddenReason.unverified),
      ]);
      expect(o.hidden.last.fix, isNull, reason: 'one note at the top, not on every card');
      expect(o.paused.single.item.id, 'c');
    });
  });

  group('ServiceRulesController', () {
    (ProviderContainer, CabinetFakeApi) setup(Object? Function(FakeCall c) reply) {
      final api = CabinetFakeApi(reply);
      final container = ProviderContainer.test(
        overrides: [apiClientProvider.overrideWithValue(api)],
        retry: (_, _) => null,
      );
      return (container, api);
    }

    const rules = '/marketplace/service-rules';
    const args = ServiceRulesArgs('s1', focusIds: ['r3']);

    test('reads the service rules; blocking first, then other missing, accepted last', () async {
      final (container, api) = setup(
        (c) => const {
          'items': [
            {'id': 'r0', 'title': 'Qabul qilingan', 'accepted': true},
            {'id': 'r2', 'title': 'B', 'effective_at': '2026-11-02T00:00:00Z'},
            {'id': 'r1', 'title': 'A', 'effective_at': '2026-11-01T00:00:00Z'},
            {'id': 'r3', 'title': 'To\'sqinlik', 'effective_at': '2026-11-05T00:00:00Z'},
          ],
          'all_accepted': false,
        },
      );
      container.listen(serviceRulesProvider(args), (_, _) {});
      final s = await container.read(serviceRulesProvider(args).future);
      expect(api.to(rules).single.query, {'service_id': 's1'});
      expect(s.rules.map((r) => r.id), ['r3', 'r1', 'r2', 'r0']);
      expect(s.missingCount, 3);
      expect(s.done, isFalse);
      expect(s.focus, {'r3'});
    });

    test('accept: device sent, the rule stays in place as accepted; all accepted at the end', () async {
      var allAccepted = false;
      final (container, api) = setup((c) {
        if (c.method == 'GET') {
          return const {
            'items': [
              {'id': 'r1', 'title': 'A'},
              {'id': 'r2', 'title': 'B'},
            ],
          };
        }
        if (c.path == '$rules/r2/accept') allAccepted = true;
        return {'accepted': true, 'all_accepted': allAccepted, 'accepted_at': '2026-11-21T10:00:00Z'};
      });
      const a = ServiceRulesArgs('s1');
      container.listen(serviceRulesProvider(a), (_, _) {});
      await container.read(serviceRulesProvider(a).future);
      final ctrl = container.read(serviceRulesProvider(a).notifier);

      expect(await ctrl.accept('r1'), isTrue);
      var s = container.read(serviceRulesProvider(a)).value!;
      expect(s.rules.map((r) => (r.id, r.accepted)), [('r1', true), ('r2', false)]);
      expect(s.rules.first.acceptedAt, DateTime.utc(2026, 11, 21, 10));
      expect(s.acceptedAny, isTrue);
      expect(s.done, isFalse);
      final body = api.to('$rules/r1/accept').single.body! as Map;
      expect(body.keys, ['device']);
      expect(body['device'], SellerServicesRepository.ruleDevice());
      expect(body['device'], startsWith('Tezkor Himoya '));

      expect(await ctrl.accept('r2'), isTrue);
      s = container.read(serviceRulesProvider(a)).value!;
      expect(s.done, isTrue);
      expect(s.allAccepted, isTrue);
    });

    test('a failed or refused acceptance is kept per rule; a second tap while busy is ignored', () async {
      var refuse = false;
      final (container, api) = setup((c) {
        if (c.method == 'GET') {
          return const {
            'items': [
              {'id': 'r1', 'title': 'A'},
            ],
          };
        }
        if (refuse) return const {'accepted': false};
        throw ApiError(500);
      });
      container.listen(serviceRulesProvider(args), (_, _) {});
      await container.read(serviceRulesProvider(args).future);
      final ctrl = container.read(serviceRulesProvider(args).notifier);

      final first = ctrl.accept('r1');
      expect(await ctrl.accept('r1'), isFalse, reason: 'already accepting');
      expect(await first, isFalse);
      var s = container.read(serviceRulesProvider(args)).value!;
      expect(s.errors['r1'], isA<ApiError>());
      expect(s.rules.single.accepted, isFalse);
      expect(s.accepting, isEmpty);
      expect(api.to('$rules/r1/accept'), hasLength(1));

      refuse = true;
      expect(await ctrl.accept('r1'), isFalse);
      s = container.read(serviceRulesProvider(args)).value!;
      expect(s.errors['r1'], isA<StateError>(), reason: 'the server did not confirm');
      expect(s.acceptedAny, isFalse);
    });
  });
}
