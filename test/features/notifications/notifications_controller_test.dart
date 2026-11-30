import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_prefs.dart';
import 'package:tezkor_himoya_app/features/notifications/data/notifications_repository.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_filter.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_filter_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_prefs_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notifications_controller.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_search.dart';

import 'notifications_fakes.dart';

void main() {
  late FakeNotificationsRepository repo;
  late FakeUserSocket socket;
  late FakeBadges badges;

  ProviderContainer make() {
    repo = FakeNotificationsRepository();
    socket = FakeUserSocket();
    badges = FakeBadges();
    final c = ProviderContainer(
      overrides: [
        sessionProvider.overrideWith(FakeSession.new),
        badgesProvider.overrideWith(() => badges),
        userSocketProvider.overrideWithValue(socket),
        notificationsRepositoryProvider.overrideWithValue(repo),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    return c;
  }

  test('folds channel copies, marks every folded id read and refreshes the badge', () async {
    final c = make();
    final chat = {'event': 'secure_chat_message', 'room_id': 'r-1'};
    repo.rows = [
      row('n-push', 'push', '2026-11-12T10:00:02Z', chat),
      row('n-app', 'in_app', '2026-11-12T10:00:00Z', chat),
      row('n-ord', 'in_app', '2026-11-12T09:00:00Z', {'event': 'order_accepted', 'order_id': 'o-1'}, read: true),
    ];
    c.listen(notificationsProvider, (_, _) {});
    final page = await c.read(notificationsProvider.future);
    expect(page.items.map((i) => i.id), ['n-app', 'n-ord']);
    expect(page.rawOffset, 3);
    expect(page.hasMore, isFalse);

    await c.read(notificationsProvider.notifier).markRead(page.items.first);
    await settle();
    expect(repo.readIds, unorderedEquals(['n-push', 'n-app']));
    expect(c.read(notificationsProvider).value!.items.first.read, isTrue);
    expect(badges.refreshes, 1);
  });

  test('live notification.created is added on top once, read events flip rows', () async {
    final c = make();
    repo.rows = [
      row('n-1', 'in_app', '2026-11-12T09:00:00Z', {'event': 'order_created'}),
    ];
    c.listen(notificationsProvider, (_, _) {});
    await c.read(notificationsProvider.future);

    final created = {
      'event': 'notification.created',
      'unread_count': 6,
      'notification': row('n-2', 'in_app', '2026-11-12T10:00:00Z', {'event': 'document_request_file_ready'}),
    };
    socket.frames.add(created);
    socket.frames.add(created);
    await settle();
    var items = c.read(notificationsProvider).value!.items;
    expect(items.map((i) => i.id), ['n-2', 'n-1']);

    socket.frames.add({'event': 'notification.read', 'notification_id': 'n-2'});
    await settle();
    items = c.read(notificationsProvider).value!.items;
    expect(items.first.read, isTrue);
    expect(items.last.read, isFalse);

    socket.frames.add({'event': 'notifications.read_all'});
    await settle();
    expect(c.read(notificationsProvider).value!.items.every((i) => i.read), isTrue);
  });

  test('category filter reloads from the server and ignores other categories live', () async {
    final c = make();
    repo.rows = [
      row('n-1', 'in_app', '2026-11-12T09:00:00Z', {'event': 'document_request_created'}),
    ];
    c.listen(notificationsProvider, (_, _) {});
    await c.read(notificationsProvider.future);
    c.read(notificationFilterProvider.notifier).setCategory(NotificationCategory.documents);
    c.read(notificationFilterProvider.notifier).setUnreadOnly(true);
    await c.read(notificationsProvider.future);
    expect(repo.pages.last, (NotificationCategory.documents, true, 0));

    socket.frames.add({
      'event': 'notification.created',
      'notification': row('n-chat', 'in_app', '2026-11-12T10:00:00Z', {'event': 'secure_chat_message'}),
    });
    await settle();
    expect(c.read(notificationsProvider).value!.items.map((i) => i.id), ['n-1']);

    // Bo'lim tanlangan: read-all emas, ko'rsatilganlar birma-bir.
    await c.read(notificationsProvider.notifier).markAllShown();
    expect(repo.readAllCalls, 0);
    expect(repo.readIds, ['n-1']);
  });

  test('settlement and promotion rows never reach the list (paging still counts them)', () async {
    final c = make();
    repo.rows = [
      row('h-1', 'in_app', '2026-11-12T09:00:00Z', {'event': 'payment_paid'}),
      row('h-2', 'in_app', '2026-11-12T08:00:00Z', {'event': 'referral_bonus'}),
      row('o-1', 'in_app', '2026-11-12T07:00:00Z', {'event': 'order_accepted', 'order_id': 'o-1'}),
    ];
    c.listen(notificationsProvider, (_, _) {});
    final page = await c.read(notificationsProvider.future);
    expect(page.items.map((i) => i.id), ['o-1']);
    expect(page.rows, hasLength(3));
    expect(page.rawOffset, 3);
  });

  // Qo'ng'iroqcha (server soni) yashirin bo'limni sanamasin: yuklanganda va jonli kelganda ular jimgina
  // o'qilgan deb belgilanadi — har id bir marta, xato e'tiborsiz; so'ng nishon qayta o'qiladi.
  test(
    'hidden-section rows are marked read once (load, refresh, live), errors ignored, then the badge refreshes',
    () async {
      final c = make();
      repo.failRead = true;
      repo.rows = [
        row('h-1', 'in_app', '2026-11-12T09:00:00Z', {'event': 'payment_paid'}),
        row('h-2', 'push', '2026-11-12T08:00:00Z', {'event': 'subscription.trial_ending'}),
        row('h-3', 'in_app', '2026-11-12T07:30:00Z', {'event': 'payout_paid'}, read: true),
        row('o-1', 'in_app', '2026-11-12T07:00:00Z', {'event': 'order_accepted', 'order_id': 'o-1'}),
      ];
      c.listen(notificationsProvider, (_, _) {});
      await c.read(notificationsProvider.future);
      await settle();
      expect(
        repo.readIds,
        unorderedEquals(['h-1', 'h-2']),
        reason: 'only unread hidden rows; the order row stays unread',
      );
      expect(badges.refreshes, 1);
      expect(c.read(notificationsProvider).hasError, isFalse, reason: 'a failed read is silent');

      // Qayta yuklash (server hali o'qilmagan qaytarsa ham) — qayta yuborilmaydi.
      await c.read(notificationsProvider.notifier).refresh();
      await settle();
      expect(repo.readIds, hasLength(2));

      // Jonli kelgan yashirin qator — ro'yxatga emas, o'qilganga.
      repo.failRead = false;
      socket.frames.add({
        'event': 'notification.created',
        'notification': row('h-4', 'in_app', '2026-11-12T10:00:00Z', {'event': 'referral_bonus'}),
      });
      await settle();
      expect(repo.readIds.last, 'h-4');
      expect(c.read(notificationsProvider).value!.items.map((i) => i.id), ['o-1']);
      expect(badges.refreshes, 2);
    },
  );

  test('mark all in the unfiltered view uses read-all; paging counts raw rows', () async {
    final c = make();
    repo.rows = [
      for (var i = 0; i < 25; i++)
        row('n-$i', 'in_app', DateTime.utc(2026, 11, 12, 10).subtract(Duration(minutes: i)).toIso8601String(), {
          'event': 'order_status_changed',
          'order_id': 'o-$i',
        }),
    ];
    c.listen(notificationsProvider, (_, _) {});
    final first = await c.read(notificationsProvider.future);
    expect(first.items, hasLength(20));
    expect(first.hasMore, isTrue);
    await c.read(notificationsProvider.notifier).loadMore();
    final next = c.read(notificationsProvider).value!;
    expect(next.items, hasLength(25));
    expect(next.rawOffset, 25);
    expect(next.hasMore, isFalse);
    expect(repo.pages.last.$3, 20);

    await c.read(notificationsProvider.notifier).markAllShown();
    expect(repo.readAllCalls, 1);
    expect(c.read(badgesProvider).notifications, 0);
    expect(c.read(notificationsProvider).value!.hasUnread, isFalse);
  });

  test('unread only: rows read since loading do not make the next page skip rows', () async {
    final c = make();
    repo.rows = [
      for (var i = 0; i < 25; i++)
        row('n-$i', 'in_app', DateTime.utc(2026, 11, 12, 10).subtract(Duration(minutes: i)).toIso8601String(), {
          'event': 'order_status_changed',
          'order_id': 'o-$i',
        }),
    ];
    c.listen(notificationsProvider, (_, _) {});
    await c.read(notificationsProvider.future);
    c.read(notificationFilterProvider.notifier).setUnreadOnly(true);
    final first = await c.read(notificationsProvider.future);
    expect(first.items, hasLength(20));

    final ctrl = c.read(notificationsProvider.notifier);
    await ctrl.markRead(first.items[0]);
    await ctrl.markRead(first.items[1]);
    await ctrl.loadMore();
    // Ikki qator o'qildi va server to'plamidan chiqdi: offset 20 emas, 18.
    expect(repo.pages.last, (null, true, 18));
    final page = c.read(notificationsProvider).value!;
    expect(page.items.map((i) => i.id), unorderedEquals([for (var i = 0; i < 25; i++) 'n-$i']));
    expect(page.hasMore, isFalse);
  });

  test('while a new filter loads, paging, "mark shown" and live events leave the old list alone', () async {
    final c = make();
    repo.rows = [
      for (var i = 0; i < 40; i++)
        row('o-$i', 'in_app', DateTime.utc(2026, 11, 12, 10).subtract(Duration(minutes: i)).toIso8601String(), {
          'event': 'order_status_changed',
          'order_id': 'o-$i',
        }),
      row('p-1', 'in_app', '2026-11-11T09:00:00Z', {'event': 'document_request_created'}),
    ];
    c.listen(notificationsProvider, (_, _) {});
    await c.read(notificationsProvider.future);
    final ctrl = c.read(notificationsProvider.notifier);
    await ctrl.loadMore();
    expect(c.read(notificationsProvider).value!.rawOffset, 40);

    repo.gate = Completer<void>();
    c.read(notificationFilterProvider.notifier).setCategory(NotificationCategory.documents);
    final next = c.read(notificationsProvider.future);
    expect(c.read(notificationsProvider).isReloading, isTrue);
    final more = ctrl.loadMore();
    final markAll = ctrl.markAllShown();
    socket.frames.add({'event': 'notification.read', 'notification_id': 'o-0'});
    await settle();
    expect(repo.readIds, isEmpty);
    expect(repo.readAllCalls, 0);
    expect(c.read(notificationsProvider).isReloading, isTrue);

    repo.gate!.complete();
    await more;
    await markAll;
    final page = await next;
    expect(page.items.map((i) => i.id), ['p-1']);
    expect(page.hasMore, isFalse);
    // Hujjatlar bo'yicha bitta so'rov: eski filtrning offseti (40) bilan emas.
    expect(repo.pages.where((p) => p.$1 == NotificationCategory.documents), [
      (NotificationCategory.documents, false, 0),
    ]);
  });

  test('preferences: one key per change, reverted on failure', () async {
    final c = make();
    repo.prefs = NotificationPrefs.fromJson({'push': true, 'telegram': false});
    c.listen(notificationPrefsProvider, (_, _) {});
    await c.read(notificationPrefsProvider.future);
    await c.read(notificationPrefsProvider.notifier).toggle(NotificationPrefKey.telegram);
    expect(repo.prefWrites, {'telegram': true});
    expect(c.read(notificationPrefsProvider).value![NotificationPrefKey.telegram], isTrue);

    repo.failPrefs = true;
    await expectLater(c.read(notificationPrefsProvider.notifier).toggle(NotificationPrefKey.push), throwsStateError);
    expect(c.read(notificationPrefsProvider).value![NotificationPrefKey.push], isTrue);
  });

  // ── Qidiruv (2026-11-23, web `NotificationsPanel`): yuklanganlar ichida ──

  group('search', () {
    test('every word must match; case, apostrophe shapes and spaces do not matter', () {
      expect(notificationTextMatches('', ['abc']), isTrue);
      expect(notificationTextMatches('  ', ['abc']), isTrue);
      expect(notificationTextMatches('O‘TDI', ["O'tdi qabul qilindi"]), isTrue);
      expect(notificationTextMatches('qabul   o`tdi', ["O'tdi qabul qilindi"]), isTrue);
      expect(notificationTextMatches("o'tdi rad", ["O'tdi qabul qilindi"]), isFalse);
      expect(normalizeSearchText('  O‘ZBEK  tili  '), "o'zbek tili");
    });

    test('matches the shown title and body (template) and the server text; order is kept', () {
      final l = lookupAppLocalizations(const Locale('uz'));
      final items = [
        NotificationItem.fromJson({
          'id': 'n1',
          'title': 'Server sarlavhasi',
          'body': 'Server matni',
          'kind': 'in_app',
          'data': {'event': 'order_accepted'},
          'created_at': '2026-11-23T09:00:00Z',
        }),
        NotificationItem.fromJson({
          'id': 'n2',
          'title': 'Yangi xabar',
          'body': 'Advokat javob berdi',
          'kind': 'in_app',
          'created_at': '2026-11-23T08:00:00Z',
        }),
      ];
      final shown = l.notificationsEvOrderAcceptedTitle;
      expect(notificationsMatching(l, items, shown.split(' ').first).map((n) => n.id), contains('n1'));
      expect(notificationsMatching(l, items, 'server matni').map((n) => n.id), ['n1']);
      expect(notificationsMatching(l, items, 'advokat').map((n) => n.id), ['n2']);
      expect(notificationsMatching(l, items, ''), hasLength(2));
      expect(notificationsMatching(l, items, 'yo‘q narsa'), isEmpty);
    });

    test('the query lives while the screen is open', () {
      final c = make();
      final sub = c.listen(notificationSearchProvider, (_, _) {});
      addTearDown(sub.close);
      expect(c.read(notificationSearchProvider), '');
      c.read(notificationSearchProvider.notifier).set('advokat');
      expect(c.read(notificationSearchProvider), 'advokat');
      c.read(notificationSearchProvider.notifier).clear();
      expect(c.read(notificationSearchProvider), '');
    });
  });
}
