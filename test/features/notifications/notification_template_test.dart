import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_template.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_text.dart';

NotificationItem item(
  String? event,
  Map<String, dynamic> data, {
  String title = 'Server sarlavhasi',
  String body = '',
}) => NotificationItem.fromJson({
  'id': 'n-1',
  'kind': 'in_app',
  'title': title,
  'body': body,
  'data': {'event': ?event, ...data},
  'created_at': '2026-11-12T10:00:00Z',
});

void main() {
  final uz = lookupAppLocalizations(const Locale('uz'));
  final ru = lookupAppLocalizations(const Locale('ru'));
  final en = lookupAppLocalizations(const Locale('en'));

  group('NotificationTemplateVars.of', () {
    test('settlement-stage statuses read as accepted, operator-closed ones as closed', () {
      expect(notificationStatusOf(' Pending_Payment '), 'accepted');
      expect(notificationStatusOf('paid'), 'accepted');
      expect(notificationStatusOf('refunded'), 'closed');
      expect(notificationStatusOf('in_progress'), 'in_progress');
      expect(NotificationTemplateVars.of({'status': 'waiting_payment'}, '', '').status, 'accepted');
    });

    test('ids, people and the SOS line', () {
      final v = NotificationTemplateVars.of(
        {
          'order_work_id': '',
          'work_id': 'ORD-K1OWV',
          'status': ' in_progress ',
          'caller_name': 'Dilnoza Rahimova',
          'category': 'Yo‘l-transport hodisasi',
          'region': 'Toshkent',
          'title': 'Uchrashuv',
        },
        'T',
        'Matn',
      );
      expect(v.order, 'ORD-K1OWV');
      expect(v.status, 'in_progress');
      expect(v.caller, 'Dilnoza Rahimova');
      expect(v.eventTitle, 'Uchrashuv');
      expect(v.sos, 'Yo‘l-transport hodisasi, Toshkent');
      final bare = NotificationTemplateVars.of({}, 'T', 'Matn');
      expect(bare.order, '');
      expect(bare.caller, 'Matn');
      expect(bare.sos, 'Matn');
      expect(bare.doc, 'Matn');
    });

    // MOBILE §4: javoblarda viloyat — kalit (`samarkand`); xom kalit ko'rsatilmaydi.
    test('the region key becomes its name in the app language; free text stays', () {
      final data = {'category': 'Yo‘l-transport hodisasi', 'region': 'samarkand'};
      expect(NotificationTemplateVars.of(data, 'T', '', l: uz).sos, 'Yo‘l-transport hodisasi, Samarqand');
      expect(NotificationTemplateVars.of(data, 'T', '', l: ru).region, 'Самарканд');
      expect(NotificationTemplateVars.of({'region': 'tashkent'}, 'T', '', l: en).region, 'Tashkent city');
      // Eski matn ham nomga ("Samarqand viloyati" → "Samarqand"); viloyat bo'lmagan matn — o'zicha.
      expect(NotificationTemplateVars.of({'region': 'Samarqand viloyati'}, 'T', '', l: uz).region, 'Samarqand');
      expect(NotificationTemplateVars.of({'region': 'Chilonzor tumani'}, 'T', '', l: uz).region, 'Chilonzor tumani');
      expect(NotificationTemplateVars.of({'region': 'samarkand'}, 'T', '').region, 'samarkand', reason: 'no language');
    });

    test('tidy closes the holes an empty value leaves', () {
      expect(tidyTemplate('Bosqich yakunlandi ().'), 'Bosqich yakunlandi.');
      expect(tidyTemplate('«» bosqichi  uchun'), 'bosqichi uchun');
      expect(tidyTemplate('Ijrochi  buyurtmangizni qabul qildi .'), 'Ijrochi buyurtmangizni qabul qildi.');
    });

    test('humanizeSlug', () {
      expect(humanizeSlug('seller_selection'), 'Seller selection');
      expect(humanizeSlug('service-video_call'), 'Video call');
      expect(humanizeSlug(''), '');
    });
  });

  group('notificationText', () {
    test('order events in every language, without an empty work id', () {
      final n = item('order_status_changed', {'order_work_id': 'ORD-77', 'status': 'result_ready'});
      expect(notificationText(uz, n).title, 'Buyurtma holati yangilandi');
      expect(notificationText(uz, n).body, 'ORD-77 buyurtma holati: Natija tayyor.');
      expect(notificationText(ru, n).body, 'Статус заказа ORD-77: Результат готов.');
      expect(notificationText(en, n).body, 'Order ORD-77 status: Result ready.');

      // Qabul bosqichi so'zi — neytral nom.
      final accepted = item('order_status_changed', {'order_work_id': 'ORD-78', 'status': 'pending_payment'});
      expect(notificationText(en, accepted).body, 'Order ORD-78 status: Accepted.');
    });

    test('statuses: known ones translated, unknown humanized, empty is a dash', () {
      expect(
        notificationText(en, item('order_created', {'status': 'NEW'}, body: 'Ariza')).body,
        'Order for “Ariza” was created. Status: New.',
      );
      expect(notificationText(en, item('order_status_changed', {'status': 'on_hold'})).body, 'Order status: On hold.');
    });

    test('service requests and a new order for the lawyer — neutral texts', () {
      final sent = item('marketplace_purchase_requested', {}, body: 'Mehnat nizosi');
      expect(notificationText(uz, sent), (
        title: "Xizmat so'rovi yuborildi",
        body: "«Mehnat nizosi»: so'rov qabul qilindi.",
      ));
      final approved = item('marketplace_purchase_approved', {}, body: 'Mehnat nizosi');
      expect(notificationText(en, approved).body, '«Mehnat nizosi»: the order is confirmed and the chat is open.');
      final fresh = item('marketplace_order_paid', {}, body: 'Mehnat nizosi');
      expect(notificationText(uz, fresh), (title: 'Yangi buyurtma', body: 'Yangi ish: Mehnat nizosi'));
    });

    test('chat, meetings and title-only templates', () {
      final blocked = item('secure_chat_message', {'room_id': 'r-1', 'is_blocked': true}, body: '+998 90 123 45 67');
      expect(notificationText(en, blocked), (title: 'New message', body: 'The message was sent for moderation.'));
      final plain = item('secure_chat_message', {'room_id': 'r-1'}, body: 'Salom,  ertaga  ko‘rishamiz');
      expect(notificationText(uz, plain).body, 'Salom, ertaga ko‘rishamiz');
      expect(
        notificationText(en, item('meeting_invite', {'caller_name': 'Operator'})).body,
        'Operator invited you to a meeting.',
      );
      final group = item('urgent_advokat.group_assigned', {'record_id': 'u-1'}, body: 'Server matni');
      expect(notificationText(en, group), (title: 'You were picked for a group meeting', body: 'Server matni'));
    });

    test('SOS request: the region name, never the raw key', () {
      final n = item('sos_request', {'category': 'Yo‘l-transport hodisasi', 'region': 'samarkand'});
      expect(notificationText(uz, n).body, 'Yangi SOS so\'rovi: Yo‘l-transport hodisasi, Samarqand.');
      expect(notificationText(ru, n).body, 'Новый SOS-запрос: Yo‘l-transport hodisasi, Самарканд.');
      expect(
        notificationText(en, item('sos_request', {'region': 'tashkent'}, body: 'Boshqa')).body,
        'New SOS request: Boshqa, Tashkent city.',
      );
    });

    // MOBILE §7.3 — `call_missed` (`data {call_id, room_id, call_type,
    // caller_user_id, caller_name}`) va `meeting_in_progress`.
    test('a missed call: the caller and the call type in every language; no name — the server text', () {
      final audio = item(
        'call_missed',
        {
          'room_id': 'r-1',
          'call_id': 'c-1',
          'call_type': 'audio',
          'caller_user_id': 'u-2',
          'caller_name': 'Dilnoza Rahimova',
        },
        title: 'O‘tkazib yuborilgan qo‘ng‘iroq',
        body: 'Server matni',
      );
      expect(notificationText(uz, audio), (
        title: "O'tkazib yuborilgan qo'ng'iroq",
        body: "Dilnoza Rahimova sizga audio qo'ng'iroq qildi.",
      ));
      expect(notificationText(ru, audio), (title: 'Пропущенный звонок', body: 'Аудиозвонок от Dilnoza Rahimova.'));
      final video = item('call_missed', {'call_type': 'VIDEO', 'caller_name': 'Dilnoza Rahimova'});
      expect(notificationText(en, video), (title: 'Missed call', body: 'Video call from Dilnoza Rahimova.'));
      final anon = item('call.missed', {'call_type': 'audio'}, body: 'Sizga qo‘ng‘iroq qilishdi');
      expect(notificationText(en, anon), (title: 'Missed call', body: 'Sizga qo‘ng‘iroq qilishdi'));
    });

    test('a meeting still going on, and an order that went to another lawyer', () {
      final meeting = item('meeting_in_progress', {'room_id': 'r-1', 'call_id': 'c-1'}, body: 'Server matni');
      expect(notificationText(uz, meeting), (title: 'Uchrashuv davom etmoqda', body: "Siz hali qo'shilmagansiz."));
      expect(notificationText(ru, meeting), (title: 'Встреча идёт', body: 'Вы ещё не присоединились.'));
      expect(notificationText(en, meeting), (title: 'Meeting in progress', body: 'You have not joined yet.'));
      for (final event in ['marketplace.assignment_revoked', 'marketplace_assignment_revoked']) {
        final revoked = item(event, {'order_id': 'o-1', 'reason': 'reassigned'}, body: 'Server matni');
        expect(notificationText(uz, revoked), (
          title: "Buyurtma boshqa mutaxassisga o'tdi",
          body: 'Endi bu buyurtmaga javob berish shart emas.',
        ));
        expect(notificationText(en, revoked).title, 'The order went to another specialist');
      }
    });

    test('events without a template and event-less rows keep the server text', () {
      final unknown = item('identity_verified', {}, title: 'Hisob tasdiqlandi', body: 'Ma\'lumotlar tekshirildi');
      expect(notificationText(en, unknown), (title: 'Hisob tasdiqlandi', body: 'Ma\'lumotlar tekshirildi'));
      final admin = item(null, {}, title: 'Yangilik', body: 'Ilova yangilandi');
      expect(notificationText(ru, admin), (title: 'Yangilik', body: 'Ilova yangilandi'));
    });
  });
}
