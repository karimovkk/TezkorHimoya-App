import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/support/logic/support_thread_controller.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_ticket_group.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_tickets_controller.dart';

import '../../helpers/real_timers.dart';
import 'support_fakes.dart';

/// Server soati qurilmadan 10 daqiqa orqada; yuborish javobida `created_at` yo'q.
class _SkewApi extends FakeSupportApi {
  static DateTime server() => DateTime.now().toUtc().subtract(const Duration(minutes: 10));

  @override
  Future<dynamic> send(String id, String text) async {
    final at = server().toIso8601String();
    final m = {
      'id': 'm-sent',
      'ticket_id': id,
      'sender_user_id': 'me',
      'message_type': 'text',
      'content': text,
      'created_at': at,
    };
    messageRows[id] = [...?messageRows[id], m];
    details[id] = {...details[id]!, 'last_message': text, 'last_message_at': at, 'updated_at': at};
    ticketRows[0] = {...ticketRows[0], 'last_message': text, 'last_message_at': at, 'updated_at': at};
    return {...m}..remove('created_at');
  }
}

void main() {
  test('a chat that moves to the other group does not make the next page skip a row', () async {
    final api = FakeSupportApi();
    final c = ProviderContainer(overrides: supportOverrides(api, socket: FakeUserSocket()), retry: (_, _) => null);
    addTearDown(c.dispose);
    api.ticketRows.addAll([
      for (var i = 0; i < 25; i++)
        ticketJson('c$i', status: 'closed', at: DateTime.utc(2026, 11, 12, 0, 59 - i).toIso8601String()),
    ]);
    for (final r in api.ticketRows) {
      api.details[r['id'] as String] = r;
    }
    api.messageRows['c5'] = [messageJson('m1', 'c5', 'Salom')];
    c.listen(supportTicketsProvider, (_, _) {});
    await c.read(supportTicketsProvider.future);

    // c5 qayta ochiladi: yakunlanganlar guruhidan chiqadi.
    final p = supportThreadProvider('c5');
    final sub = c.listen(p, (_, _) {});
    await c.read(p.future);
    await c.read(p.notifier).reopen('');
    await settle();
    sub.close();
    await settle();

    await c.read(supportTicketsProvider.notifier).loadMore(SupportTicketGroup.closed);
    final s = c.read(supportTicketsProvider).value!;
    final ids = s.items.map((t) => t.id).toSet();
    expect([for (var i = 0; i < 25; i++) 'c$i'].where((id) => !ids.contains(id)), isEmpty);
    expect(s.closedPage.hasMore, isFalse);
  });

  test('the device clock is never used as the "seen up to" mark', () async {
    final api = _SkewApi();
    final socket = FakeUserSocket();
    final c = ProviderContainer(overrides: supportOverrides(api, socket: socket), retry: (_, _) => null);
    addTearDown(c.dispose);
    api.ticketRows.add(ticketJson('t1', status: 'claimed'));
    api.details['t1'] = api.ticketRows.first;
    api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
    c.listen(supportTicketsProvider, (_, _) {});
    await c.read(supportTicketsProvider.future);
    final p = supportThreadProvider('t1');
    final sub = c.listen(p, (_, _) {});
    await c.read(p.future);
    await c.read(p.notifier).send('Yordam kerak');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    sub.close();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    // Operator javobi foydalanuvchi xabaridan keyin (server vaqti bo'yicha) —
    // qurilma soati oldinda bo'lsa ham o'qilmagan bo'lib chiqishi kerak.
    final reply = DateTime.now().toUtc().subtract(const Duration(minutes: 5)).toIso8601String();
    api.messageRows['t1']!.add(messageJson('m-op', 't1', 'Javob', at: reply));
    api.ticketRows[0] = {
      ...api.ticketRows[0],
      'unread_count': 1,
      'last_message': 'Javob',
      'last_message_at': reply,
      'updated_at': reply,
    };
    socket.frames.add({'event': 'support.ticket_message', 'ticket_id': 't1'});
    await waitTimers(const Duration(milliseconds: 450));
    final row = c.read(supportTicketsProvider).value!.items.single;
    expect(row.lastMessage, 'Javob');
    expect(row.unreadCount, 1);
  });
}
