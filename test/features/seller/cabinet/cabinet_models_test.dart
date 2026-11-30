import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_actions.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_data.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_profile.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_stats.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_progress.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/onboarding_step.dart';

void main() {
  group('CabinetData', () {
    test('pending seller: limited, missing actions follow limited_access', () {
      final c = CabinetData.fromJson({
        'account_status': 'pending',
        'role': 'advokat',
        'limited_access': true,
        'limited_reason': 'seller_pending_approval',
        'available_actions': {'calls': true},
        'profile': {
          'lawyer_name': 'Aliyev Vali',
          'region': 'tashkent',
          'seller_type': 'advokat',
          'verification_status': 'pending',
          'is_verified': false,
          'license_number': 'AB-123',
        },
        'verification': 'pending',
        'stats': {'workload': {}, 'finance': {}, 'performance': {}},
        'new_orders': [],
      });
      expect(c.limitedAccess, isTrue);
      expect(c.limitedReason, 'seller_pending_approval');
      expect(c.actions.acceptOrders, isFalse);
      expect(c.actions.secureChat, isFalse);
      expect(c.actions.calls, isTrue);
      expect(c.sellerType, 'advokat', reason: 'profile.seller_type fallback');
      expect(c.verificationStatus, 'pending');
      expect(c.verified, isFalse);
      expect(c.statusKey, 'pending');
      expect(c.profile.name, 'Aliyev Vali');
      expect(c.profile.licenseNumber, 'AB-123');
    });

    test('verification object and profile fallbacks; a marketplace order not ready yet is dropped', () {
      final c = CabinetData.fromJson({
        'account_status': 'active',
        'seller_type': 'yurist',
        'limited_access': false,
        'verification': {'verification_status': 'approved', 'verified': true},
        'profile': {'name': 'Karimova Dilnoza', 'reviews_count': 7, 'rating': 4.8, 'total_cases': 12},
        'new_orders': {
          'orders': [
            {
              'id': 'o1',
              'status': 'new',
              'service': {'name': 'Ajrashish bo\'yicha maslahat.'},
              'details': {'question': '  Ajrashmoqchiman ', 'region': 'samarkand'},
              'acceptance_deadline_at': '2026-11-13 12:30:00',
            },
            {'id': 'o2', 'status': 'pending_payment', 'source': 'marketplace'},
            {
              'id': 'o3',
              'status': 'offered',
              'title': '_Shartnoma.docx',
              'details': {'budget': '300 000 – 500 000', 'marketplace': true},
              'confirmation_deadline_at': '2026-11-13T10:00:00Z',
            },
          ],
        },
      });
      expect(c.actions.acceptOrders, isTrue, reason: 'missing key => !limited');
      expect(c.verified, isTrue);
      expect(c.statusKey, 'approved');
      expect(c.profile.name, 'Karimova Dilnoza');
      expect(c.profile.reviews, 7);
      expect(c.newOrders.map((o) => o.id), ['o1', 'o3']);
      final sorted = c.waitingOrders.map((o) => o.id).toList();
      expect(sorted, ['o3', 'o1'], reason: 'nearest deadline first');
    });

    test('verification falls back to profile fields', () {
      final c = CabinetData.fromJson({
        'profile': {'verification_status': 'rejected', 'is_verified': false},
      });
      expect(c.verificationStatus, 'rejected');
      expect(c.statusKey, 'rejected');
      expect(c.newOrders, isEmpty);
    });
  });

  test('CabinetActions.blocked lists closed actions', () {
    final a = CabinetActions.fromJson({'accept_orders': false, 'secure_chat': 1, 'calls': 'false'}, limited: false);
    expect(a.blocked, ['accept_orders', 'calls']);
  });

  test('CabinetProfile reads user.name and full_name fallbacks', () {
    expect(
      CabinetProfile.fromJson({
        'user': {'name': 'U'},
      }).name,
      'U',
    );
    expect(CabinetProfile.fromJson({'full_name': 'F'}).name, 'F');
    expect(CabinetProfile.fromJson({'reviews': '3'}).reviews, 3);
  });

  group('CabinetStats', () {
    test('missing keys count as 0; only the workload decides "all zero"', () {
      final s = CabinetStats.fromJson({
        'workload': {'active_cases': 3, 'unread_messages': '2'},
        'performance': {'response_rate': 0.92, 'avg_response_minutes': 18, 'rating': 4.6},
      });
      expect(s.count('active_cases'), 3);
      expect(s.count('unread_messages'), 2);
      expect(s.count('courts_today'), 0);
      expect(s.responseRatePercent, 92);
      expect(s.acceptanceRatePercent, isNull);
      expect(s.avgResponseMinutes, 18);
      expect(s.countersZero, isFalse);
      expect(
        CabinetStats.fromJson({
          'workload': {'active_cases': 0},
        }).countersZero,
        isTrue,
      );
    });

    test('percent given as 0..100', () {
      final s = CabinetStats.fromJson({
        'performance': {'response_rate': 85, 'acceptance_rate': 0.5},
      });
      expect(s.responseRatePercent, 85);
      expect(s.acceptanceRatePercent, 50);
    });
  });

  test('CabinetOrder title/service fallbacks', () {
    final o = CabinetOrder.fromJson({
      'id': 'x',
      'service_title': 'Meros',
      'details': {'title': 'Meros ishi', 'region': 'bukhara'},
      'createdAt': 1763020800,
    });
    expect(o.title, 'Meros ishi');
    expect(o.serviceName, 'Meros');
    expect(o.region, 'bukhara');
    expect(o.createdAt, isNotNull);
    expect(o.source, '');
  });

  // 2026-11-21 (MOBILE §8, PART2 "Orders"): har `new_orders[]` qatorida tepada
  // `acceptance_deadline_at` va `seller_response_minutes` (int, standart 30).
  test('CabinetOrder: top-level seller_response_minutes first, then details; 1..1440', () {
    final top = CabinetOrder.fromJson({
      'id': 'n1',
      'acceptance_deadline_at': '2026-11-21T10:30:00Z',
      'seller_response_minutes': 45,
      'details': {'seller_response_minutes': 30, 'acceptance_deadline_at': '2026-11-21T11:00:00Z'},
    });
    expect(top.responseMinutes, 45, reason: 'tepadagisi avval');
    expect(top.deadlineAt, DateTime.utc(2026, 11, 21, 10, 30));
    expect(
      CabinetOrder.fromJson({
        'id': 'n2',
        'details': {'seller_response_minutes': '20'},
      }).responseMinutes,
      20,
      reason: 'eski shakl — details',
    );
    expect(
      CabinetOrder.fromJson({
        'id': 'n3',
        'seller_response_minutes': 0,
        'details': {'seller_response_minutes': 25},
      }).responseMinutes,
      25,
      reason: 'tepadagisi yaroqsiz — details',
    );
    expect(CabinetOrder.fromJson({'id': 'n4', 'seller_response_minutes': 1441}).responseMinutes, isNull);
    expect(CabinetOrder.fromJson({'id': 'n5'}).responseMinutes, isNull);
  });

  group('OnboardingProgress', () {
    test('counts from the server, required defaults to true', () {
      final p = OnboardingProgress.fromJson({
        'status': 'in_progress',
        'completed_count': 2,
        'total_count': 5,
        'steps': [
          {'key': 'profile', 'title': 'Profil', 'completed': true},
          {'key': 'identity', 'title': 'Identifikatsiya', 'required': false, 'completed': false},
          {'key': 'documents', 'title': 'Hujjatlar', 'required': true, 'completed': true},
          {'key': 'services', 'title': 'Xizmatlar'},
          {'key': 'pricing', 'title': 'Sozlamalar'},
        ],
      });
      expect(p.status, 'in_progress');
      expect(p.steps, hasLength(5));
      expect(p.steps[1].required, isFalse);
      expect(p.steps[3].required, isTrue);
      expect(p.steps[3].completed, isFalse);
      expect(p.percent, 40);
      expect(p.done, isFalse);
    });

    test('counts derived from steps when the server omits them', () {
      final p = OnboardingProgress.fromJson({
        'steps': [
          {'key': 'profile', 'completed': true},
          {'key': 'documents', 'completed': true},
        ],
      });
      expect(p.completedCount, 2);
      expect(p.totalCount, 2);
      expect(p.done, isTrue);
      expect(p.percent, 100);
    });

    test('empty answer', () {
      final p = OnboardingProgress.fromJson({});
      expect(p.steps, isEmpty);
      expect(p.done, isFalse);
      expect(p.percent, 0);
    });
  });

  test('OnboardingStep trims key and title', () {
    final s = OnboardingStep.fromJson({'key': ' documents ', 'title': ' Hujjatlar ', 'completed': 'true'});
    expect(s.key, 'documents');
    expect(s.title, 'Hujjatlar');
    expect(s.completed, isTrue);
  });

  group('OnboardingProgress review fields (2026-11-23)', () {
    test('review_status "submitted" becomes the status; none keeps the old status', () {
      final sent = OnboardingProgress.fromJson({
        'status': 'pending',
        'review_status': 'submitted',
        'review_submission_id': 'rs-1',
        'verification_status': 'PENDING',
        'steps': const [],
      });
      expect(sent.status, 'submitted');
      expect(sent.submitted, isTrue);
      expect(sent.reviewSubmissionId, 'rs-1');
      expect(sent.verificationStatus, 'pending');

      final notYet = OnboardingProgress.fromJson({'status': 'in_progress', 'review_status': 'none'});
      expect(notYet.status, 'in_progress');
      expect(notYet.submitted, isFalse);

      final old = OnboardingProgress.fromJson({'status': 'pending'});
      expect(old.reviewStatus, isEmpty);
      expect(old.submitted, isFalse);
    });
  });
}
