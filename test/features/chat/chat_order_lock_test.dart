import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_order_lock.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_order_signal.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_order_lock_provider.dart';

void main() {
  group('ChatOrderSignal', () {
    ChatOrderSignal? parse(Map<String, dynamic> e) => ChatOrderSignal.tryParse(e);
    Map<String, dynamic> notice(Map<String, dynamic> data) => {
      'event': 'notification.created',
      'notification': {'data': data},
    };

    test('order completion: event, nested order, order payload, notification, name rule', () {
      final direct = parse({'event': 'marketplace.order_completed', 'order_id': 'o-1'})!;
      expect(direct.completed, isTrue);
      expect(direct.concerns('o-1', 'r1'), isTrue);
      expect(direct.concerns('o-2', 'r1'), isFalse);

      expect(
        parse({
          'event': 'marketplace.order_completed',
          'data': {
            'order': {'id': 'o-2'},
          },
        })!.orderId,
        'o-2',
      );
      // Yuk — buyurtmaning o'zi.
      expect(
        parse({
          'event': 'marketplace.order_completed',
          'data': {'id': 'o-3', 'status': 'completed', 'work_id': 'W-1'},
        })!.orderId,
        'o-3',
      );
      final fromNotice = parse(notice({'event': 'marketplace_order_completed', 'order_id': 'o-4'}))!;
      expect(fromNotice.completed, isTrue);
      expect(fromNotice.orderId, 'o-4');
      expect(parse({'event': 'marketplace.rework_completed', 'order_id': 'o-5'})!.completed, isTrue);
      // Buyurtma id'sisiz yakun hech qaysi xonaga tegishli emas.
      expect(parse({'event': 'marketplace.order_completed', 'room_id': 'r1'})!.concerns('o-1', 'r1'), isFalse);
    });

    test('updates: settled names and order acceptance re-read the lock', () {
      for (final e in [
        {'event': 'marketplace.full_payment_paid', 'order_id': 'o-1'},
        {
          'event': 'marketplace.order_accepted',
          'data': {'order_id': 'o-1'},
        },
        {
          'event': 'marketplace.purchase_approved',
          'order': {'id': 'o-1'},
        },
        notice({'event': 'marketplace_order_paid', 'order_id': 'o-1'}),
      ]) {
        final s = parse(e);
        expect(s?.kind, ChatOrderSignalKind.update, reason: '$e');
        expect(s!.concerns('o-1', 'r1'), isTrue, reason: '$e');
        expect(s.concerns('o-2', 'r1'), isFalse, reason: '$e');
      }
      // Buyurtma id'si yo'q: xona bo'yicha (chat havolasidan ham).
      final byRoom = parse({'event': 'marketplace.order_paid', 'chat_url': '/secure-chats/r1?x=1'})!;
      expect(byRoom.concerns('o-9', 'r1'), isTrue);
      expect(byRoom.concerns('o-9', 'r2'), isFalse);
    });

    test('closing, extra agreements, reviews and other events are not lock signals', () {
      for (final e in [
        {'event': 'marketplace.refund_completed', 'order_id': 'o-1'},
        {'event': 'marketplace.additional_payment_paid', 'order_id': 'o-1'},
        {'event': 'marketplace.cancellation_review_resolved', 'order_id': 'o-1'},
        {'event': 'marketplace.order_started', 'order_id': 'o-1'},
        {'event': 'marketplace.full_payment_paid'},
        notice({'event': 'payment_paid', 'target_type': 'subscription_plan', 'target_id': 'o-1'}),
        notice({'event': 'payment_paid', 'target_type': 'marketplace_order', 'target_id': 'o-1'}),
        notice({'event': 'order_payment_updated', 'order_id': 'o-1'}),
        notice({'event': 'secure_chat_message', 'order_id': 'o-1'}),
        {'event': 'secure_chat.read_only', 'room_id': 'r1'},
      ]) {
        expect(parse(e), isNull, reason: '$e');
      }
    });
  });

  group('ChatOrderLock', () {
    test('explicit flags on the order win', () {
      final l = ChatOrderLock.fromOrder({
        'id': 'o-1',
        'status': 'completed',
        'chat_read_only': false,
        'calls_allowed': true,
      });
      expect(l.chatReadOnly, isFalse);
      expect(l.callsAllowed, isTrue);
    });

    test('details and chat_state are read when the top level is silent', () {
      final fromDetails = ChatOrderLock.fromOrder({
        'id': 'o-2',
        'status': 'in_progress',
        'details': {'chat_read_only': true, 'calls_allowed': false},
      });
      expect(fromDetails.chatReadOnly, isTrue);
      expect(fromDetails.callsAllowed, isFalse);

      final fromState = ChatOrderLock.fromOrder({
        'id': 'o-3',
        'status': 'in_progress',
        'chat_state': {'read_only': true, 'calls_disabled': true},
      });
      expect(fromState.chatReadOnly, isTrue);
      expect(fromState.callsAllowed, isFalse);
    });

    test('allowed call types decide calls; strings are not flags', () {
      final l = ChatOrderLock.fromOrder({
        'id': 'o-4',
        'status': 'paid',
        'calls_allowed': ['VIDEO'],
        'chat_read_only': 'true',
      });
      expect(l.callsAllowed, isTrue);
      expect(l.chatReadOnly, isFalse);
      final none = ChatOrderLock.fromOrder({'id': 'o-5', 'status': 'paid', 'allowed_call_types': <String>[]});
      expect(none.callsAllowed, isFalse);
    });

    test('without flags the status decides: done locks the chat, stopped stops calls', () {
      final done = ChatOrderLock.fromOrder({'id': 'o', 'status': 'Rated'});
      expect(done.chatReadOnly, isTrue);
      expect(done.callsAllowed, isFalse);
      final stopped = ChatOrderLock.fromOrder({'id': 'o', 'status': 'refund_pending'});
      expect(stopped.chatReadOnly, isFalse);
      expect(stopped.callsAllowed, isFalse);
      final working = ChatOrderLock.fromOrder({'id': 'o', 'status': 'in_progress'});
      expect(working.chatReadOnly, isFalse);
      expect(working.callsAllowed, isTrue);
    });

    test('the order call state (settlement, can_create_call) rides along — web callStateOf', () {
      Map<String, dynamic> order(Map<String, dynamic> extra) => {
        'id': 'o',
        'status': 'in_progress',
        'secure_chat_room_id': 'room-1',
        'can_start_chat': true,
        ...extra,
      };
      expect(ChatOrderLock.fromOrder(order({'payment_status': 'paid'})).callGate, CallGate.ok);
      expect(ChatOrderLock.fromOrder(order({'payment_status': 'pending'})).callGate, CallGate.notYet);
      expect(
        ChatOrderLock.fromOrder(order({'payment_status': 'paid', 'can_create_call': false})).callGate,
        CallGate.unavailable,
      );
      expect(
        ChatOrderLock.fromOrder(order({'status': 'completed', 'payment_status': 'paid'})).callGate,
        CallGate.closed,
      );
      expect(ChatOrderLockController.completedLock.callGate, CallGate.closed);
      expect(const ChatOrderLock(chatReadOnly: false, callsAllowed: true).callGate, isNull);
    });

    test('fromResponse finds the order in {order}, the body itself or items', () {
      expect(
        ChatOrderLock.fromResponse({
          'order': {'id': 'o-1', 'status': 'completed'},
        }, 'o-1')!.chatReadOnly,
        isTrue,
      );
      expect(ChatOrderLock.fromResponse({'order_id': 'o-2', 'status': 'paid'}, 'o-2')!.chatReadOnly, isFalse);
      expect(
        ChatOrderLock.fromResponse({
          'items': [
            {'id': 'x', 'status': 'paid'},
            {'id': 'o-3', 'status': 'closed'},
          ],
        }, 'o-3')!.chatReadOnly,
        isTrue,
      );
      expect(ChatOrderLock.fromResponse({'id': 'other', 'status': 'completed'}, 'o-4'), isNull);
      expect(ChatOrderLock.fromResponse(null, 'o-4'), isNull);
    });
  });
}
