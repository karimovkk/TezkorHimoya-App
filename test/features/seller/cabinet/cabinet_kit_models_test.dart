import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_case.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_data.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/cabinet_order.dart';

/// Kabinet javobining 2026-11-20 da o'qila boshlagan maydonlari (web
/// `dash.ts`): `active_cases[]`, `new_orders[]` va `isCabinetEmpty`.
void main() {
  group('CabinetOrder', () {
    test('work id, contact flag and area with fallbacks', () {
      final o = CabinetOrder.fromJson(const {
        'id': 'o1',
        'work_id': 'MP-20261120-0533',
        'status': 'sent_to_seller',
        'contact_unlocked': true,
        'service': {'name': 'Maslahat', 'category': 'labor'},
      });
      expect(o.workId, 'MP-20261120-0533');
      expect(o.contactUnlocked, isTrue);
      expect(o.area, 'labor');

      final bare = CabinetOrder.fromJson(const {
        'id': 'o2',
        'details': {'area': 'family'},
      });
      expect(bare.contactUnlocked, isFalse);
      expect(bare.area, 'family');
      expect(
        CabinetOrder.fromJson(const {
          'area': 'criminal',
          'details': {'area': 'family'},
        }).area,
        'criminal',
      );
    });

    test('the answer deadline keeps its backend order: acceptance → details → confirmation', () {
      DateTime? d(Map<String, dynamic> j) => CabinetOrder.fromJson(j).deadlineAt;
      expect(
        d(const {
          'acceptance_deadline_at': '2026-11-20T10:00:00Z',
          'details': {'acceptance_deadline_at': '2026-11-20T11:00:00Z'},
          'confirmation_deadline_at': '2026-11-20T12:00:00Z',
        }),
        DateTime.utc(2026, 11, 20, 10),
      );
      expect(
        d(const {
          'details': {'acceptance_deadline_at': '2026-11-20T11:00:00Z'},
          'confirmation_deadline_at': '2026-11-20T12:00:00Z',
        }),
        DateTime.utc(2026, 11, 20, 11),
      );
      expect(d(const {'confirmation_deadline_at': '2026-11-20T12:00:00Z'}), DateTime.utc(2026, 11, 20, 12));
      expect(d(const {}), isNull);
    });
  });

  group('CabinetCase', () {
    test('fields, title fallback and client name', () {
      final c = CabinetCase.fromJson(const {
        'id': 'k1',
        'case_number': 'CASE-2026-0421',
        'case_type': 'Ijara nizosi',
        'stage': 'Apellyatsiya',
        'status': 'Court',
        'next_action': 'Shikoyat yuborish',
        'deadline_at': '2026-11-25T09:30:00Z',
        'client': {'name': 'Shoira Mirzayeva'},
      });
      expect(c.caseNumber, 'CASE-2026-0421');
      expect(c.title, 'Ijara nizosi');
      expect(c.stage, 'Apellyatsiya');
      expect(c.status, 'court');
      expect(c.nextAction, 'Shikoyat yuborish');
      expect(c.deadlineAt, DateTime.utc(2026, 11, 25, 9, 30));
      expect(c.deadlineDateOnly, isFalse);
      expect(c.clientName, 'Shoira Mirzayeva');
      expect(CabinetCase.fromJson(const {'title': 'A', 'case_type': 'B', 'client_name': 'Ali'}).title, 'A');
      expect(CabinetCase.fromJson(const {'client_name': 'Ali'}).clientName, 'Ali');
    });

    test('overdue: a date-only deadline lasts until the end of that day; closed cases never', () {
      final timed = CabinetCase.fromJson(const {'deadline_at': '2026-11-20T10:00:00Z', 'status': 'active'});
      expect(timed.overdueAt(DateTime.utc(2026, 11, 20, 9, 59)), isFalse);
      expect(timed.overdueAt(DateTime.utc(2026, 11, 20, 10)), isTrue);

      final day = CabinetCase.fromJson(const {'deadline_at': '2026-11-20', 'status': 'court'});
      expect(day.deadlineDateOnly, isTrue);
      final start = day.deadlineAt!;
      expect(day.overdueAt(start.add(const Duration(hours: 23, minutes: 59))), isFalse);
      expect(day.overdueAt(start.add(const Duration(days: 1))), isTrue);

      final closed = CabinetCase.fromJson(const {'deadline_at': '2026-11-01T10:00:00Z', 'status': 'archived'});
      expect(closed.closed, isTrue);
      expect(closed.overdueAt(DateTime.utc(2026, 11, 20)), isFalse);
      expect(CabinetCase.fromJson(const {'status': 'active'}).overdueAt(DateTime.utc(2030)), isFalse);
    });
  });

  group('CabinetData', () {
    Map<String, dynamic> cabinet({
      Map<String, dynamic> workload = const {},
      List<Object> orders = const [],
      Object? cases,
      Object? chats,
    }) => {
      'limited_access': false,
      'stats': {
        'workload': workload,
        'performance': const {'response_rate': 1, 'rating': 5},
      },
      'new_orders': orders,
      'active_cases': ?cases,
      'secure_chats': ?chats,
    };

    test('active cases come as a list or under items|data', () {
      expect(
        CabinetData.fromJson(
          cabinet(
            cases: [
              const {'id': 'k1'},
            ],
          ),
        ).activeCases.single.id,
        'k1',
      );
      expect(
        CabinetData.fromJson(
          cabinet(
            cases: {
              'items': [
                const {'id': 'k2'},
              ],
            },
          ),
        ).activeCases.single.id,
        'k2',
      );
      expect(CabinetData.fromJson(cabinet()).activeCases, isEmpty);
    });

    test('isEmpty follows web isCabinetEmpty', () {
      final fresh = cabinet(workload: const {'active_cases': 0, 'courts_today': '0'});
      expect(CabinetData.fromJson(fresh).isEmpty, isTrue);
      expect(CabinetData.fromJson(cabinet(workload: const {'unread_messages': 2})).isEmpty, isFalse);
      expect(
        CabinetData.fromJson(
          cabinet(
            orders: [
              const {'id': 'o1', 'status': 'new'},
            ],
          ),
        ).isEmpty,
        isFalse,
      );
      expect(
        CabinetData.fromJson(
          cabinet(
            cases: [
              const {'id': 'k1'},
            ],
          ),
        ).isEmpty,
        isFalse,
      );
      expect(
        CabinetData.fromJson(
          cabinet(
            chats: {
              'rooms': [
                const {'id': 'r1'},
              ],
            },
          ),
        ).isEmpty,
        isFalse,
      );
      // Mijoz hali rasmiylashtirmagan marketplace buyurtmasi — hali faoliyat emas.
      expect(
        CabinetData.fromJson(
          cabinet(
            orders: [
              const {'id': 'o1', 'status': 'pending_payment', 'source': 'marketplace'},
            ],
          ),
        ).isEmpty,
        isTrue,
      );
    });
  });
}
