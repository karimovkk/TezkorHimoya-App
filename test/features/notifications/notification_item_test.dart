import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_delivery.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';

void main() {
  group('NotificationItem.fromJson', () {
    test('reads an inbox row: kind is the channel, event lives in data/meta', () {
      final n = NotificationItem.fromJson({
        'id': 'n-1',
        'title': 'Yangi xabar',
        'body': 'Hujjatni yubordim',
        'kind': 'in_app',
        'read': false,
        'data': {'room_id': 'r-1', 'message_id': 'm-5'},
        'meta': '{"event":"secure_chat_message","room_id":"r-1","is_blocked":false}',
        'created_at': '2026-11-12T10:00:00Z',
      });
      expect(n.id, 'n-1');
      expect(n.ids, ['n-1']);
      expect(n.title, 'Yangi xabar');
      expect(n.body, 'Hujjatni yubordim');
      expect(n.kind, 'in_app');
      expect(n.channel, 'in_app');
      expect(n.channels, ['in_app']);
      expect(n.event, 'secure_chat_message');
      expect(n.category, NotificationCategory.chat);
      expect(n.data['room_id'], 'r-1');
      expect(n.data['message_id'], 'm-5');
      expect(n.data['is_blocked'], false);
      expect(n.read, isFalse);
      expect(n.createdAt, DateTime.utc(2026, 11, 12, 10));
    });

    test('fallback keys: type, message, metadata, is_read, status, createdAt', () {
      final n = NotificationItem.fromJson({
        'id': 7,
        'title': "To'lov qabul qilindi",
        'message': '150000 UZS',
        'type': 'tg',
        'metadata': {'event': 'payment_paid', 'payment_id': 'p-1', 'amount': 150000},
        'is_read': true,
        'createdAt': '2026-11-12T09:00:00Z',
      });
      expect(n.id, '7');
      expect(n.body, '150000 UZS');
      expect(n.kind, 'tg');
      // `tg` — kanal, `telegram` ga keltiriladi.
      expect(n.channel, 'telegram');
      expect(n.event, 'payment_paid');
      // Hisob-kitob hodisasi — bu nashrda ko'rsatilmaydigan bo'lim.
      expect(n.category, NotificationCategory.hidden);
      expect(n.read, isTrue);
      expect(n.createdAt, DateTime.utc(2026, 11, 12, 9));
      final byStatus = NotificationItem.fromJson({'id': 'x', 'status': 'READ'});
      expect(byStatus.read, isTrue);
    });

    test('a non-channel kind is the event; explicit channel wins', () {
      final n = NotificationItem.fromJson({
        'id': 'n-2',
        'kind': 'order_assigned',
        'channel_type': 'FCM',
        'data': {'order_id': 'o-1'},
      });
      expect(n.event, 'order_assigned');
      expect(n.channel, 'push');
      expect(n.category, NotificationCategory.orders);
    });

    // MOBILE §7.3 (2026-11-21): 60 s javobsiz 1:1 qo'ng'iroq — `call_missed`
    // `data {call_id, room_id, call_type, caller_user_id, caller_name}`;
    // javob berilmagan uchrashuv — `meeting_in_progress` (kalitlari hujjatlanmagan).
    test('call_missed and meeting_in_progress rows: event from data, event_type or kind; chat section', () {
      final missed = NotificationItem.fromJson({
        'id': 'n-9',
        'kind': 'in_app',
        'title': 'O‘tkazib yuborilgan qo‘ng‘iroq',
        'body': 'Dilnoza Rahimova sizga qo‘ng‘iroq qildi',
        'data': {
          'event': 'call_missed',
          'call_id': 'c-1',
          'room_id': 'r-1',
          'call_type': 'video',
          'caller_user_id': 'u-2',
          'caller_name': 'Dilnoza Rahimova',
        },
        'created_at': '2026-11-21T10:00:00Z',
      });
      expect(missed.event, 'call_missed');
      expect(missed.category, NotificationCategory.chat);
      expect(missed.data['room_id'], 'r-1');
      expect(missed.data['call_id'], 'c-1');
      expect(missed.data['call_type'], 'video');
      expect(missed.data['caller_name'], 'Dilnoza Rahimova');

      final byType = NotificationItem.fromJson({
        'id': 'n-10',
        'event_type': 'call_missed',
        'meta': {'room_id': 'r-2'},
      });
      expect(byType.event, 'call_missed');
      expect(byType.category, NotificationCategory.chat);
      expect(byType.data['room_id'], 'r-2');

      final meeting = NotificationItem.fromJson({
        'id': 'n-11',
        'kind': 'meeting_in_progress',
        'title': 'Uchrashuv davom etmoqda — qo‘shilish',
      });
      expect(meeting.event, 'meeting_in_progress');
      expect(meeting.category, NotificationCategory.chat);
      expect(meeting.data, isEmpty, reason: 'keys only when present (backend question 7)');
    });

    test('data wins over meta on the same key', () {
      final n = NotificationItem.fromJson({
        'id': 'n-3',
        'meta': {'event': 'order_created', 'order_id': 'old'},
        'data': {'order_id': 'new'},
      });
      expect(n.data['order_id'], 'new');
      expect(n.data['event'], 'order_created');
    });
  });

  group('NotificationDelivery.listFrom', () {
    test('a list of per-channel records', () {
      final list = NotificationDelivery.listFrom({
        'deliveries': [
          {'channel': 'telegram', 'status': 'sent'},
          {'channel_type': 'email', 'state': 'Bounced'},
          {'channel': 'push'},
        ],
      });
      expect(list.map((d) => '${d.channel}:${d.status}:${d.tone.name}'), [
        'telegram:sent:delivered',
        'email:bounced:failed',
      ]);
    });

    test('a channel → status map inside JSON meta; flags are skipped', () {
      final list = NotificationDelivery.listFrom({
        'meta': '{"channels":{"telegram":"queued","fcm":{"status":"delivered"},"email":true}}',
      });
      expect(list.map((d) => '${d.channel}:${d.tone.name}'), ['telegram:pending', 'push:delivered']);
    });

    test("the row's own channel and status when nothing else is there", () {
      final list = NotificationDelivery.listFrom({'channel': 'sms', 'status': 'provider_not_configured'});
      expect(list.single.channel, 'sms');
      expect(list.single.tone, DeliveryTone.pending);
      expect(NotificationDelivery.listFrom({'channel': 'sms'}), isEmpty);
      expect(NotificationDelivery.toneOf('weird'), DeliveryTone.unknown);
      expect(NotificationDelivery.normChannel(' In-App '), 'in_app');
      expect(NotificationDelivery.normChannel('mail'), 'email');
    });
  });

  group('categoryOf', () {
    test('event first: exact, calendar, prefix rules', () {
      expect(categoryOf('marketplace_request_approved', [], '', {}), NotificationCategory.orders);
      expect(categoryOf('marketplace_order_new', [], '', {}), NotificationCategory.orders);
      expect(categoryOf('calendar_event_created', [], '', {'type': 'video_meeting'}), NotificationCategory.chat);
      expect(categoryOf('calendar_event_created', [], '', {'type': 'deadline'}), NotificationCategory.system);
      expect(categoryOf('marketplace.cancellation_review_opened', [], '', {}), NotificationCategory.orders);
      expect(categoryOf('subscription_renewed', [], '', {}), NotificationCategory.hidden);
      expect(categoryOf('referral_bonus', [], '', {}), NotificationCategory.hidden);
      expect(categoryOf('marketplace.full_payment_paid', [], '', {}), NotificationCategory.hidden);
      expect(categoryOf('order_payment_updated', [], '', {}), NotificationCategory.hidden);
      expect(categoryOf('identity_verified', [], '', {}), NotificationCategory.system);
      expect(categoryOf('urgent_advokat.group_assigned', [], 'Yangi buyurtma', {}), NotificationCategory.orders);
    });

    test('then channel, explicit category, title words, else system', () {
      expect(categoryOf('', ['secure_chat'], '', {}), NotificationCategory.chat);
      expect(categoryOf('', [], 'Salom', {'category': 'Marketing'}), NotificationCategory.hidden);
      expect(categoryOf('', [], 'To‘lov qabul qilindi', {}), NotificationCategory.hidden);
      expect(categoryOf('', [], 'Ваш заказ принят', {}), NotificationCategory.orders);
      expect(categoryOf('', [], 'Hujjat tayyor', {}), NotificationCategory.documents);
      expect(categoryOf('', [], 'Qo‘ng‘iroq', {}), NotificationCategory.chat);
      expect(categoryOf('', [], 'Xush kelibsiz', {}), NotificationCategory.system);
    });
  });
}
