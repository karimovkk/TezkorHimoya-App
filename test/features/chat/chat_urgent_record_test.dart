import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/chat/data/models/chat_urgent_record.dart';

void main() {
  group('ChatUrgentRecord.fromJson', () {
    test('reads a GET /urgent-advokat/requests/{id} record (top level + payload)', () {
      final r = ChatUrgentRecord.fromJson({
        'id': '77ada6f5-1c2d-4e5f-8a9b-0c1d2e3f4a5b',
        'status': 'in_progress',
        'service_kind': 'second_opinion_group',
        'title': 'Ikkinchi fikr — advokatlar guruhi',
        'created_at': '2026-09-28T09:15:00Z',
        'client': {'id': 'c-1', 'name': 'Aziz Karimov', 'phone': null},
        'operator': {'user_id': 'op-1', 'name': 'Tezkor Himoya Superadmin'},
        'claimed_by': {'id': 'op-1', 'name': 'Tezkor Himoya Superadmin'},
        'assigned_lawyer': null,
        'group_lawyers': [
          {'id': 'l-1', 'name': 'Advokat 1'},
          {'id': 'l-2', 'name': 'Advokat 2'},
        ],
        'lifecycle': {
          'next_statuses': ['meeting_active', 'completed', 'cancelled'],
          'active_statuses': ['open_pool', 'claimed', 'scheduled', 'in_progress', 'meeting_active'],
          'final_statuses': ['cancelled', 'completed', 'expired'],
        },
        'rating': {'deadline_at': null, 'available': false, 'submitted': false, 'value': null},
        'can_manage': false,
        'can_view': true,
        'payload': {
          'work_id': 'LGT-20260928-C3A5DD71',
          'secure_chat_room_id': 'f43fa109-aaaa-bbbb-cccc-111122223333',
          'group_lawyer_user_ids': ['l-1', 'l-2'],
          'status_history': [
            {'from': 'open_pool', 'to': 'claimed', 'changed_by_user_id': 'op-1', 'changed_at': '2026-09-28T09:20:00Z'},
          ],
        },
      });
      expect(r.id, '77ada6f5-1c2d-4e5f-8a9b-0c1d2e3f4a5b');
      expect(r.workId, 'LGT-20260928-C3A5DD71');
      expect(r.serviceKind, 'second_opinion_group');
      expect(r.serviceTitle, 'Ikkinchi fikr — advokatlar guruhi');
      expect(r.roomId, 'f43fa109-aaaa-bbbb-cccc-111122223333');
      expect(r.finalStatuses, ['cancelled', 'completed', 'expired']);
      expect(r.createdAt, DateTime.utc(2026, 9, 28, 9, 15));
      expect(r.clientUserId, 'c-1');
      expect(r.operatorUserId, 'op-1');
      expect(r.claimedByUserId, 'op-1');
      expect(r.assignedLawyerUserId, '');
      expect(r.groupLawyerUserIds, ['l-1', 'l-2']);
      // Operator ham, olgan ham bir odam: mijoz + operator + 2 advokat.
      expect(r.participantCount, 4);
      expect(r.isFinished, isFalse);
      expect(r.ratingOpen, isFalse);
    });

    test('falls back to flat keys: record_id, service_title, room_id, *_user_id, flat rating', () {
      final r = ChatUrgentRecord.fromJson({
        'record_id': 'u-9',
        'status': 'completed',
        'service_title': 'Chat orqali konsultatsiya',
        'room_id': 'r-9',
        'client_user_id': 'c-9',
        'assigned_lawyer_user_id': 'l-9',
        'rating_available': true,
        'rating_submitted': false,
        'payload': {
          'lawyer_user_ids': ['l-9'],
        },
      });
      expect(r.id, 'u-9');
      expect(r.serviceTitle, 'Chat orqali konsultatsiya');
      expect(r.roomId, 'r-9');
      expect(r.clientUserId, 'c-9');
      expect(r.assignedLawyerUserId, 'l-9');
      expect(r.groupLawyerUserIds, ['l-9']);
      expect(r.participantCount, 2);
      // `lifecycle` yo'q — `completed` tugagan hisoblanadi.
      expect(r.isFinished, isTrue);
      expect(r.ratingOpen, isTrue);
    });

    test('payload values are used when the top level is null; group ids come from people', () {
      final r = ChatUrgentRecord.fromJson({
        'id': null,
        'status': null,
        'group_lawyers': [
          {'user_id': 'l-3'},
          {'name': 'id yo‘q'},
        ],
        'rating': {'available': true, 'submitted': true},
        'payload': {'id': 'u-3', 'status': 'expired', 'secure_chat_room_id': 'r-3'},
      });
      expect(r.id, 'u-3');
      expect(r.status, 'expired');
      expect(r.roomId, 'r-3');
      expect(r.groupLawyerUserIds, ['l-3']);
      // `expired` faqat `lifecycle` bilan yakuniy; usiz faqat `completed`.
      expect(r.isFinished, isFalse);
      expect(r.ratingOpen, isFalse);
    });

    test('final statuses decide when the lifecycle is present', () {
      final r = ChatUrgentRecord.fromJson({
        'id': 'u',
        'status': 'expired',
        'lifecycle': {
          'final_statuses': ['cancelled', 'completed', 'expired'],
        },
      });
      expect(r.isFinished, isTrue);
      expect(const ChatUrgentRecord(id: 'x').isFinished, isFalse);
    });
  });

  group('ChatUrgentRecord.pick / byRoom', () {
    ChatUrgentRecord rec(String id, String status, String at, {String room = 'r1'}) =>
        ChatUrgentRecord.fromJson({'id': id, 'status': status, 'created_at': at, 'secure_chat_room_id': room});

    test('a live record wins over a finished one, then the newest', () {
      final done = rec('a', 'completed', '2026-11-12T10:00:00Z');
      final cancelled = rec('b', 'cancelled', '2026-11-12T11:00:00Z');
      final live = rec('c', 'in_progress', '2026-11-10T10:00:00Z');
      final newer = rec('d', 'claimed', '2026-11-11T10:00:00Z');
      expect(ChatUrgentRecord.pick(null, done).id, 'a');
      expect(ChatUrgentRecord.pick(done, live).id, 'c');
      expect(ChatUrgentRecord.pick(live, cancelled).id, 'c');
      expect(ChatUrgentRecord.pick(live, newer).id, 'd');
      expect(ChatUrgentRecord.pick(newer, live).id, 'd');
      // Vaqti noma'lum bo'lsa birinchisi qoladi (web `Date.parse` NaN).
      expect(ChatUrgentRecord.pick(rec('e', 'claimed', ''), newer).id, 'e');
    });

    test('byRoom keys records by room and drops roomless ones', () {
      final map = ChatUrgentRecord.byRoom([
        rec('a', 'completed', '2026-11-12T10:00:00Z'),
        rec('c', 'in_progress', '2026-11-10T10:00:00Z'),
        rec('x', 'claimed', '2026-11-10T10:00:00Z', room: ''),
        rec('y', 'claimed', '2026-11-10T10:00:00Z', room: 'r2'),
      ]);
      expect(map.keys, unorderedEquals(['r1', 'r2']));
      expect(map['r1']!.id, 'c');
      expect(map['r2']!.id, 'y');
    });
  });
}
