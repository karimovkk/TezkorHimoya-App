import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_service.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_config.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_seller_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_groups.dart';

Map<String, dynamic> _managedItem({Map<String, dynamic> extra = const {}}) => {
  'id': 's1',
  'title': 'Ajrashish',
  'title_ru': 'Развод',
  'title_uz_latn': 'Ajrashish (nikohni bekor qilish)',
  'slug': 'family-divorce',
  'category_id': 'c1',
  'advokat_required': false,
  'executor_types': ['yurist', 'advokat'],
  'is_active': true,
  'capability_id': 'cap1',
  'status': 'active',
  'effective_price': 280000,
  'experience_note': '7 yillik tajriba',
  'is_marketplace_visible': true,
  ...extra,
};

void main() {
  group('CatalogService', () {
    test('titles by locale and advocate-only', () {
      final s = CatalogService.fromJson({
        'id': 'a',
        'title': 'Jinoyat ishi',
        'title_ru': '',
        'title_uz_latn': 'Jinoyat ishi bo\'yicha himoya.',
        'slug': 'criminal-defense',
        'is_active': false,
        'document_template_id': '',
      });
      expect(s.nameFor('uz'), 'Jinoyat ishi bo\'yicha himoya');
      expect(s.nameFor('ru'), 'Jinoyat ishi', reason: 'empty title_ru falls through');
      expect(s.isActive, isFalse);
      expect(s.advocateOnly, isTrue, reason: 'criminal- slug');
      expect(CatalogService.fromJson({'catalog_code': 'administrative-x'}).advocateOnly, isTrue);
      expect(CatalogService.fromJson({'advokat_required': true}).advocateOnly, isTrue);
      expect(CatalogService.fromJson({'slug': 'family'}).advocateOnly, isFalse);
      expect(CatalogService.fromJson({'categoryId': 'k'}).categoryId, 'k');
    });
  });

  group('ManagedService', () {
    test('reads a managed item', () {
      final m = ManagedService.fromJson(_managedItem());
      expect(m.id, 's1');
      expect(m.status, 'active');
      expect(m.visible, isTrue);
      expect(m.setupDone, isTrue);
      expect(m.rulesPending, isFalse);
      expect(m.experienceNote, '7 yillik tajriba');
      expect(m.service.nameFor('ru'), 'Развод');
    });

    test('setup is not finished until the backend has a final value', () {
      expect(ManagedService.fromJson(_managedItem(extra: {'effective_price': 0})).setupDone, isFalse);
      expect(ManagedService.fromJson(_managedItem(extra: {'effective_price': null})).setupDone, isFalse);
      expect(ManagedService.fromJson(_managedItem(extra: {'effective_price': '150000'})).setupDone, isTrue);
    });

    test('rules pending status becomes paused; unknown -> inactive', () {
      final m = ManagedService.fromJson(
        _managedItem(
          extra: {'status': 'rules_acceptance_required', 'is_marketplace_visible': false, 'marketplace_visible': true},
        ),
      );
      expect(m.status, 'paused');
      expect(m.rulesPending, isTrue);
      expect(m.visible, isTrue);
      expect(ManagedService.fromJson({'id': 'x', 'status': 'archived'}).status, 'inactive');
      expect(ManagedService.fromJson({'id': 'x', 'rules_status': 'pending'}).rulesPending, isTrue);
      expect(ManagedService.fromJson({'id': 'x', 'rules_accepted': false}).rulesPending, isTrue);
    });
  });

  group('ManagedServices', () {
    test('profile verification and hidden reasons', () {
      final data = ManagedServices.fromJson({
        'seller': {'id': 'u1', 'first_name': 'Vali', 'last_name': 'Aliyev'},
        'profile': {
          'user_id': 'u1',
          'seller_type': 'yurist',
          'verification': {'status': 'Pending'},
        },
        'items': [
          _managedItem(),
          _managedItem(
            extra: {
              'id': 's2',
              'status': 'paused',
              'is_marketplace_visible': false,
              'effective_price': 0,
              'is_active': false,
            },
          ),
          {'title': 'no id'},
        ],
      });
      expect(data.items, hasLength(2));
      expect(data.profile.verificationStatus, 'pending');
      expect(data.profile.verified, isFalse);
      expect(data.hiddenReasons(data.items[0]), isEmpty);
      expect(data.hiddenReasons(data.items[1]), [
        HiddenReason.catalogOff,
        HiddenReason.paused,
        HiddenReason.setupPending,
        HiddenReason.unverified,
      ]);
      final next = data.remove('s1').replace(data.items[0]);
      expect(next.items.map((x) => x.id), ['s2', 's1']);
    });

    test('the seller name for the owner mode; ServiceScope', () {
      final d = ManagedServices.fromJson({
        'profile': {'is_verified': true, 'verification_status': 'approved'},
        'seller': {'first_name': 'Jasur', 'last_name': 'Nazarov', 'role': 'advokat'},
        'items': [_managedItem()],
      });
      expect(d.sellerName, 'Jasur Nazarov');
      expect(d.sellerRole, 'advokat');
      expect(d.remove('s1').sellerName, 'Jasur Nazarov', reason: 'kept by copyWith');
      expect(ServiceScope.me.isMe, isTrue);
      const m = ServiceScope.member(orgId: 'o1', memberId: 'u1');
      expect(m.isMe, isFalse);
      expect(m, const ServiceScope.member(orgId: 'o1', memberId: 'u1'));
      expect(m == const ServiceScope.member(orgId: 'o1', memberId: 'u2'), isFalse);
    });
  });

  test('ServiceSellerProfile verified only with both flag and status', () {
    expect(ServiceSellerProfile.fromJson({'is_verified': true, 'verification_status': 'approved'}).verified, isTrue);
    expect(ServiceSellerProfile.fromJson({'is_verified': true, 'verification_status': 'pending'}).verified, isFalse);
  });

  group('ServiceError', () {
    test('advocate only, pending account, forbidden, not found, rules, contact, setup', () {
      expect(
        ServiceError.of(
          ApiError(
            400,
            data: {
              'detail': {
                'advokat_only_services': ['s1'],
              },
            },
          ),
        ).kind,
        ServiceErrorKind.advocateOnly,
      );
      expect(
        ServiceError.of(
          ApiError(
            403,
            data: {
              'detail': {'account_status': 'pending'},
            },
          ),
        ).kind,
        ServiceErrorKind.pendingAccount,
      );
      expect(ServiceError.of(ApiError(403)).kind, ServiceErrorKind.forbidden);
      expect(ServiceError.of(ApiError(404)).kind, ServiceErrorKind.notFound);
      final rules = ServiceError.of(
        ApiError(
          409,
          code: 'service_rules_acceptance_required',
          data: {
            'detail': {
              'missing_rule_ids': ['r1', ' r2 ', ''],
            },
          },
        ),
      );
      expect(rules.kind, ServiceErrorKind.rulesRequired);
      expect(rules.missingRuleIds, ['r1', 'r2']);
      expect(ServiceError.of(ApiError(422, code: 'platform_contact_blocked')).kind, ServiceErrorKind.contact);
      expect(ServiceError.of(ApiError(422, code: 'anything_else')).kind, ServiceErrorKind.setup);
      expect(ServiceError.of(Exception('x')).kind, ServiceErrorKind.other);
    });
  });

  group('ServiceConfig: enabled and executor rules', () {
    test('nested configuration, flat missing ids and the status code', () {
      final c = ServiceConfig.fromJson({
        'configuration': {'enabled': true, 'rules_status': 'pending'},
        'missing_rule_ids': ['r9', 'r9'],
      }, serviceId: 'svc');
      expect(c.serviceId, 'svc');
      expect(c.enabled, isTrue);
      expect(c.rulesPending, isTrue);
      expect(c.missingRuleIds, ['r9']);
      final ok = ServiceConfig.fromJson({'service_id': 'own', 'enabled': false, 'rules_accepted': true});
      expect((ok.serviceId, ok.enabled, ok.rulesPending), ('own', false, false));
      expect(ServiceConfig.fromJson({'status': 'rules_acceptance_required'}).rulesPending, isTrue);
    });

    test('required executor rules give the missing ids; client rules are ignored', () {
      final c = ServiceConfig.fromJson({
        'required_rules': [
          {'id': 'r1', 'accepted': true},
          {'id': 'r2', 'accepted': false},
        ],
      });
      expect(c.rulesPending, isTrue);
      expect(c.missingRuleIds, ['r2']);
      final client = ServiceConfig.fromJson({
        'required_rules': [
          {'id': 'c1', 'accepted': false, 'audience': 'client'},
        ],
      });
      expect(client.rulesPending, isFalse);
    });
  });

  test('search: every word, apostrophes and spaces normalised, an empty query matches', () {
    expect(matchesQuery("Ajrashish bo'yicha maslahat", 'bo‘yicha  ajrash'), isTrue);
    expect(matchesQuery('Meros', 'ajrashish'), isFalse);
    expect(matchesQuery('Meros', '   '), isTrue);
    expect(searchKey('  O`ZBEK   tili '), "o'zbek tili");
  });
}
