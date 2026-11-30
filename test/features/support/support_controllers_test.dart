import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_attachment.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_meta_provider.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_new_ticket_controller.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_thread_controller.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_ticket_echo.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_ticket_group.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_tickets_controller.dart';

import '../../helpers/real_timers.dart';
import 'support_fakes.dart';

void main() {
  late FakeSupportApi api;
  late FakeUserSocket socket;

  ProviderContainer make({bool seller = false}) {
    api = FakeSupportApi();
    socket = FakeUserSocket();
    final c = ProviderContainer(
      overrides: supportOverrides(api, socket: socket, seller: seller),
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    return c;
  }

  group('SupportTicketsController', () {
    test('active and closed load separately; each group pages on its own', () async {
      final c = make();
      api.ticketRows.addAll([
        for (var i = 0; i < 25; i++)
          ticketJson('c$i', status: 'closed', at: DateTime.utc(2026, 11, 12, 0, 59 - i).toIso8601String()),
        for (var i = 0; i < 3; i++) ticketJson('a$i', at: DateTime.utc(2026, 11, 1, 9 - i).toIso8601String()),
      ]);
      c.listen(supportTicketsProvider, (_, _) {});
      final first = await c.read(supportTicketsProvider.future);
      expect(api.calls, containsAll(['tickets active 0/50', 'tickets closed 0/20']));
      expect(first.active.map((t) => t.id), ['a0', 'a1', 'a2']);
      expect(first.closed, hasLength(20));
      expect(first.activePage.hasMore, isFalse);
      expect(first.closedPage.hasMore, isTrue);
      expect(first.closedPage.nextOffset, 20);
      expect(first.tailGroup, SupportTicketGroup.closed);

      // Faollar tugagan — so'rov ketmaydi.
      final ctrl = c.read(supportTicketsProvider.notifier);
      await ctrl.loadMore(SupportTicketGroup.active);
      expect(api.calls.where((x) => x.startsWith('tickets active')), hasLength(1));

      // Server tepasiga yangi qator qo'shildi: keyingi sahifada takror chiqadi.
      api.ticketRows.insert(0, ticketJson('fresh', status: 'resolved', at: '2026-11-13T09:00:00Z'));
      await ctrl.loadMore(SupportTicketGroup.closed);
      expect(api.calls, contains('tickets closed 20/20'));
      final more = c.read(supportTicketsProvider).value!;
      expect(more.items.map((t) => t.id).toSet(), hasLength(more.items.length));
      expect(more.closed, hasLength(25));
      expect(more.closedPage.nextOffset, 26);
      expect(more.closedPage.hasMore, isFalse);
      expect(more.active, hasLength(3));

      // Tortib yangilash: ikkala guruh boshidan.
      await ctrl.refresh();
      final again = c.read(supportTicketsProvider).value!;
      expect(again.closed.first.id, 'fresh');
      expect(again.closed, hasLength(20));
      expect(again.closedPage.nextOffset, 20);
      expect(again.closedPage.hasMore, isTrue);
      expect(again.active, hasLength(3));
    });

    test('an old active chat is not hidden behind newer closed ones', () async {
      final c = make();
      api.ticketRows.addAll([
        for (var i = 0; i < 25; i++)
          ticketJson('c$i', status: 'closed', at: DateTime.utc(2026, 11, 13, i).toIso8601String()),
        ticketJson('a1', at: '2026-11-01T09:00:00Z'),
      ]);
      c.listen(supportTicketsProvider, (_, _) {});
      final s = await c.read(supportTicketsProvider.future);
      expect(s.active.single.id, 'a1');
      expect(s.showsActive, isTrue);
      expect(s.closed, hasLength(20));
    });

    test('a failed page keeps the list and shows the error under its group', () async {
      final c = make();
      api.ticketRows.addAll([for (var i = 0; i < 21; i++) ticketJson('t$i', status: 'closed')]);
      c.listen(supportTicketsProvider, (_, _) {});
      await c.read(supportTicketsProvider.future);
      api.ticketsError = ApiError.network();
      await c.read(supportTicketsProvider.notifier).loadMore(SupportTicketGroup.closed);
      final s = c.read(supportTicketsProvider).value!;
      expect(s.items, hasLength(20));
      expect(s.closedPage.moreError, isA<ApiError>());
      expect(s.closedPage.loadingMore, isFalse);
      expect(s.activePage.moreError, isNull);
      // Tortib yangilash xatosi chaqiruvchiga qaytadi, ro'yxat qoladi.
      await expectLater(c.read(supportTicketsProvider.notifier).refresh(), throwsA(isA<ApiError>()));
      expect(c.read(supportTicketsProvider).value!.items, hasLength(20));
    });

    test('one failing group is an error state', () async {
      final c = make();
      api.ticketsError = ApiError(500);
      c.listen(supportTicketsProvider, (_, _) {});
      await expectLater(c.read(supportTicketsProvider.future), throwsA(isA<ApiError>()));
    });

    test('a support event re-reads both first pages quietly; other events do not', () async {
      final c = make();
      api.ticketRows.add(ticketJson('t1'));
      c.listen(supportTicketsProvider, (_, _) {});
      await c.read(supportTicketsProvider.future);
      final before = api.calls.length;

      socket.frames.add({'event': 'secure_chat.message_created', 'ticket_id': 't1'});
      await waitTimers(const Duration(milliseconds: 450));
      expect(api.calls.length, before);

      api.ticketRows.insert(0, ticketJson('t2', status: 'claimed', at: '2026-11-12T10:00:00Z'));
      socket.frames.add({
        'event': 'support.ticket_claimed',
        'ticket': {'id': 't2'},
      });
      await waitTimers(const Duration(milliseconds: 450));
      expect(api.calls.sublist(before), unorderedEquals(['tickets active 0/50', 'tickets closed 0/20']));
      expect(c.read(supportTicketsProvider).value!.items.first.id, 't2');
    });

    test('a created ticket appears without a network call (echo)', () async {
      final c = make();
      api.ticketRows.add(ticketJson('old'));
      c.listen(supportTicketsProvider, (_, _) {});
      c.listen(supportMetaProvider, (_, _) {});
      await c.read(supportTicketsProvider.future);
      final calls = api.calls.where((x) => x.startsWith('tickets')).length;

      final t = await c.read(supportNewTicketProvider.notifier).submit('Tarifni qanday almashtiraman?');
      expect(t?.id, 't-new');
      final s = c.read(supportTicketsProvider).value!;
      expect(s.items.first.id, 't-new');
      expect(api.calls.where((x) => x.startsWith('tickets')).length, calls);
    });

    test('opening a chat clears its unread count; the list keeps 0 until new activity', () async {
      final c = make();
      api.ticketRows.add(ticketJson('t1', status: 'claimed', unread: 3, at: '2026-11-10T09:00:00Z'));
      api.details['t1'] = api.ticketRows.first;
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom', at: '2026-11-10T09:00:00Z')];
      c.listen(supportTicketsProvider, (_, _) {});
      await c.read(supportTicketsProvider.future);
      SupportTicket row() => c.read(supportTicketsProvider).value!.items.single;
      expect(row().unreadCount, 3);
      final listCalls = api.calls.where((x) => x.startsWith('tickets')).length;

      // Suhbat ochildi: ro'yxat tarmoqsiz 0 ko'rsatadi.
      final sub = c.listen(supportThreadProvider('t1'), (_, _) {});
      await c.read(supportThreadProvider('t1').future);
      expect(row().unreadCount, 0);
      expect(api.calls.where((x) => x.startsWith('tickets')).length, listCalls);
      sub.close();
      await settle();
      expect(c.read(supportThreadProvider('t1').exists), isFalse);

      // Server hali eski sonni beradi — ko'rilgan suhbatda 0 qoladi; ilovadagi
      // o'zgarish ham uni qaytarmaydi.
      await c.read(supportTicketsProvider.notifier).refresh();
      expect(row().unreadCount, 0);
      c
          .read(supportTicketEchoProvider.notifier)
          .emit(SupportTicket.fromJson(ticketJson('t1', status: 'claimed', unread: 7)));
      expect(row().unreadCount, 0);

      // Ko'rilgandan keyin yangi xabar keldi — server soni ko'rinadi.
      api.ticketRows[0] = ticketJson('t1', status: 'claimed', unread: 1, at: '2026-11-10T10:00:00Z');
      socket.frames.add({'event': 'support.ticket_message', 'ticket_id': 't1'});
      await waitTimers(const Duration(milliseconds: 450));
      expect(row().unreadCount, 1);
    });
  });

  group('SupportNewTicketController', () {
    test('auto category from text, priority and context (client)', () async {
      final c = make();
      final ctrl = c.read(supportNewTicketProvider.notifier);
      c.listen(supportNewTicketProvider, (_, _) {});
      // Juda qisqa — yuborilmaydi.
      expect(await ctrl.submit(' ab '), isNull);
      expect(api.created, isEmpty);

      ctrl.setUrgent(true);
      final t = await ctrl.submit('Parolni unutdim. Kirib bo\'lmayapti.');
      expect(t, isNotNull);
      final body = api.created.single;
      expect(body['subject'], 'Parolni unutdim.');
      expect(body['category'], 'account');
      expect(body['priority'], 'high');
      expect(body['source'], 'support_page');
      expect(body['context'], {'current_path': '/support', 'role': 'client', 'topic_picked': false});
    });

    test('picked category wins; sellers cannot get marketplace', () async {
      final c = make(seller: true);
      final ctrl = c.read(supportNewTicketProvider.notifier);
      c.listen(supportNewTicketProvider, (_, _) {});
      await ctrl.submit('Advokat profilim ochilmayapti');
      expect(api.created.last['category'], 'general');
      expect(api.created.last['context'], {'current_path': '/support', 'role': 'advocate', 'topic_picked': false});

      ctrl.setCategory('technical');
      await ctrl.submit('Ilova sekin ishlayapti');
      expect(api.created.last['category'], 'technical');
      expect(api.created.last['priority'], 'normal');
      expect((api.created.last['context'] as Map)['topic_picked'], isTrue);
    });

    test('an error is kept in the state and cleared on edit', () async {
      final c = make();
      final ctrl = c.read(supportNewTicketProvider.notifier);
      c.listen(supportNewTicketProvider, (_, _) {});
      api.createError = ApiError(422, code: 'platform_contact_blocked');
      expect(await ctrl.submit('Mening raqamim 901234567'), isNull);
      final st = c.read(supportNewTicketProvider);
      expect(st.submitting, isFalse);
      expect((st.error as ApiError).errorCode, 'platform_contact_blocked');
      ctrl.clearError();
      expect(c.read(supportNewTicketProvider).error, isNull);
    });
  });

  group('SupportThreadController', () {
    test('loads the ticket and the latest messages; send merges and refreshes', () async {
      final c = make();
      api.details['t'] = ticketJson('t', status: 'claimed', operatorName: 'Dilshod');
      api.messageRows['t'] = [
        messageJson('m1', 't', 'Salom', sender: 'me', senderName: 'Aziz', at: '2026-11-10T09:00:00Z'),
        messageJson('m2', 't', 'Assalomu alaykum', at: '2026-11-10T09:01:00Z'),
      ];
      c.listen(supportThreadProvider('t'), (_, _) {});
      final thread = await c.read(supportThreadProvider('t').future);
      expect(thread.ticket.status, 'claimed');
      expect(thread.messages.map((m) => m.id), ['m1', 'm2']);
      expect(thread.canWrite, isTrue);
      expect(thread.isMine(thread.messages.first), isTrue);

      await c.read(supportThreadProvider('t').notifier).send('  Rahmat  ');
      expect(api.sent.single, ('t', 'Rahmat'));
      var now = c.read(supportThreadProvider('t')).value!;
      expect(now.messages.last.content, 'Rahmat');
      expect(now.ticket.lastMessage, 'Rahmat');
      await settle();
      now = c.read(supportThreadProvider('t')).value!;
      expect(now.messages.where((m) => m.content == 'Rahmat'), hasLength(1));
      expect(api.calls.where((x) => x.startsWith('messages t')).length, 2);
    });

    test('ticket detail missing: placeholder, then the ticket from the messages answer', () async {
      final c = make();
      api.messageRows['t'] = [messageJson('m1', 't', 'Salom', sender: 'me')];
      c.listen(supportThreadProvider('t'), (_, _) {});
      var thread = await c.read(supportThreadProvider('t').future);
      // Holat noma'lum — yozish mumkin (web kabi).
      expect(thread.ticket.status, '');
      expect(thread.canWrite, isTrue);

      api.messagesTicket = ticketJson('t', status: 'ai_handling');
      await c.read(supportThreadProvider('t').notifier).refresh();
      thread = c.read(supportThreadProvider('t')).value!;
      expect(thread.ticket.status, 'ai_handling');
      expect(api.calls.where((x) => x == 'ticket t'), hasLength(2));
    });

    test('messages 404 is an error state', () async {
      final c = make();
      api.messagesError = ApiError(404, message: 'Not Found');
      c.listen(supportThreadProvider('x'), (_, _) {});
      await expectLater(c.read(supportThreadProvider('x').future), throwsA(isA<ApiError>()));
    });

    test('reopen: the answer status wins unless it is still closed', () async {
      final c = make();
      api.details['t'] = ticketJson('t', status: 'closed', resolution: 'Hal qilindi');
      api.messageRows['t'] = [messageJson('m1', 't', 'Salom', sender: 'me')];
      c.listen(supportThreadProvider('t'), (_, _) {});
      final thread = await c.read(supportThreadProvider('t').future);
      expect(thread.canWrite, isFalse);
      expect(thread.canReopen, isTrue);

      await c.read(supportThreadProvider('t').notifier).reopen('Yana xato');
      expect(api.reopened.single, ('t', 'Yana xato'));
      var now = c.read(supportThreadProvider('t')).value!;
      expect(now.ticket.status, 'reopened');
      expect(now.canWrite, isTrue);
      expect(now.ticket.resolution, 'Hal qilindi');
    });

    test('reopen: a "closed" answer without id still opens the chat', () async {
      final c = make();
      api.details['t'] = ticketJson('t', status: 'resolved');
      api.messageRows['t'] = [messageJson('m1', 't', 'Salom', sender: 'me')];
      api.reopenAnswer = {'status': 'closed'};
      c.listen(supportThreadProvider('t'), (_, _) {});
      await c.read(supportThreadProvider('t').future);
      await c.read(supportThreadProvider('t').notifier).reopen('');
      final now = c.read(supportThreadProvider('t')).value!;
      expect(now.ticket.status, 'reopened');
      expect(now.ticket.workId, 'SUP-t');
    });

    test('older messages are prepended; events for this ticket refresh', () async {
      final c = make();
      api.details['t'] = ticketJson('t', status: 'claimed');
      api.messageRows['t'] = [
        for (var i = 0; i < 60; i++)
          messageJson(
            'm${i.toString().padLeft(2, '0')}',
            't',
            'x$i',
            at: DateTime.utc(2026, 11, 10, 9, i).toIso8601String(),
          ),
      ];
      c.listen(supportThreadProvider('t'), (_, _) {});
      var thread = await c.read(supportThreadProvider('t').future);
      expect(thread.messages, hasLength(50));
      expect(thread.hasOlder, isTrue);

      await c.read(supportThreadProvider('t').notifier).loadOlder();
      thread = c.read(supportThreadProvider('t')).value!;
      expect(thread.messages, hasLength(60));
      expect(thread.messages.first.id, 'm00');
      expect(thread.hasOlder, isFalse);

      api.messageRows['t'] = [
        ...api.messageRows['t']!,
        messageJson('m60', 't', 'Yangi javob', at: DateTime.utc(2026, 11, 10, 10, 1).toIso8601String()),
      ];
      socket.frames.add({'event': 'support.ticket_message', 'ticket_id': 'other'});
      await waitTimers(const Duration(milliseconds: 450));
      expect(c.read(supportThreadProvider('t')).value!.messages, hasLength(60));
      socket.frames.add({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'support.ticket_message', 'ticket_id': 't'},
        },
      });
      await waitTimers(const Duration(milliseconds: 450));
      thread = c.read(supportThreadProvider('t')).value!;
      expect(thread.messages, hasLength(61));
      expect(thread.messages.last.content, 'Yangi javob');
    });

    test('attachments open only from the backend', () {
      expect(
        SupportThreadController.canOpen(const SupportAttachment(name: 'a', url: '/f/1', size: 0, mime: '')),
        isTrue,
      );
      expect(
        SupportThreadController.canOpen(
          const SupportAttachment(name: 'a', url: 'https://cdn.example/f', size: 0, mime: ''),
        ),
        isFalse,
      );
    });
  });
}
