import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/realtime/badges.dart';

import '../helpers/real_timers.dart';
import 'doc_requests/doc_requests_fakes.dart' show DrClientSession, DrFakeApi, DrSocket, drOverrides;

// Qo'ng'iroqcha hisoblagichi (2026-11-21): socket bir hodisani ikki marta
// bersa (qayta ulanish, ikki kanal) va unda `unread_count` bo'lmasa, son ikki
// marta o'zgarmaydi — bildirishnoma id'si bo'yicha bir marta (oxirgi 50 ta).
// Tarmoqqa hech narsa chiqmaydi: ApiClient soxta.

const _count = 'GET /notifications/unread-count';

void main() {
  late DrSocket socket;
  late DrFakeApi api;

  Future<ProviderContainer> start({int count = 0}) async {
    socket = DrSocket();
    api = DrFakeApi({
      _count: (_) => {'count': count},
    });
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: drOverrides(api, socket: socket, session: DrClientSession.new),
    );
    addTearDown(c.dispose);
    c.listen(badgesProvider, (_, _) {});
    await _settle();
    return c;
  }

  int unread(ProviderContainer c) => c.read(badgesProvider).notifications;

  test('first load reads the server count', () async {
    final c = await start(count: 4);
    expect(api.count(_count), 1);
    expect(unread(c), 4);
  });

  test('notification.created without a count: the same id twice counts once', () async {
    final c = await start(count: 2);
    socket.emit({
      'event': 'notification.created',
      'notification': {'id': 'n1', 'title': 'Buyurtma qabul qilindi'},
    });
    socket.emit({
      'event': 'notification.created',
      'notification': {'id': 'n1', 'title': 'Buyurtma qabul qilindi'},
    });
    await _settle();
    expect(unread(c), 3);

    // Boshqa id — yana +1; qator kadrning o'zida yoki `data` ichida ham taniladi.
    socket.emit({'event': 'notification.created', 'id': 'n2'});
    socket.emit({'event': 'notification.created', 'id': 'n2'});
    socket.emit({
      'event': 'notification.created',
      'data': {
        'notification': {'id': 'n3'},
      },
    });
    socket.emit({
      'event': 'notification.created',
      'data': {
        'notification': {'id': 'n3'},
      },
    });
    await _settle();
    expect(unread(c), 5);
  });

  test('the server count wins; a later duplicate without it is dropped', () async {
    final c = await start(count: 1);
    socket.emit({
      'event': 'notification.created',
      'unread_count': 7,
      'notification': {'id': 'n9'},
    });
    await _settle();
    expect(unread(c), 7);
    socket.emit({
      'event': 'notification.created',
      'notification': {'id': 'n9'},
    });
    await _settle();
    expect(unread(c), 7);
  });

  test('a row without an id cannot be matched — it still counts', () async {
    final c = await start();
    socket.emit({
      'event': 'notification.created',
      'notification': {'title': 'Yangi xabar'},
    });
    socket.emit({
      'event': 'notification.created',
      'notification': {'title': 'Yangi xabar'},
    });
    await _settle();
    expect(unread(c), 2);
  });

  test('notification.read without a count: the same id twice lowers once; read_all — zero', () async {
    final c = await start(count: 5);
    socket.emit({'event': 'notification.read', 'notification_id': 'n1'});
    socket.emit({'event': 'notification.read', 'notification_id': 'n1'});
    socket.emit({
      'event': 'notification.read',
      'data': {'notification_id': 'n2'},
    });
    await _settle();
    expect(unread(c), 3);
    socket.emit({'event': 'notifications.read_all'});
    await _settle();
    expect(unread(c), 0);
  });

  test('only the last ${BadgesController.dedupWindow} ids are remembered', () async {
    final c = await start();
    for (var i = 0; i <= BadgesController.dedupWindow; i++) {
      socket.emit({
        'event': 'notification.created',
        'notification': {'id': 'n$i'},
      });
    }
    await _settle();
    expect(unread(c), BadgesController.dedupWindow + 1);
    // Eng eskisi (n0) unutildi — takrori yana sanaladi; yaqindagisi (n50) — yo'q.
    socket.emit({
      'event': 'notification.created',
      'notification': {'id': 'n${BadgesController.dedupWindow}'},
    });
    socket.emit({
      'event': 'notification.created',
      'notification': {'id': 'n0'},
    });
    await _settle();
    expect(unread(c), BadgesController.dedupWindow + 2);
  });

  test('a reconnect re-reads the server count', () async {
    final c = await start(count: 1);
    api.routes[_count] = (_) => {'unread_count': 6};
    socket.reconnect();
    await _settle();
    expect(api.count(_count), 2);
    expect(unread(c), 6);
  });
}

/// So'rov zanjiri tugashini kutadi — jarayon sekinlashganda ham ([waitTimers]:
/// birinchi test JIT kompilyatsiyasi bilan 5 ms dan uzoq turadi).
Future<void> _settle() => waitTimers(const Duration(milliseconds: 5));
