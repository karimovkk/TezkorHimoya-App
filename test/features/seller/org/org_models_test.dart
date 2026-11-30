import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_lawyer.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_member.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_work_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/organization.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/owner_dashboard.dart';

// Tashkilot modellari (web `backend.ts normOrg/normMember`, `orgOwner.ts`):
// asosiy va zaxira kalitlar, ro'yxat o'ramlari, kiritish tanalari.

void main() {
  group('Organization', () {
    test('fields, ownership and the list wrappers', () {
      final o = Organization.fromJson({
        'id': 'o1',
        'name': ' Adolat ',
        'organization_type': 'advokat_tashkiloti',
        'phone': '+998712001122',
        'inn': '305123456',
        'region': 'tashkent',
        'address': 'Yunusobod',
        'verification_status': 'Verified',
        'owner_user_id': 'u1',
      });
      expect(o.name, 'Adolat');
      expect(o.verified, isTrue);
      expect(o.verificationStatus, 'verified');
      expect(o.ownedBy('u1'), isTrue);
      expect(o.ownedBy('u2'), isFalse);
      expect(Organization.fromJson(const {'id': 'x'}).ownedBy('anyone'), isTrue, reason: 'no owner — listed (web)');
      for (final body in [
        [
          {'id': 'a'},
        ],
        {
          'organizations': [
            {'id': 'a'},
          ],
        },
        {
          'items': [
            {'id': 'a'},
            {'name': 'id siz'},
          ],
        },
        {
          'data': [
            {'id': 'a'},
          ],
        },
      ]) {
        expect(Organization.listFromJson(body).map((o) => o.id), ['a'], reason: '$body');
      }
    });

    test('the create body: type fixed to a law firm, trimmed', () {
      expect(
        const OrganizationInput(name: ' Adolat ', phone: '+998901112233', inn: ' 305 ', region: 'tashkent').toJson(),
        {
          'name': 'Adolat',
          'organization_type': 'advokat_tashkiloti',
          'phone': '+998901112233',
          'inn': '305',
          'region': 'tashkent',
          'address': '',
        },
      );
    });
  });

  group('OrgMember', () {
    test('fields and the list wrappers', () {
      final list = OrgMember.listFromJson({
        'members': [
          {'id': 'm1', 'user_id': 'u1', 'title': 'Advokat', 'status': 'ACTIVE'},
          const <String, dynamic>{},
        ],
      });
      expect(list.single.userId, 'u1');
      expect(list.single.status, 'active');
    });

    test('the add body: user_id; title and role only when given', () {
      expect(const OrgMemberInput(userId: 'u1').toJson(), {'user_id': 'u1'});
      expect(const OrgMemberInput(userId: 'u1', title: ' Katta yurist ', roleId: 'r1').toJson(), {
        'user_id': 'u1',
        'title': 'Katta yurist',
        'role_id': 'r1',
      });
    });
  });

  group('OwnerDashboard', () {
    test('organization, summary, members with the user and membership, three work lists', () {
      final d = OwnerDashboard.fromJson({
        'organization': {'id': 'o1', 'name': 'Adolat', 'owner_user_id': 'u0'},
        'summary': {
          'members_count': 12,
          'verified_members_count': 9,
          'active_orders': 4,
          'active_cases': 3,
          'urgent_requests': 1,
        },
        'members': [
          {
            'user': {'id': 'u1', 'full_name': 'Jasur Nazarov', 'phone': '+998901112233', 'role': 'advokat'},
            'membership': {'title': 'Katta advokat', 'role_id': 'r1', 'status': 'Active'},
            'region': 'tashkent',
            'verification_status': 'Approved',
            'rating': '4.8',
            'reviews_count': 23,
            'specializations': ['oila', ''],
            'workload': {'active_orders': 3, 'active_cases': 2, 'urgent_requests': 1},
          },
          {'user_id': 'u2', 'name': 'Malika', 'seller_type': 'yurist'},
        ],
        'active_orders': [
          {
            'order_id': 'o-1',
            'service': {'title': 'Ajrashish'},
            'lawyer': {'id': 'u1', 'name': 'Jasur'},
          },
          {'title': 'id siz'},
        ],
        'active_cases': [
          {'case_id': 'c-1', 'case_title': 'Mehnat', 'status': 'Active'},
        ],
        'urgent_requests': [
          {
            'request_id': 'r-1',
            'service_type': 'Video',
            'client': {'name': 'Aziz'},
          },
        ],
      }, orgId: 'o1');
      expect((d.orgId, d.orgName, d.ownerUserId), ('o1', 'Adolat', 'u0'));
      expect((d.members, d.verifiedMembers, d.activeOrders, d.activeCases, d.urgentRequests), (12, 9, 4, 3, 1));
      final m = d.memberRows.first;
      expect(m.userId, 'u1');
      expect(m.name, 'Jasur Nazarov');
      expect(m.title, 'Katta advokat');
      expect(m.role, 'r1');
      expect(m.membershipStatus, 'active');
      expect(m.sellerType, 'advokat', reason: 'from the user role');
      expect(m.verified, isTrue);
      expect(m.rating, 4.8);
      expect(m.rated, isTrue);
      expect(m.specializations, ['oila']);
      expect(m.workload.total, 6);
      final m2 = d.memberRows[1];
      expect((m2.userId, m2.name, m2.sellerType, m2.rated), ('u2', 'Malika', 'yurist', false));
      expect(m2.workload.total, 0);
      expect(d.memberOf('u2'), same(m2));
      expect(d.memberOf('zz'), isNull);
      expect(d.orders.single.id, 'o-1', reason: 'a row without an id is dropped');
      expect(d.orders.single.kind, 'order', reason: 'the list kind when the row has none');
      expect(d.orders.single.title, 'Ajrashish');
      expect(d.orders.single.memberName, 'Jasur');
      expect(d.cases.single.kindKey, 'case');
      expect(d.cases.single.status, 'active');
      expect(d.urgent.single.clientName, 'Aziz');
      expect(d.urgent.single.title, 'Video');
    });

    test('the org id falls back to the asked one', () {
      expect(OwnerDashboard.fromJson(const <String, dynamic>{}, orgId: 'o9').orgId, 'o9');
    });
  });

  group('OrgWorkItem and OrgWorkPage', () {
    test('the shown id, the kind key, dates; the page has_more and total fallbacks', () {
      final w = OrgWorkItem.fromJson({
        'id': '1234567890abcdef',
        'type': 'URGENT_request',
        'member_user_id': 'u1',
        'created_at': '2026-11-20T09:00:00Z',
      });
      expect(w.shownId, '12345678');
      expect(w.kindKey, 'urgent');
      expect(w.updatedAt, w.createdAt, reason: 'updated falls back to created');
      expect(OrgWorkItem.fromJson({'id': 'a', 'work_id': 'ISH-1', 'kind': 'document_request'}).shownId, 'ISH-1');
      expect(OrgWorkItem.fromJson({'id': 'a', 'kind': 'document_request'}).kindKey, 'document');
      final page = OrgWorkPage.fromJson({
        'items': [
          {'id': 'a'},
          {'id': 'b'},
        ],
        'total': 5,
      }, offset: 0);
      expect((page.items.length, page.total, page.hasMore), (2, 5, true));
      final last = OrgWorkPage.fromJson({
        'items': [
          {'id': 'e'},
        ],
        'offset': 4,
      }, offset: 4);
      expect((last.total, last.hasMore), (5, false));
      expect(OrgWorkPage.fromJson({'items': <Object>[], 'has_more': true}, offset: 0).hasMore, isTrue);
    });
  });

  test('OrgLawyer: the user id from user_id, user.id or id; the list wrappers', () {
    final list = OrgLawyer.listFromJson({
      'lawyers': [
        {
          'user_id': 'u1',
          'lawyer_name': 'Jasur',
          'phone': '+998901112233',
          'region': 'tashkent',
          'seller_type': 'advokat',
        },
        {
          'user': {'id': 'u2', 'name': 'Malika', 'phone': '+998935554433'},
        },
        {'id': 'u3', 'full_name': 'Sardor'},
        const <String, dynamic>{},
      ],
    });
    expect(list.map((l) => (l.userId, l.name)), [('u1', 'Jasur'), ('u2', 'Malika'), ('u3', 'Sardor')]);
    expect(list[1].phone, '+998935554433');
  });
}
