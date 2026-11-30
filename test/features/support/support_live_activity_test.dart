import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_live_activity.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_live_content.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_new_ticket_controller.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_thread_controller.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_tickets_controller.dart';

import '../../helpers/fake_live_activity.dart';
import '../../helpers/real_timers.dart';
import 'support_fakes.dart';

/// Yakunlash muddati va qurilma sozlamasi ham yoziladi.
class _Live extends FakeLiveActivityService {
  final dismissals = <String, Duration>{};

  /// Har yangi ochilishdagi sarlavha (qayta yaratilgani ham).
  final created = <String, LiveHeader>{};
  bool allowed = true;

  @override
  Future<bool> supported() async => allowed;

  @override
  Future<bool> show(
    LiveHeader header,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) async {
    final k = FakeLiveActivityService.key(header.kind, header.refId);
    final fresh = !open.containsKey(k);
    final ok = await super.show(header, content, alert: alert, staleAt: staleAt, relevance: relevance);
    if (ok && fresh) created[k] = header;
    return ok;
  }

  @override
  Future<void> end(LiveKind kind, String refId, {LiveContent? last, Duration dismissAfter = Duration.zero}) async {
    dismissals[FakeLiveActivityService.key(kind, refId)] = dismissAfter;
    await super.end(kind, refId, last: last, dismissAfter: dismissAfter);
  }
}

/// Til sozlamasi o'rniga: testda almashtiriladi (`Prefs` siz).
class _SwitchLocale extends LocaleController {
  @override
  Locale build() => const Locale('uz');

  void use(Locale locale) => state = locale;
}

void main() {
  late FakeSupportApi api;
  late FakeUserSocket socket;
  late _Live live;
  final l = lookupAppLocalizations(const Locale('uz'));
  const k = 'support:t1';

  ProviderContainer make() {
    api = FakeSupportApi();
    socket = FakeUserSocket();
    live = _Live();
    final c = ProviderContainer(
      overrides: supportOverrides(api, socket: socket, live: live),
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    return c;
  }

  SupportLiveActivity tracker(ProviderContainer c) => c.read(supportLiveActivityProvider.notifier);

  SupportTicket ticket(Map<String, dynamic> json) => SupportTicket.fromJson(json);

  /// Socket hodisasi va kuzatuvchining 300 ms kutishi (+ so'rov).
  Future<void> event(String name, String id, {int wait = 380}) async {
    socket.frames.add({'event': name, 'ticket_id': id});
    await waitTimers(Duration(milliseconds: wait));
  }

  int reads(String id) => api.calls.where((x) => x == 'ticket $id').length;

  LiveContent? shown(String id) => live.contentOf(LiveKind.support, id);

  test('a new ticket opens a waiting activity without an alert', () async {
    final c = make();
    c.listen(supportNewTicketProvider, (_, _) {});
    final t = await c.read(supportNewTicketProvider.notifier).submit('Tarifni qanday almashtiraman?');
    await settle();
    expect(t?.id, 't-new');
    expect(live.log, ['show support:t-new']);
    expect(live.alerts, isEmpty);
    final h = live.headers['support:t-new']!;
    expect(h.route, '/support/t-new');
    expect(h.steps, ['Yuborildi', 'Operator ulandi', 'Hal qilindi']);
    final s = shown('t-new')!;
    expect(s.phase, SupportLivePhase.waiting);
    expect(s.subtitle, 'SUP-0099');
    expect(s.startedAt, t!.createdAt);
    expect(tracker(c).isTracking('t-new'), isTrue);
  });

  test('nothing is shown when Live Activities are off on the device', () async {
    final c = make();
    live.allowed = false;
    await tracker(c).track(ticket(ticketJson('t1')));
    expect(live.log, isEmpty);
    expect(tracker(c).isTracking('t1'), isFalse);
  });

  test('an operator claim (socket) updates the activity with an alert', () async {
    final c = make();
    await tracker(c).track(ticket(ticketJson('t1', workId: 'SUP-0012')));
    expect(live.log, ['show support:t1']);

    // Boshqa murojaat va boshqa turdagi hodisa — so'rov ketmaydi.
    socket.frames.add({'event': 'support.ticket_message', 'ticket_id': 'other'});
    await event('secure_chat.message_created', 't1');
    expect(api.calls, isEmpty);

    api.details['t1'] = ticketJson('t1', status: 'claimed', workId: 'SUP-0012', operatorName: 'Nodira Karimova');
    socket.frames.add({
      'event': 'support.ticket_claimed',
      'ticket': {'id': 't1'},
    });
    await waitTimers(const Duration(milliseconds: 380));
    expect(reads('t1'), 1);
    final s = shown('t1')!;
    expect(s.phase, SupportLivePhase.claimed);
    expect(s.person, 'Nodira Karimova');
    expect(s.step, 1);
    expect(live.alerts[k]!.title, 'Operator ulandi');
    expect(live.alerts[k]!.body, 'Nodira Karimova · SUP-0012');
    expect(live.log, ['show support:t1', 'update support:t1']);
  });

  test('a new operator reply shows the unread count with an alert; an unchanged state does not alert', () async {
    final c = make();
    final claimed = ticketJson('t1', status: 'claimed', workId: 'SUP-0012', operatorName: 'Nodira Karimova');
    await tracker(c).track(ticket(claimed));

    api.details['t1'] = {...claimed, 'unread_count': 2, 'updated_at': '2026-11-10T09:10:00Z'};
    await event('support.ticket_message', 't1');
    var s = shown('t1')!;
    expect(s.phase, SupportLivePhase.replied);
    expect(s.count, 2);
    expect(s.title, 'Operator javob berdi');
    expect(live.alerts[k]!.title, 'Operator javob berdi');

    live.alerts.clear();
    await event('support.ticket_message', 't1');
    expect(reads('t1'), 2);
    expect(live.alerts, isEmpty);

    api.details['t1'] = {...claimed, 'unread_count': 3, 'updated_at': '2026-11-10T09:12:00Z'};
    // `notification.created` ichidagi yordam hodisasi ham.
    socket.frames.add({
      'event': 'notification.created',
      'notification': {
        'data': {'event': 'support.ticket_message', 'ticket_id': 't1'},
      },
    });
    await waitTimers(const Duration(milliseconds: 380));
    s = shown('t1')!;
    expect(s.count, 3);
    expect(live.alerts[k]!.title, 'Operator javob berdi');
  });

  test('closing ends the activity with an alert; the final state stays 10 minutes', () async {
    final c = make();
    await tracker(c).track(ticket(ticketJson('t1', status: 'claimed', operatorName: 'Nodira Karimova')));
    api.details['t1'] = ticketJson('t1', status: 'resolved', operatorName: 'Nodira Karimova');
    await event('support.ticket_closed', 't1');
    expect(live.log, ['show support:t1', 'update support:t1', 'end support:t1']);
    expect(live.alerts[k]!.title, 'Murojaat yakunlandi');
    expect(live.ended[k]!.phase, SupportLivePhase.closed);
    expect(live.ended[k]!.step, 2);
    expect(live.dismissals[k], const Duration(minutes: 10));
    expect(live.open, isEmpty);
    expect(tracker(c).isTracking('t1'), isFalse);

    // Yakunlangani endi kuzatilmaydi.
    await event('support.ticket_message', 't1');
    expect(reads('t1'), 1);
  });

  test('events are debounced; a reconnect re-reads every tracked ticket', () async {
    final c = make();
    for (final id in ['t1', 't2']) {
      api.details[id] = ticketJson(id);
      await tracker(c).track(ticket(api.details[id]!));
    }
    // Hodisalar ketma-ket (10 ms) — kutish oynasi (300 ms) ichida; yuklangan mashinada ham bir o'qish.
    for (var i = 0; i < 3; i++) {
      socket.frames.add({'event': 'support.ticket_message', 'ticket_id': 't1'});
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await waitTimers(const Duration(milliseconds: 380));
    expect(reads('t1'), 1);
    expect(reads('t2'), 0);

    socket.reconnects.add(null);
    await waitTimers(const Duration(milliseconds: 380));
    expect(reads('t1'), 2);
    expect(reads('t2'), 1);
  });

  test('a ticket that is gone ends its activity; a swiped-away one stops being tracked', () async {
    final c = make();
    await tracker(c).track(ticket(ticketJson('t1')));
    await tracker(c).track(ticket(ticketJson('t2')));

    // `GET /support/tickets/t1` → 404.
    await event('support.ticket_message', 't1');
    expect(live.log.last, 'end support:t1');
    expect(tracker(c).isTracking('t1'), isFalse);

    // Foydalanuvchi ekran qulfidan surib yopdi: yangilanmaydi va unutiladi.
    live.open.remove('support:t2');
    api.details['t2'] = ticketJson('t2', status: 'claimed');
    await event('support.ticket_claimed', 't2');
    expect(tracker(c).isTracking('t2'), isFalse);
    await event('support.ticket_message', 't2');
    expect(reads('t2'), 1);
  });

  test('resume adopts open activities after a restart: no alert, closed ones end', () async {
    final c = make();
    // Oldingi ishga tushishdan qolganlar (kuzatuvchi ularni bilmaydi).
    await live.show(supportLiveHeader(l, 't7'), const LiveContent(phase: 'waiting', title: 'Operator kutilmoqda'));
    await live.show(supportLiveHeader(l, 't8'), const LiveContent(phase: 'claimed', title: 'Operator ulandi'));
    await live.show(
      const LiveHeader(kind: LiveKind.urgent, refId: 'u1', appName: 'Tezkor Himoya', headline: 'Tezkor advokat'),
      const LiveContent(phase: 'searching', title: 'Advokat qidirilmoqda'),
    );
    live.log.clear();
    final claimed = ticketJson('t7', status: 'claimed', operatorName: 'Nodira Karimova', unread: 1);
    api.details['t7'] = claimed;
    api.details['t8'] = ticketJson('t8', status: 'closed');

    final t = tracker(c);
    expect(t.isTracking('t7'), isFalse);
    await Future.wait([t.resume(), t.resume()]);
    expect(api.calls, unorderedEquals(['ticket t7', 'ticket t8']));
    expect(shown('t7')!.phase, SupportLivePhase.replied);
    expect(shown('t7')!.count, 1);
    expect(live.ended['support:t8']!.phase, SupportLivePhase.closed);
    expect(live.dismissals['support:t8'], const Duration(minutes: 10));
    expect(live.alerts, isEmpty);
    expect(live.open.keys, unorderedEquals(['support:t7', 'urgent:u1']));
    expect(t.isTracking('t7'), isTrue);

    // Endi kuzatiladi: keyingi javob e'tibor tortadi.
    api.details['t7'] = {...claimed, 'unread_count': 2, 'updated_at': '2026-11-10T09:30:00Z'};
    await event('support.ticket_message', 't7');
    expect(shown('t7')!.count, 2);
    expect(live.alerts['support:t7']!.title, 'Operator javob berdi');
  });

  test('resume forgets swiped-away activities; signed out — nothing; signing out clears tracking', () async {
    final c = make();
    await tracker(c).track(ticket(ticketJson('t1')));
    live.open.remove(k);
    await tracker(c).resume();
    expect(tracker(c).isTracking('t1'), isFalse);
    expect(api.calls, isEmpty);

    await tracker(c).track(ticket(ticketJson('t2')));
    expect(tracker(c).isTracking('t2'), isTrue);
    (c.read(sessionProvider.notifier) as FakeClientSession).signOutLocally();
    await settle();
    expect(tracker(c).isTracking('t2'), isFalse);
    await tracker(c).resume();
    await tracker(c).track(ticket(ticketJson('t3')));
    expect(api.calls, isEmpty);
    expect(live.open.containsKey('support:t3'), isFalse);
  });

  test('an open chat counts as read: no alert or count; after leaving, a stale count stays hidden', () async {
    final c = make();
    const op = 'Nodira Karimova';
    api.details['t1'] = ticketJson('t1');
    api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom', sender: 'me', at: '2026-11-10T09:00:00Z')];
    await tracker(c).track(ticket(api.details['t1']!));
    final p = supportThreadProvider('t1');
    final sub = c.listen(p, (_, _) {});
    await c.read(p.future);

    // Operator ulandi va javob yozdi, suhbat ekranda ochiq. Kuzatuvchi 300 ms
    // da o'qiydi, yozishma 400 ms da yangilanadi — oradagi holat ham "o'qilgan".
    api.messageRows['t1']!.add(messageJson('m2', 't1', 'Javob', at: '2026-11-10T09:05:00Z'));
    api.details['t1'] = ticketJson('t1', status: 'claimed', operatorName: op, unread: 1, at: '2026-11-10T09:05:00Z');
    await event('support.ticket_message', 't1', wait: 350);
    expect(shown('t1')!.phase, SupportLivePhase.claimed);
    expect(shown('t1')!.count, 0);
    await waitTimers(const Duration(milliseconds: 110));
    expect(reads('t1'), 3);
    expect(shown('t1')!.phase, SupportLivePhase.claimed);
    expect(shown('t1')!.count, 0);
    expect(live.alerts, isEmpty);

    // Suhbat yopildi. Server hali eski sonni beradi — ko'rilgan javob "yangi" emas.
    sub.close();
    await settle();
    await event('support.ticket_message', 't1');
    expect(shown('t1')!.count, 0);
    expect(live.alerts, isEmpty);

    // Ko'rilganidan keyingi javob — o'qilmagan, e'tibor tortiladi.
    api.details['t1'] = ticketJson('t1', status: 'claimed', operatorName: op, unread: 2, at: '2026-11-10T09:20:00Z');
    await event('support.ticket_message', 't1');
    expect(shown('t1')!.phase, SupportLivePhase.replied);
    expect(shown('t1')!.count, 2);
    expect(live.alerts[k]!.title, 'Operator javob berdi');
  });

  test('opening a chat does not start an activity; writing in it does (waiting for a reply)', () async {
    final c = make();
    api.details['t1'] = ticketJson('t1', status: 'claimed', operatorName: 'Dilshod');
    api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom')];
    final p = supportThreadProvider('t1');
    c.listen(p, (_, _) {});
    await c.read(p.future);
    await settle();
    expect(live.log, isEmpty);

    await c.read(p.notifier).send('Rahmat');
    await settle();
    expect(live.log.first, 'show support:t1');
    expect(shown('t1')!.phase, SupportLivePhase.claimed);
    expect(shown('t1')!.person, 'Dilshod');
    expect(live.alerts, isEmpty);
  });

  test('reopening a closed chat starts a waiting activity from the reopen time', () async {
    final c = make();
    api.details['t1'] = ticketJson('t1', status: 'closed');
    api.messageRows['t1'] = [messageJson('m1', 't1', 'Salom', sender: 'me')];
    final p = supportThreadProvider('t1');
    c.listen(p, (_, _) {});
    await c.read(p.future);
    await settle();
    expect(live.log, isEmpty);

    // Server qayta ochish vaqtini `updated_at` ga yozadi (soxta API uni saqlab qoladi).
    api.details['t1'] = {...api.details['t1']!, 'updated_at': '2026-11-14T08:00:00Z'};
    await c.read(p.notifier).reopen('Yana xato');
    await settle();
    expect(live.log.first, 'show support:t1');
    final s = shown('t1')!;
    expect(s.phase, SupportLivePhase.waiting);
    expect(s.startedAt, DateTime.utc(2026, 11, 14, 8));
    expect(live.alerts, isEmpty);
  });

  test('list loads update a tracked activity (claim alerts) but never open one', () async {
    final c = make();
    api.ticketRows.addAll([ticketJson('t1'), ticketJson('t2')]);
    await tracker(c).track(ticket(api.ticketRows.first));
    api.ticketRows[0] = ticketJson('t1', status: 'claimed', operatorName: 'Nodira Karimova');
    c.listen(supportTicketsProvider, (_, _) {});
    await c.read(supportTicketsProvider.future);
    await settle();
    expect(shown('t1')!.phase, SupportLivePhase.claimed);
    expect(live.alerts[k]!.title, 'Operator ulandi');
    expect(live.open.containsKey('support:t2'), isFalse);
    expect(live.log, ['show support:t1', 'update support:t1']);

    // Tortib yangilash: yakunlandi — yopiladi.
    api.ticketRows[0] = ticketJson('t1', status: 'closed', operatorName: 'Nodira Karimova');
    await c.read(supportTicketsProvider.notifier).refresh();
    await settle();
    expect(live.ended[k]!.phase, SupportLivePhase.closed);
    expect(tracker(c).isTracking('t1'), isFalse);
  });

  test('a language switch recreates tracked activities in the new language; a swiped-away one is forgotten', () async {
    api = FakeSupportApi();
    socket = FakeUserSocket();
    live = _Live();
    final c = ProviderContainer(
      overrides: [
        ...supportOverrides(api, socket: socket),
        liveActivityProvider.overrideWithValue(live),
        localeProvider.overrideWith(_SwitchLocale.new),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    await tracker(c)
        .track(ticket(ticketJson('t1', status: 'claimed', workId: 'SUP-0012', operatorName: 'Nodira Karimova')));
    await tracker(c).track(ticket(ticketJson('t2', workId: 'SUP-0013')));
    // Ikkinchisini foydalanuvchi ekran qulfidan surib yopdi.
    live.open.remove('support:t2');

    (c.read(localeProvider.notifier) as _SwitchLocale).use(const Locale('ru'));
    await settle();
    final ru = lookupAppLocalizations(const Locale('ru'));
    expect(live.log, ['show support:t1', 'show support:t2', 'end support:t1', 'show support:t1']);
    expect(live.created[k]!.headline, ru.supportLiveHeadline);
    expect(shown('t1')!.title, ru.supportLiveClaimed);
    expect(shown('t1')!.person, 'Nodira Karimova');
    expect(live.alerts, isEmpty);
    expect(api.calls, isEmpty, reason: 'tarmoqqa chiqmaydi');
    expect(tracker(c).isTracking('t1'), isTrue);
    expect(tracker(c).isTracking('t2'), isFalse);

    // Keyingi hodisa yangi tilda yangilaydi.
    api.details['t1'] = {
      ...ticketJson('t1', status: 'claimed', workId: 'SUP-0012', operatorName: 'Nodira Karimova'),
      'unread_count': 1,
      'updated_at': '2026-11-10T09:10:00Z',
    };
    await event('support.ticket_message', 't1');
    expect(live.log.last, 'update support:t1');
    expect(shown('t1')!.title, ru.supportLiveReplied);
  });
}
