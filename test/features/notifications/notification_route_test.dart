import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_route.dart';

NotificationItem item(String event, Map<String, dynamic> data, {String title = ''}) => NotificationItem.fromJson({
  'id': 'n',
  'kind': 'in_app',
  'title': title,
  'data': {'event': event, ...data},
});

const _open = RolePolicyState.off();

final _plainAdvokat = RolePolicyState(
  PolicyStatus.ready,
  RolePolicy.fromJson({
    'role_profile': 'advokat',
    'hidden_page_ids': ['urgent_jobs', 'lawyer_document_requests'],
  }),
);

String? client(NotificationItem n) => notificationRouteFor(n, isSeller: false, chatAllowed: true, policy: _open);
String? seller(NotificationItem n, {bool chat = true, RolePolicyState policy = _open, bool meetings = false}) =>
    notificationRouteFor(n, isSeller: true, chatAllowed: chat, policy: policy, meetingsOpen: meetings);

void main() {
  test('chat message opens the room in the right tab', () {
    final n = item('secure_chat_message', {'room_id': 'r-1'});
    expect(client(n), Routes.clientChat('r-1'));
    expect(seller(n), Routes.sellerChat('r-1'));
    // Tasdiqlanmagan advokat: chat yopiq — havola yo'q.
    expect(seller(n, chat: false), isNull);
  });

  // 2026-11-23 (w2-meetings): taklif bo'yicha qo'shilish sahifasi — xona a'zosi
  // bo'lmasa ham, chat yopiq bo'lsa ham; qo'ng'iroqsiz taklif — xona.
  test('meeting invite opens the join page (both roles, even with chats closed)', () {
    final n = item('meeting_invite', {'room_id': 'r-1', 'call_id': 'c-9'});
    expect(client(n), Routes.meetingJoin('r-1', 'c-9'));
    expect(client(n), '/calls/join?room=r-1&call=c-9');
    expect(seller(n), Routes.meetingJoin('r-1', 'c-9'));
    expect(seller(n, chat: false), Routes.meetingJoin('r-1', 'c-9'));
    // Qo'ng'iroq id siz — xonaning o'zi (chat yopiq bo'lsa havola yo'q).
    expect(client(item('meeting_invite', {'room_id': 'r-1'})), Routes.clientChat('r-1'));
    expect(seller(item('meeting_invite', {'room_id': 'r-1'}), chat: false), isNull);
  });

  // MOBILE §7.3: javob berilmagan uchrashuv davom etadi — `meeting_in_progress`
  // ("Qo'shilish"). `data` kalitlari hujjatlanmagan (backend savoli 7): xona va
  // qo'ng'iroq id'si bo'lsagina qo'shilish sahifasi.
  test('a meeting still going on opens the join page; without ids — the seller\'s meetings or nothing', () {
    final n = item('meeting_in_progress', {'room_id': 'r-1', 'call_id': 'c-9'});
    expect(client(n), Routes.meetingJoin('r-1', 'c-9'));
    expect(seller(n, chat: false), Routes.meetingJoin('r-1', 'c-9'), reason: 'joining is like a call');
    final nested = item('meeting_in_progress', {
      'room_id': 'r-1',
      'call': {'id': 'c-8'},
    });
    expect(client(nested), Routes.meetingJoin('r-1', 'c-8'));
    final bare = item('meeting_in_progress', {'room_id': 'r-1'});
    expect(client(bare), isNull, reason: 'no chat room guess either');
    expect(seller(bare, meetings: true), Routes.meetings);
    expect(seller(bare), isNull);
    expect(seller(item('meeting_in_progress', {}), meetings: true), Routes.meetings);
  });

  // MOBILE §7.3: `call_missed` — chat xonasi (o'sha yerda "Qayta qo'ng'iroq").
  test('a missed call opens its chat room', () {
    final n = item('call_missed', {'room_id': 'r-2', 'call_id': 'c-1', 'call_type': 'video', 'caller_name': 'A'});
    expect(client(n), Routes.clientChat('r-2'));
    expect(seller(n), Routes.sellerChat('r-2'));
    expect(seller(n, chat: false), isNull);
  });

  // MOBILE §8, egasi qarori 8 (tavsiya): boshqa advokatga o'tgan buyurtma
  // sahifasi ochilmaydi — "Buyurtmalar" ning "Yangi" filtri.
  test('an order that went to another lawyer opens the "New" list, never the lost order', () {
    for (final event in ['marketplace.assignment_revoked', 'marketplace_assignment_revoked']) {
      expect(
        seller(item(event, {'order_id': 'o-1', 'reason': 'reassigned'})),
        Routes.sellerRequestsAt(Routes.sectionNew),
        reason: event,
      );
      expect(seller(item(event, {})), Routes.sellerRequestsAt(Routes.sectionNew), reason: event);
    }
    // Boshqa biriktirish hodisalari — avvalgidek buyurtmaning o'zi.
    expect(seller(item('marketplace.assignment_received', {'order_id': 'o-1'})), Routes.sellerOrder('o-1'));
  });

  test('support events open the ticket, else the support centre', () {
    expect(client(item('support.ticket_created', {'ticket_id': 't-1'})), Routes.supportTicket('t-1'));
    expect(seller(item('support.reply', {'ticket_id': ' t-2 '})), Routes.supportTicket('t-2'));
    expect(
      client(
        item('support.ticket_closed', {
          'ticket': {'id': 't-3'},
        }),
      ),
      Routes.supportTicket('t-3'),
    );
    expect(
      client(
        item('support.ticket_message', {
          'message': {'ticket_id': 't-4'},
        }),
      ),
      Routes.supportTicket('t-4'),
    );
    expect(client(item('support.assist_document_request_created', {'ticket_id': 'a/b'})), '/support/a%2Fb');
    expect(client(item('support.ticket_message', {})), Routes.support);
    // Chat yopiq bo'lsa ham yordam hodisasi o'z sahifasiga.
    expect(seller(item('support.ticket_message', {'ticket_id': 't-5'}), chat: false), Routes.supportTicket('t-5'));
  });

  test('pages the app does not have get no link', () {
    expect(client(item('quality_complaint.resolved', {'complaint_id': 'q-1'})), isNull);
    expect(seller(item('promotion.expired', {})), isNull);
    // Mijozda kalendar hodisasi bo'limiga qarab: uchrashuv — chat.
    expect(client(item('calendar_event_created', {'type': 'meeting'})), Routes.clientChats);
  });

  // 2026-11-23: kalendar eslatmasi va vazifa hodisalari — advokatning o'z sahifalari.
  test('calendar reminders open the calendar on the event day; tasks open the task', () {
    // Kun telefon vaqti bo'yicha (sana o'zgarmasin — kun o'rtasidagi vaqt).
    final at = DateTime(2026, 11, 25, 12, 30);
    expect(
      seller(item('calendar_event_reminder', {'starts_at': at.toUtc().toIso8601String(), 'type': 'hearing'})),
      Routes.sellerCalendarAt(day: '2026-11-25'),
    );
    expect(Routes.sellerCalendarAt(day: '2026-11-25'), '/s/calendar?day=2026-11-25');
    expect(seller(item('calendar_event_created', {'start_at': at.toUtc().toIso8601String()})), contains('2026-11-25'));
    // Sanasiz — kalendarning o'zi; uchrashuv turidagi (xonasiz) ham kalendar.
    expect(seller(item('calendar_event_created', {'type': 'meeting'})), Routes.sellerCalendar);
    expect(seller(item('task_assigned', {'task_id': 't-7'})), Routes.sellerTasksAt(focus: 't-7'));
    expect(seller(item('tasks.due_soon', {})), Routes.sellerTasks);
    expect(seller(item('task.overdue', {'task_id': ' t-8 '})), '/s/tasks?focus=t-8');
    expect(client(item('task_assigned', {'task_id': 't-7'})), isNull, reason: 'no tasks page for a client');
  });

  test('hidden-section events (settlement, promotions) open nothing in either role', () {
    for (final e in [
      'payout_paid',
      'milestone_paid',
      'subscription_renewed',
      'subscription.trial_ending',
      'referral_bonus',
    ]) {
      expect(seller(item(e, {})), isNull, reason: e);
      expect(seller(item(e, {'order_id': 'o-1'})), isNull, reason: e);
      expect(client(item(e, {'order_id': 'o-1'})), isNull, reason: e);
    }
  });

  test('marketplace and order events', () {
    expect(seller(item('marketplace.assignment_received', {'order_id': 'o-1'})), Routes.sellerOrder('o-1'));
    expect(client(item('marketplace_purchase_requested', {'order_id': 'o-1'})), Routes.order('o-1'));
    expect(client(item('marketplace_purchase_requested', {})), Routes.orders);
    expect(
      client(item('marketplace_purchase_approved', {'room_id': 'r-5', 'order_id': 'o-1'})),
      Routes.clientChat('r-5'),
    );
    // ID siz advokat havolasi (v3) — "Buyurtmalar" tabining mos filtri: javob kutadigan
    // hodisa — "Yangi", qolgani — "Faol" (tab qaysi filtrda qolgan bo'lsa ham).
    expect(seller(item('marketplace_order_paid', {})), Routes.sellerRequestsAt(Routes.sectionActive));
    expect(Routes.sellerRequestsAt(Routes.sectionActive), '/s/requests?section=active');
    expect(seller(item('marketplace_purchase_requested', {})), Routes.sellerRequestsAt(Routes.sectionNew));
    expect(client(item('marketplace.cancellation_review_opened', {'order_id': 'o-2'})), Routes.order('o-2'));
    expect(client(item('order_accepted', {'order_id': 'o-3'})), Routes.order('o-3'));
    expect(seller(item('order_assigned', {})), Routes.sellerRequestsAt(Routes.sectionNew));
    expect(client(item('payment_paid', {'order_id': 'o-4'})), isNull, reason: 'a hidden section');
  });

  test('urgent records respect the role policy', () {
    final n = item('urgent_advokat.claimed', {'record_id': 'u-1'});
    expect(client(n), Routes.urgentRequest('u-1'));
    expect(client(item('urgent_advokat.created', {})), Routes.urgentRequests);
    expect(seller(n), Routes.sellerUrgent('u-1'));
    // Yozuvsiz — "So'rovlar"ning "Tezkor" bo'limi.
    expect(seller(item('urgent_advokat.created', {})), Routes.sellerUrgentList);
    expect(seller(n, policy: _plainAdvokat), isNull);
  });

  test('documents', () {
    expect(client(item('document_request_file_ready', {'document_request_id': 'd-1'})), Routes.documentRequest('d-1'));
    expect(
      client(
        item('document_constructor_continue_prompt', {'constructor_continue_url': '/document-requests/d-7?step=2'}),
      ),
      Routes.documentRequest('d-7'),
    );
    expect(client(item('contract_signature_otp', {})), Routes.documentRequests);
    expect(seller(item('document_request_created', {})), Routes.sellerDocumentsList);
    expect(seller(item('document_request_created', {}), policy: _plainAdvokat), isNull);
  });

  test('chat category without a room, system and marketing', () {
    expect(client(item('call_missed', {})), Routes.clientChats);
    expect(seller(item('call_missed', {})), Routes.sellerChats);
    // 2026-11-23: "Uchrashuvlar" ochiq advokatda — u yerda (qo'ng'iroqlar tarixi); xonali — xona.
    expect(seller(item('call_missed', {}), meetings: true), Routes.meetings);
    expect(seller(item('call.missed', {}), meetings: true, chat: false), Routes.meetings);
    expect(seller(item('call_missed', {'room_id': 'r-2'}), meetings: true), Routes.sellerChat('r-2'));
    expect(client(item('call_missed', {})), Routes.clientChats);
    expect(client(item('seller_register_approved', {})), isNull);
    expect(client(item('upsell_redeemed', {})), isNull);
  });

  group('notificationRoute checks the page against the router', () {
    SessionState session(String role, {String status = 'active', SellerAccess? seller, RolePolicyState? policy}) =>
        SessionState(
          status: AuthStatus.signedIn,
          user: AppUser.fromJson({'id': 'me', 'role': role, 'account_status': status}),
          seller: seller,
          policy: policy ?? const RolePolicyState.off(),
        );

    final order = item('order_accepted', {'order_id': 'o-1'});
    final chat = item('secure_chat_message', {'room_id': 'r-1'});

    test('client and active seller', () {
      expect(notificationRoute(order, session('client')), Routes.order('o-1'));
      expect(notificationRoute(order, session('advokat')), Routes.sellerOrder('o-1'));
      expect(notificationRoute(chat, session('yurist')), Routes.sellerChat('r-1'));
      expect(notificationRoute(order, const SessionState()), isNull);
    });

    test('a pending seller is offered only what the limited cabinet opens', () {
      final pending = session('yurist', status: 'pending');
      expect(notificationRoute(order, pending), isNull);
      expect(notificationRoute(chat, pending), isNull);
      expect(notificationRoute(item('urgent_advokat.claimed', {'record_id': 'u-1'}), pending), isNull);
    });

    test('a cabinet without secure_chat closes chat links', () {
      final noChat = session(
        'advokat',
        seller: SellerAccess.fromJson({
          'limited_access': false,
          'available_actions': {'secure_chat': false, 'accept_orders': true},
        }),
      );
      expect(notificationRoute(chat, noChat), isNull);
      expect(notificationRoute(order, noChat), Routes.sellerOrder('o-1'));
    });

    test('support opens for every role, a pending seller too', () {
      final n = item('support.ticket_message', {'ticket_id': 't-1'});
      expect(notificationRoute(n, session('client')), Routes.supportTicket('t-1'));
      expect(notificationRoute(n, session('advokat')), Routes.supportTicket('t-1'));
      expect(notificationRoute(n, session('yurist', status: 'pending')), Routes.supportTicket('t-1'));
    });

    test('a page hidden by the role policy is not linked', () {
      final hidden = session('advokat', policy: _plainAdvokat);
      expect(notificationRoute(item('urgent_advokat.claimed', {'record_id': 'u-1'}), hidden), isNull);
      expect(notificationRoute(item('document_request_created', {}), hidden), isNull);
    });

    test('a meeting still going on: joining is open to every role; the revoked order — active sellers', () {
      final meeting = item('meeting_in_progress', {'room_id': 'r-1', 'call_id': 'c-1'});
      expect(notificationRoute(meeting, session('client')), Routes.meetingJoin('r-1', 'c-1'));
      expect(notificationRoute(meeting, session('yurist', status: 'pending')), Routes.meetingJoin('r-1', 'c-1'));
      final revoked = item('marketplace.assignment_revoked', {'order_id': 'o-1'});
      expect(notificationRoute(revoked, session('advokat')), Routes.sellerRequestsAt(Routes.sectionNew));
      expect(notificationRoute(revoked, session('advokat', status: 'pending')), isNull);
    });

    // 2026-11-23: yangi havolalar ham router qoidasidan o'tadi.
    test('calendar, tasks and meetings: verified sellers only; the invite join is open to everyone', () {
      final calendar = item('calendar_event_reminder', {'starts_at': '2026-11-25T07:00:00Z'});
      final task = item('task_assigned', {'task_id': 't-1'});
      final missed = item('call_missed', {});
      final invite = item('meeting_invite', {'room_id': 'r-1', 'call_id': 'c-1'});
      final active = session('yurist');
      expect(notificationRoute(calendar, active), startsWith(Routes.sellerCalendar));
      expect(notificationRoute(task, active), Routes.sellerTasksAt(focus: 't-1'));
      expect(notificationRoute(missed, active), Routes.meetings, reason: 'cabinet not loaded: meetings open');
      expect(notificationRoute(invite, active), Routes.meetingJoin('r-1', 'c-1'));
      final pending = session('yurist', status: 'pending');
      for (final n in [calendar, task, missed]) {
        expect(notificationRoute(n, pending), isNull, reason: n.event);
      }
      expect(notificationRoute(invite, pending), Routes.meetingJoin('r-1', 'c-1'), reason: 'joining is like a call');
      expect(notificationRoute(invite, session('client')), Routes.meetingJoin('r-1', 'c-1'));
      // Qo'ng'iroq huquqi yopiq — javobsiz qo'ng'iroq chatlar ro'yxatiga.
      final noCalls = session(
        'advokat',
        seller: SellerAccess.fromJson({
          'limited_access': false,
          'available_actions': {'secure_chat': true, 'calls': false},
        }),
      );
      expect(notificationRoute(missed, noCalls), Routes.sellerChats);
    });
  });
}
