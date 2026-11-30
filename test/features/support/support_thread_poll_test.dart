import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/support/logic/support_thread_controller.dart';

import 'support_fakes.dart';

/// Socket uzilganda ochiq suhbat so'rab turiladi (web `usePoll`, 12 s).
/// `testWidgets` soxta vaqtda ishlaydi: `tester.pump(d)` soatni [d] ga suradi.
void main() {
  testWidgets('socket down: the open chat is re-read every 12 s until the socket is back or the chat closes',
      (tester) async {
    final api = FakeSupportApi();
    final socket = FakeUserSocket()..setOpen(false);
    final c = ProviderContainer(overrides: supportOverrides(api, socket: socket), retry: (_, _) => null);
    api.details['t1'] = ticketJson('t1', status: 'claimed');
    api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
    final p = supportThreadProvider('t1');
    final sub = c.listen(p, (_, _) {});
    await c.read(p.future);
    int reads() => api.calls.where((x) => x.startsWith('messages t1')).length;
    expect(reads(), 1);
    expect(SupportThreadController.pollEvery, const Duration(seconds: 12));

    await tester.pump(const Duration(seconds: 11));
    expect(reads(), 1);
    // Operator javob yozdi: socket yo'q, lekin navbatdagi so'rovda ko'rinadi.
    api.messageRows['t1']!.add(messageJson('m2', 't1', 'Javob', at: '2026-11-10T09:06:00Z'));
    await tester.pump(const Duration(seconds: 1));
    expect(reads(), 2);
    expect(c.read(p).value!.messages.last.content, 'Javob');
    await tester.pump(const Duration(seconds: 12));
    expect(reads(), 3);

    // Socket ulandi — so'rab turish to'xtaydi.
    socket.setOpen(true);
    await tester.pump(const Duration(seconds: 36));
    expect(reads(), 3);

    // Yana uzildi — qayta boshlanadi.
    socket.setOpen(false);
    await tester.pump(const Duration(seconds: 12));
    expect(reads(), 4);

    // Suhbat yakunlandi — to'xtaydi.
    api.details['t1'] = ticketJson('t1', status: 'closed');
    await tester.pump(const Duration(seconds: 12));
    expect(reads(), 5);
    expect(c.read(p).value!.ticket.isClosed, isTrue);
    await tester.pump(const Duration(seconds: 36));
    expect(reads(), 5);

    // Qayta ochildi va socket hali ham uzilgan — yana so'raladi.
    await c.read(p.notifier).reopen('');
    await tester.pump();
    final afterReopen = reads();
    await tester.pump(const Duration(seconds: 12));
    expect(reads(), afterReopen + 1);

    // Ekran yopildi (provider yo'qoldi) — taymer qolmaydi.
    sub.close();
    c.dispose();
    await tester.pump(const Duration(seconds: 36));
    expect(reads(), afterReopen + 1);
  });

  testWidgets('a slow request is not doubled by the next tick', (tester) async {
    final api = _HangingApi();
    final socket = FakeUserSocket()..setOpen(false);
    final c = ProviderContainer(overrides: supportOverrides(api, socket: socket), retry: (_, _) => null);
    api.details['t1'] = ticketJson('t1', status: 'claimed');
    api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
    final p = supportThreadProvider('t1');
    final sub = c.listen(p, (_, _) {});
    await c.read(p.future);

    // Keyingi so'rov 30 s javob bermaydi: shu orada yangi so'rov ketmaydi.
    api.hang = const Duration(seconds: 30);
    await tester.pump(const Duration(seconds: 12));
    expect(api.started, 2);
    await tester.pump(const Duration(seconds: 12));
    await tester.pump(const Duration(seconds: 12));
    expect(api.started, 2);
    // Javob keldi — keyingi tikda yana so'raladi.
    api.hang = Duration.zero;
    await tester.pump(const Duration(seconds: 12));
    expect(api.started, 3);

    sub.close();
    c.dispose();
    await tester.pump(const Duration(seconds: 30));
  });
}

/// [hang] berilsa, xabarlar javobi shuncha (soxta) vaqt kechikadi.
class _HangingApi extends FakeSupportApi {
  Duration hang = Duration.zero;
  int started = 0;

  @override
  Future<dynamic> messages(String id, {required String order, required int limit, required int offset}) async {
    started++;
    final wait = hang;
    final answer = await super.messages(id, order: order, limit: limit, offset: offset);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    return answer;
  }
}
