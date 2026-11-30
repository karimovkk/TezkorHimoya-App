import 'dart:async';
import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/support/logic/support_thread_controller.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_ticket_group.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_tickets_controller.dart';

import '../../helpers/real_timers.dart';
import 'support_fakes.dart';

/// Javob so'rov paytidagi holatdan olinadi, lekin navbatdagi darvoza
/// ochilguncha qaytmaydi — kech qolgan (eski) javobni yasash uchun.
class _SlowApi extends FakeSupportApi {
  final messageGates = Queue<Completer<void>>();
  final ticketGates = Queue<Completer<void>>();

  @override
  Future<dynamic> messages(String id, {required String order, required int limit, required int offset}) async {
    final snapshot = await super.messages(id, order: order, limit: limit, offset: offset);
    if (messageGates.isNotEmpty) await messageGates.removeFirst().future;
    return snapshot;
  }

  @override
  Future<dynamic> myTickets({int limit = 20, int offset = 0, String? status}) async {
    final snapshot = await super.myTickets(limit: limit, offset: offset, status: status);
    if (ticketGates.isNotEmpty) await ticketGates.removeFirst().future;
    return snapshot;
  }
}

void main() {
  late _SlowApi api;
  late FakeUserSocket socket;

  ProviderContainer make() {
    api = _SlowApi();
    socket = FakeUserSocket();
    final c = ProviderContainer(overrides: supportOverrides(api, socket: socket), retry: (_, _) => null);
    addTearDown(c.dispose);
    return c;
  }

  /// Socket hodisasi → 400 ms dan keyin jim yangilash boshlanadi.
  Future<void> supportEvent(String ticketId) async {
    socket.frames.add({'event': 'support.ticket_message', 'ticket_id': ticketId});
    await waitTimers(const Duration(milliseconds: 450));
  }

  group('thread refresh in flight', () {
    test('a refresh that started before a send keeps the sent message and the new ticket', () async {
      final c = make();
      api.details['t1'] = ticketJson('t1', status: 'claimed', lastMessage: 'Salom');
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
      final p = supportThreadProvider('t1');
      c.listen(p, (_, _) {});
      await c.read(p.future);

      // A: yangilash boshlandi, javobi (yuborishdan oldingi holat) kechikadi.
      final gate = Completer<void>();
      api.messageGates.add(gate);
      await supportEvent('t1');

      // Foydalanuvchi yozadi: yuborish va undan keyingi yangilash (B) tugaydi.
      await c.read(p.notifier).send('Yangi xabar');
      await settle();
      expect(c.read(p).value!.messages.map((m) => m.content), ['Salom', 'Yangi xabar']);

      // A endi qaytdi — eski, tashlanadi.
      gate.complete();
      await settle();
      final now = c.read(p).value!;
      expect(now.messages.map((m) => m.content), ['Salom', 'Yangi xabar']);
      expect(now.ticket.lastMessage, 'Yangi xabar');
    });

    test('older messages opened while a refresh is in flight stay', () async {
      final c = make();
      api.details['t1'] = ticketJson('t1', status: 'claimed');
      api.messageRows['t1'] = [
        for (var i = 0; i < 70; i++)
          messageJson('m${i.toString().padLeft(2, '0')}', 't1', 'x$i', at: DateTime.utc(2026, 11, 10, 9, i).toIso8601String()),
      ];
      final p = supportThreadProvider('t1');
      c.listen(p, (_, _) {});
      await c.read(p.future);
      expect(c.read(p).value!.messages, hasLength(50));

      final gate = Completer<void>();
      api.messageGates.add(gate);
      await supportEvent('t1');
      await c.read(p.notifier).loadOlder();
      expect(c.read(p).value!.messages, hasLength(70));
      expect(c.read(p).value!.hasOlder, isFalse);

      gate.complete();
      await settle();
      final now = c.read(p).value!;
      expect(now.messages, hasLength(70));
      expect(now.messages.first.id, 'm00');
      // "Oldingi xabarlar" qaytib chiqmaydi (eski kursor tiklanmaydi).
      expect(now.hasOlder, isFalse);
    });

    test('a stale refresh does not echo the old ticket into the list', () async {
      final c = make();
      api.ticketRows.add(ticketJson('t1', status: 'claimed', lastMessage: 'Salom'));
      api.details['t1'] = ticketJson('t1', status: 'claimed', lastMessage: 'Salom');
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
      c.listen(supportTicketsProvider, (_, _) {});
      await c.read(supportTicketsProvider.future);
      final p = supportThreadProvider('t1');
      c.listen(p, (_, _) {});
      await c.read(p.future);

      final gate = Completer<void>();
      api.messageGates.add(gate);
      await supportEvent('t1');
      await c.read(p.notifier).send('Yangi xabar');
      await settle();
      expect(c.read(supportTicketsProvider).value!.items.single.lastMessage, 'Yangi xabar');

      gate.complete();
      await settle();
      expect(c.read(supportTicketsProvider).value!.items.single.lastMessage, 'Yangi xabar');
      expect(c.read(p).value!.messages.map((m) => m.content), contains('Yangi xabar'));
    });
  });

  test('leaving the chat while a refresh is in flight ends quietly', () async {
    final c = make();
    api.details['t1'] = ticketJson('t1', status: 'claimed');
    api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
    final p = supportThreadProvider('t1');
    final sub = c.listen(p, (_, _) {});
    await c.read(p.future);

    final gate = Completer<void>();
    api.messageGates.add(gate);
    final pending = c.read(p.notifier).refresh();
    sub.close();
    await settle();
    expect(c.read(p.exists), isFalse);
    gate.complete();
    await expectLater(pending, completes);
  });

  group('list response in flight', () {
    test('a list refresh that started before a send does not bring the old last message back', () async {
      final c = make();
      api.ticketRows.add(ticketJson('t1', status: 'claimed', lastMessage: 'Salom'));
      api.details['t1'] = ticketJson('t1', status: 'claimed', lastMessage: 'Salom');
      api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
      c.listen(supportTicketsProvider, (_, _) {});
      await c.read(supportTicketsProvider.future);
      final p = supportThreadProvider('t1');
      c.listen(p, (_, _) {});
      await c.read(p.future);

      // Ro'yxatning ikkala so'rovi (faol va yakunlangan) eski holat bilan kechikadi.
      final active = Completer<void>();
      final closed = Completer<void>();
      api.ticketGates.addAll([active, closed]);
      await supportEvent('t1');

      await c.read(p.notifier).send('Yangi xabar');
      await settle();
      expect(c.read(supportTicketsProvider).value!.items.single.lastMessage, 'Yangi xabar');

      active.complete();
      closed.complete();
      await settle();
      expect(c.read(supportTicketsProvider).value!.items.single.lastMessage, 'Yangi xabar');
    });

    test('a page requested before a pull-to-refresh is dropped', () async {
      final c = make();
      api.ticketRows.addAll([
        for (var i = 0; i < 25; i++)
          ticketJson('c$i', status: 'closed', at: DateTime.utc(2026, 11, 12, 0, 59 - i).toIso8601String()),
      ]);
      c.listen(supportTicketsProvider, (_, _) {});
      await c.read(supportTicketsProvider.future);
      final ctrl = c.read(supportTicketsProvider.notifier);

      final gate = Completer<void>();
      api.ticketGates.add(gate);
      final more = ctrl.loadMore(SupportTicketGroup.closed);
      await settle();
      expect(c.read(supportTicketsProvider).value!.closedPage.loadingMore, isTrue);

      await ctrl.refresh();
      gate.complete();
      await more;
      final s = c.read(supportTicketsProvider).value!;
      expect(s.closed, hasLength(20));
      expect(s.closedPage.nextOffset, 20);
      expect(s.closedPage.hasMore, isTrue);
      expect(s.closedPage.loadingMore, isFalse);
    });
  });
}
