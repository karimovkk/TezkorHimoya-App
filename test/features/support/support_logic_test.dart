import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/paged.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_message.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_message_cursor.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_meta.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_events.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_text.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_thread.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_ticket_group.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_tickets_paging.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_tickets_state.dart';

SupportTicket _t(Map<String, dynamic> j) => SupportTicket.fromJson({'id': 't', ...j});

void main() {
  group('texts', () {
    test('ticket title: subject, else description/last message clipped, else fallback', () {
      expect(supportTicketTitle(_t({'subject': 'To\'lov'}), 'F'), "To'lov");
      // Umumiy sarlavha — matndan.
      expect(
        supportTicketTitle(_t({'subject': "Support so'rovi", 'description': 'Karta  ishlamayapti'}), 'F'),
        'Karta ishlamayapti',
      );
      expect(supportTicketTitle(_t({'subject': 'support', 'last_message': 'Salom'}), 'F'), 'Salom');
      final long = 'a' * 100;
      final clipped = supportTicketTitle(_t({'description': long}), 'F');
      expect(clipped.length, 70);
      expect(clipped.endsWith('…'), isTrue);
      expect(supportTicketTitle(_t({}), 'F'), 'F');
    });

    test('subject: first sentence, at most 80 characters', () {
      expect(supportSubjectFrom('To\'lov o\'tmayapti. Karta Uzcard.'), "To'lov o'tmayapti.");
      expect(supportSubjectFrom('  Salom   dunyo  '), 'Salom dunyo');
      expect(supportSubjectFrom('Nima bo\'ldi?Hech narsa'), "Nima bo'ldi?Hech narsa");
      final s = supportSubjectFrom('b' * 120);
      expect(s.length, 80);
      expect(s.endsWith('…'), isTrue);
    });

    test('last preview hides a repeat of the title', () {
      final t = _t({'subject': 'Karta ishlamayapti', 'last_message': 'Karta ishlamayapti, yordam bering'});
      expect(supportLastPreview(t, 'Karta ishlamayapti'), '');
      final u = _t({'subject': 'Karta', 'last_message': 'Operator: tekshiryapmiz'});
      expect(supportLastPreview(u, 'Karta'), 'Operator: tekshiryapmiz');
      expect(supportLastPreview(_t({'subject': 'x'}), 'x'), '');
    });

    test('category from text (web supportCategoryFor)', () {
      expect(supportCategoryFromText("Click orqali to'lov o'tmadi"), 'general', reason: 'no billing topics');
      expect(supportCategoryFromText('Advokat javob bermayapti'), 'marketplace');
      expect(supportCategoryFromText('Shartnoma yuklanmadi'), 'documents');
      expect(supportCategoryFromText('Срочно нужен адвокат'), 'marketplace');
      expect(supportCategoryFromText('Tezkor yordam'), 'urgent_advokat');
      expect(supportCategoryFromText('Parolni unutdim'), 'account');
      expect(supportCategoryFromText('Salom'), 'general');
    });

    test('topics per role, server extras and the resolved category', () {
      expect(supportTopicsFor(seller: false, meta: SupportMeta.fallback), supportClientTopics);
      expect(supportTopicsFor(seller: true, meta: SupportMeta.fallback), isNot(contains('marketplace')));
      final meta = SupportMeta.fromJson({
        'categories': ['general', 'payment', 'document', 'refund', 'mediation', 'mediation'],
      });
      expect(supportTopicsFor(seller: false, meta: meta), [
        ...supportClientTopics,
        'mediation',
      ], reason: 'billing hidden');

      final topics = supportTopicsFor(seller: true, meta: SupportMeta.fallback);
      expect(supportResolveCategory(picked: 'account', message: 'tarif', topics: topics), 'account');
      expect(supportResolveCategory(picked: '', message: 'Parolni unutdim', topics: topics), 'account');
      // Advokatga "advokat topish" mavzusi yo'q — umumiy.
      expect(supportResolveCategory(picked: '', message: 'Advokat', topics: topics), 'general');
    });

    test('phone numbers are masked', () {
      expect(supportMaskPhones('Raqamim +998 90 123 45 67, yozing'), 'Raqamim +998 90 *** ** 67, yozing');
      expect(supportMaskPhones('901234567 ga qo\'ng\'iroq'), "+998 90 *** ** 67 ga qo'ng'iroq");
      expect(supportMaskPhones('Buyurtma 2026 yil'), 'Buyurtma 2026 yil');
      // Yashirilgan raqam qayta o'zgarmaydi.
      expect(supportMaskPhones('+998 90 *** ** 67'), '+998 90 *** ** 67');
    });

    test('titles and previews never show a full phone number', () {
      // Umumiy sarlavha — oxirgi (operator) xabaridan, raqam yashirilgan.
      final fromLast = _t({'subject': 'support', 'last_message': 'Operator: 901234567 raqamga yozing'});
      expect(supportTicketTitle(fromLast, 'F'), 'Operator: +998 90 *** ** 67 raqamga yozing');
      expect(
        supportTicketTitle(_t({'subject': 'Raqamim +998 90 123 45 67 bloklandi'}), 'F'),
        'Raqamim +998 90 *** ** 67 bloklandi',
      );
      // Qisqartirishdan oldin yashiriladi: chegaradagi raqam bo'lagi ochiq qolmaydi.
      final edge = supportTicketTitle(_t({'description': '${'a' * 60} 901234567 tugadi'}), 'F');
      expect(edge, isNot(contains('90123')));
      expect(edge.length, lessThanOrEqualTo(70));
      // Oldindan ko'rinish: yashirilgan va sarlavhaning takrori bo'lsa — bo'sh.
      final t = _t({'description': 'Raqam 901234567 ishlamayapti'});
      expect(supportLastPreview(t, supportTicketTitle(t, 'F')), '');
      final u = _t({'subject': 'Karta', 'last_message': 'Sizga 901234567 dan qo\'ng\'iroq qilamiz'});
      expect(supportLastPreview(u, 'Karta'), "Sizga +998 90 *** ** 67 dan qo'ng'iroq qilamiz");
    });
  });

  group('events', () {
    test('direct support events carry the ticket id', () {
      expect(supportEventTicketId({'event': 'support.ticket_message', 'ticket_id': 't-1'}), 't-1');
      expect(
        supportEventTicketId({
          'event': 'support.ticket_closed',
          'ticket': {'id': 't-2'},
        }),
        't-2',
      );
      expect(
        supportEventTicketId({
          'event': 'support.ticket_message',
          'message': {
            'payload': {'ticket_id': 't-3'},
          },
        }),
        't-3',
      );
      expect(supportEventTicketId({'event': 'support.ticket_message'}), isNull);
      expect(supportEventTicketId({'event': 'secure_chat.message_created', 'ticket_id': 't-1'}), isNull);
    });

    test('support events wrapped in notification.created', () {
      expect(
        supportEventTicketId({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'support.ticket_reopened', 'ticket_id': 't-4'},
          },
        }),
        't-4',
      );
      expect(
        supportEventTicketId({
          'event': 'notification.created',
          'kind': 'support.ticket_message',
          'meta': {
            'ticket': {'ticket_id': 't-5'},
          },
        }),
        't-5',
      );
      expect(
        supportEventTicketId({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'payment_paid', 'ticket_id': 't-6'},
          },
        }),
        isNull,
      );
    });
  });

  group('state helpers', () {
    test('tickets are sorted by latest activity; upsert and merge keep paging', () {
      final a = _t({'id': 'a', 'created_at': '2026-11-01T00:00:00Z'});
      final b = _t({'id': 'b', 'created_at': '2026-11-03T00:00:00Z'});
      final c = _t({'id': 'c', 'created_at': '2026-11-02T00:00:00Z', 'last_message_at': '2026-11-05T00:00:00Z'});
      const paging = SupportTicketsPaging(nextOffset: 3, hasMore: true);
      final s = SupportTicketsState(items: [a, b, c], activePage: paging);
      expect(s.items.map((t) => t.id), ['c', 'b', 'a']);

      final closedA = _t({'id': 'a', 'status': 'closed', 'created_at': '2026-11-01T00:00:00Z'});
      final up = s.upsert(closedA);
      expect(up.closed.single.id, 'a');
      expect(up.active.map((t) => t.id), ['c', 'b']);
      // "a" faol guruhdan chiqdi: serverda qatorlar bittaga suriladi, offset ham.
      expect(up.activePage.nextOffset, 2);

      final fresh = _t({'id': 'd', 'created_at': '2026-11-06T00:00:00Z'});
      final merged = s.merge([fresh, b]);
      expect(merged.items.map((t) => t.id), ['d', 'c', 'b', 'a']);
      expect(merged.activePage.nextOffset, 3);
      expect(merged.activePage.hasMore, isTrue);
    });

    test('first pages: groups page separately, the active answer wins a duplicate', () {
      final active = Page<SupportTicket>(
        items: [
          _t({'id': 'x', 'status': 'claimed', 'created_at': '2026-11-02T00:00:00Z'}),
        ],
        total: 1,
      );
      final closed = Page<SupportTicket>(
        items: [
          _t({'id': 'x', 'status': 'closed', 'created_at': '2026-11-02T00:00:00Z'}),
          _t({'id': 'y', 'status': 'resolved', 'created_at': '2026-11-01T00:00:00Z'}),
        ],
        total: 5,
      );
      final s = SupportTicketsState.firstPages(active, closed);
      expect(s.items.map((t) => t.id), ['x', 'y']);
      expect(s.active.single.status, 'claimed');
      expect(s.activePage.hasMore, isFalse);
      expect(s.closedPage.hasMore, isTrue);
      expect(s.closedPage.nextOffset, 2);
      expect(s.showsActive && s.showsClosed, isTrue);
      expect(s.tailGroup, SupportTicketGroup.closed);

      final more = s.addPage(
        SupportTicketGroup.closed,
        Page(
          items: [
            _t({'id': 'z', 'status': 'closed'}),
          ],
          total: 5,
          offset: 2,
        ),
      );
      expect(more.closedPage.nextOffset, 3);
      expect(more.closedPage.hasMore, isTrue);
      expect(more.activePage.nextOffset, 1);

      // Faqat faollar bor — pastda faollar guruhi yuklanadi.
      final onlyActive = SupportTicketsState.firstPages(active, const Page.empty());
      expect(onlyActive.showsClosed, isFalse);
      expect(onlyActive.tailGroup, SupportTicketGroup.active);
      expect(SupportTicketsState(items: const []).isEmpty, isTrue);
    });

    test('a read chat keeps 0 unread until it has newer activity', () {
      final t = _t({'id': 't', 'status': 'claimed', 'unread_count': 3, 'updated_at': '2026-11-10T09:00:00Z'});
      final s = SupportTicketsState(items: [t]).markRead('t', upTo: DateTime.utc(2026, 11, 10, 9));
      expect(s.items.single.unreadCount, 0);
      // Server hali eski sonni bersa ham — 0; ilovadagi o'zgarish ham 0 ni saqlaydi.
      expect(s.merge([t]).items.single.unreadCount, 0);
      expect(s.upsert(_t({'id': 't', 'status': 'claimed', 'unread_count': 5})).items.single.unreadCount, 0);
      // Yangi faollik — server soni.
      final later = _t({'id': 't', 'status': 'claimed', 'unread_count': 1, 'updated_at': '2026-11-10T10:00:00Z'});
      expect(s.merge([later]).items.single.unreadCount, 1);
      // Eskiroq belgi yangisini almashtirmaydi.
      final again = s.markRead('t', upTo: DateTime.utc(2026, 11, 10, 8));
      expect(again.readUpTo['t'], DateTime.utc(2026, 11, 10, 9));
    });

    test('thread: the last activity is the newest of the ticket and the last message', () {
      SupportThread thread(String ticketAt, String? messageAt) => SupportThread(
        ticket: _t({'updated_at': ticketAt}),
        messages: [
          if (messageAt != null) SupportMessage.fromJson({'id': '1', 'content': 'a', 'created_at': messageAt}),
        ],
        cursor: SupportMessageCursor.none,
        meId: 'me',
      );
      expect(thread('2026-11-10T09:00:00Z', '2026-11-10T09:05:00Z').lastActivityAt, DateTime.utc(2026, 11, 10, 9, 5));
      expect(thread('2026-11-10T09:10:00Z', '2026-11-10T09:05:00Z').lastActivityAt, DateTime.utc(2026, 11, 10, 9, 10));
      expect(thread('2026-11-10T09:10:00Z', null).lastActivityAt, DateTime.utc(2026, 11, 10, 9, 10));
    });

    test('thread: ownership, write/reopen rules and the operator name', () {
      final mine = SupportMessage.fromJson({
        'id': '1',
        'sender_user_id': 'me',
        'content': 'a',
        'created_at': '2026-11-01T00:00:00Z',
      });
      final op = SupportMessage.fromJson({
        'id': '2',
        'sender_user_id': 'op',
        'sender_name': 'Dilshod',
        'content': 'b',
        'created_at': '2026-11-01T00:01:00Z',
      });
      SupportThread thread(Map<String, dynamic> t) =>
          SupportThread(ticket: _t(t), messages: [mine, op], cursor: SupportMessageCursor.none, meId: 'me');
      final open = thread({'client_user_id': 'me', 'status': 'claimed'});
      expect(open.canWrite, isTrue);
      expect(open.canReopen, isFalse);
      expect(open.isMine(mine), isTrue);
      expect(open.isMine(op), isFalse);
      expect(open.operatorName, 'Dilshod');

      final closed = thread({'client_user_id': 'me', 'status': 'resolved'});
      expect(closed.canWrite, isFalse);
      expect(closed.canReopen, isTrue);

      final foreign = thread({'client_user_id': 'other', 'status': 'claimed'});
      expect(foreign.canWrite, isFalse);
      expect(foreign.canReopen, isFalse);

      expect(thread({'assigned_operator_name': 'Sardor'}).operatorName, 'Sardor');
    });

    test('merge removes duplicates, drops empty rows and sorts by time', () {
      SupportMessage m(String id, String at, [String text = 'x']) =>
          SupportMessage.fromJson({'id': id, 'content': text, 'created_at': at});
      final merged = mergeSupportMessages(
        [m('b', '2026-11-01T00:02:00Z'), m('a', '2026-11-01T00:01:00Z')],
        [m('b', '2026-11-01T00:02:00Z', 'yangi'), m('c', '2026-11-01T00:00:30Z'), m('e', '2026-11-01T00:03:00Z', '')],
      );
      expect(merged.map((x) => x.id), ['c', 'a', 'b']);
      expect(merged.last.content, 'yangi');
    });
  });
}
