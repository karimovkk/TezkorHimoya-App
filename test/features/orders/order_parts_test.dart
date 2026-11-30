import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_assignment.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_cancellation_review.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_complaint.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_rating.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_result_file.dart';

void main() {
  group('OrderRating', () {
    final now = DateTime.utc(2026, 11, 13, 10);

    test('nested rating window with remaining seconds', () {
      final r = OrderRating.fromJson(
        {
          'rating': {
            'available': true,
            'closed': false,
            'remaining_seconds': 600,
            'deadline_at': '2026-11-13T10:15:00Z',
          },
        },
        {},
        now: now,
      );
      expect(r.canRate, isTrue);
      expect(r.remainingSeconds, 600);
      expect(r.expiresAt, DateTime.utc(2026, 11, 13, 10, 10));
      expect(r.deadlineAt, DateTime.utc(2026, 11, 13, 10, 15));
      expect(r.value, 0);
    });

    test('rating_window fallback, can_rate and given value', () {
      final r = OrderRating.fromJson(
        {
          'rating': 4,
          'rating_window': {'can_rate': true, 'closed': true},
          'rating_comment': 'Yaxshi',
        },
        {},
        now: now,
      );
      expect(r.available, isTrue);
      expect(r.closed, isTrue);
      expect(r.canRate, isFalse);
      expect(r.value, 4);
      expect(r.comment, 'Yaxshi');
      final d = OrderRating.fromJson({}, {
        'rating': {'value': 2},
        'rating_deadline_at': '2026-11-13T10:20:00Z',
      }, now: now);
      expect(d.value, 2);
      expect(d.expiresAt, DateTime.utc(2026, 11, 13, 10, 20));
    });
  });

  test('OrderComplaint flags and fallbacks', () {
    final c = OrderComplaint.fromJson({
      'complaint': {'can_complain': true, 'submitted': false, 'url': '/marketplace/me/orders/o/complaint'},
      'complaint_deadline_at': '2026-11-13T10:15:00Z',
    }, {});
    expect(c.available, isTrue);
    expect(c.submitted, isFalse);
    expect(c.url, '/marketplace/me/orders/o/complaint');
    expect(c.deadlineAt, DateTime.utc(2026, 11, 13, 10, 15));
    final s = OrderComplaint.fromJson({'complaint': 'Submitted', 'can_complain': false}, {});
    expect(s.available, isFalse);
    expect(s.status, 'submitted');
    expect(OrderComplaint.filedStatuses.contains(s.status), isTrue);
    final r = OrderComplaint.fromJson({}, {
      'complaint': {'status': 'resolved', 'action': 'valid_rework', 'rework_required': true, 'rework_iteration': '2'},
    });
    expect(r.resolution, 'valid_rework');
    expect(r.reworkRequired, isTrue);
    expect(r.reworkIteration, 2);
  });

  test('OrderAssignment and OrderAdvance', () {
    expect(OrderAssignment.tryParse({}, {}), isNull);
    final a = OrderAssignment.tryParse(
      {'acceptance_deadline_at': '2026-11-13T10:30:00Z', 'seller_response_minutes': 30},
      {'assignment_status': 'waiting_seller_response', 'assignment_mode': 'auto'},
    )!;
    expect(a.status, 'waiting_seller_response');
    expect(a.mode, 'auto');
    expect(a.responseMinutes, 30);
  });

  test('OrderCancellationReview: nested review and resolution', () {
    final r = OrderCancellationReview.fromJson({
      'review': {
        'id': 'cr-1',
        'status': 'Resolved',
        'reason': 'Mijoz hujjat bermayapti',
        'resolution': {'action': 'new_price', 'client_visible_reason': 'Shartlar kelishildi'},
        'requester': {'role': 'seller'},
        'order': {'id': 'ord-1', 'secure_chat_room_id': 'room-1'},
        'created_at': '2026-11-11T09:00:00Z',
      },
      'group_chat_room_id': 'grp-1',
    });
    expect(r.id, 'cr-1');
    expect(r.orderId, 'ord-1');
    expect(r.status, 'resolved');
    // Backend so'zi ilovada neytral: shartlar yangilandi.
    expect(r.action, 'new_terms');
    expect(r.clientVisibleReason, 'Shartlar kelishildi');
    expect(r.requesterRole, 'seller');
    expect(r.groupChatRoomId, 'grp-1');
    expect(r.serviceChatRoomId, 'room-1');
    expect(r.isResolved, isTrue);
    final open = OrderCancellationReview.fromJson({
      'id': 'cr-2',
      'status': 'open',
      'requester_role': 'client',
      'resolution': 'cancel',
    });
    expect(open.action, 'cancel');
    expect(open.requesterRole, 'client');
    expect(
      OrderCancellationReview.fromJson({
        'id': 'cr-9',
        'resolution': {'action': 'refund'},
      }).action,
      'cancel',
    );
    final pending = OrderCancellationReview.fromJson({'id': 'cr-3', 'status': 'open'});
    expect(pending.isResolved, isFalse);
    expect(pending.discussionRoomId, '');
    expect(pending.discussionRoomFor('room-1'), '');
  });

  test('OrderCancellationReview: the separate discussion room, never the service chat', () {
    // cancellation_chat (ichma-ich `chat` ham), yopilgan — faqat tarix.
    final closed = OrderCancellationReview.fromJson({
      'review': {
        'id': 'cr-1',
        'status': 'resolved',
        'cancellation_chat': {
          'chat': {'room_id': 'disc-1', 'status': 'closed'},
        },
        'service_chat_room_id': 'room-1',
      },
      'group_chat_room_id': 'grp-1',
    });
    expect(closed.discussionRoomId, 'disc-1');
    expect(closed.discussionReadOnly, isTrue);
    expect(closed.discussionRoomFor('room-1'), 'disc-1');
    expect(closed.discussionClosedFor('disc-1'), isTrue);

    // `chat.room_id`, keyin `cancellation_chat_room_id`.
    final viaChat = OrderCancellationReview.fromJson({
      'id': 'cr-2',
      'chat': {'room_id': 'disc-2', 'read_only': false},
      'cancellation_chat_room_id': 'disc-x',
    });
    expect(viaChat.discussionRoomId, 'disc-2');
    expect(viaChat.discussionReadOnly, isFalse);
    final legacy = OrderCancellationReview.fromJson({'id': 'cr-3', 'cancellation_chat_room_id': ' disc-3 '});
    expect(legacy.discussionRoomId, 'disc-3');
    expect(legacy.discussionClosedFor('disc-3'), isFalse);

    // Muhokama yo'q: eski group_chat_room_id; buyurtma yoki xizmat chati — yo'q.
    final group = OrderCancellationReview.fromJson({
      'id': 'cr-4',
      'group_chat_room_id': 'grp-4',
      'secure_chat_room_id': 'room-4',
    });
    expect(group.discussionRoomFor('room-9'), 'grp-4');
    expect(group.discussionRoomFor('grp-4'), '');
    expect(group.discussionClosedFor('grp-4'), isFalse);
    final service = OrderCancellationReview.fromJson({
      'id': 'cr-5',
      'cancellation_chat_room_id': 'room-5',
      'secure_chat_room_id': 'room-5',
    });
    expect(service.discussionRoomFor('room-9'), '');
  });

  test('OrderResultFile filters', () {
    final files = OrderResultFile.listFromJson([
      {'file_id': 'f-1', 'file_name': 'a.pdf', 'download_url': '/d/f-1'},
      {'id': 'f-2', 'url': '/d/f-2'},
      {'id': 'f-3'},
    ]);
    expect(files.map((f) => f.fileId), ['f-1', 'f-2']);
  });
}
