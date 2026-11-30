import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notification_fold.dart';
import 'package:tezkor_himoya_app/features/notifications/logic/notifications_page.dart';

NotificationItem row(String id, String kind, String at, {Map<String, dynamic>? data, bool read = false, String? title}) =>
    NotificationItem.fromJson({
      'id': id,
      'title': title ?? 'Yangi xabar',
      'body': 'Salom',
      'kind': kind,
      // Yetkazish holati faqat aniq `channel` bo'lsa o'qiladi (`kind` emas).
      'channel': kind,
      'read': read,
      'data': data ?? {'event': 'secure_chat_message', 'room_id': 'r-1'},
      'created_at': at,
      'status': 'sent',
    });

void main() {
  group('foldNotifications', () {
    test('per-channel rows of one event become one item represented by in_app', () {
      final items = foldNotifications([
        row('n-push', 'push', '2026-11-12T10:00:05Z'),
        row('n-app', 'in_app', '2026-11-12T10:00:00Z'),
        row('n-tg', 'telegram', '2026-11-12T10:00:40Z', read: true),
      ]);
      expect(items, hasLength(1));
      final item = items.single;
      expect(item.id, 'n-app');
      expect(item.ids, ['n-push', 'n-app', 'n-tg']);
      expect(item.channels, ['push', 'in_app', 'telegram']);
      expect(item.read, isFalse);
      expect(item.createdAt, DateTime.utc(2026, 11, 12, 10));
      expect(item.category, NotificationCategory.chat);
      expect(item.deliveries.map((d) => d.channel), containsAll(['push', 'in_app', 'telegram']));
    });

    test('different payload, outside the window, or the same channel twice stay apart', () {
      final items = foldNotifications([
        row('a', 'in_app', '2026-11-12T10:00:00Z'),
        row('b', 'in_app', '2026-11-12T10:00:10Z'),
        row('c', 'push', '2026-11-12T10:00:10Z', data: {'event': 'secure_chat_message', 'room_id': 'r-2'}),
        row('d', 'telegram', '2026-11-12T10:05:00Z'),
      ]);
      expect(items.map((i) => i.ids), [
        ['a'],
        ['b'],
        ['c'],
        ['d'],
      ]);
    });

    test('rows without an event fold by title and body; all read means read', () {
      final items = foldNotifications([
        row('x1', 'in_app', '2026-11-12T10:00:00Z', data: {}, title: 'Tizim yangilandi', read: true),
        row('x2', 'email', '2026-11-12T10:00:30Z', data: {}, title: 'Tizim yangilandi', read: true),
      ]);
      expect(items.single.ids, ['x1', 'x2']);
      expect(items.single.read, isTrue);
    });

    test('rows without a time never fold', () {
      final a = NotificationItem.fromJson({'id': 'a', 'kind': 'in_app', 'title': 'T'});
      final b = NotificationItem.fromJson({'id': 'b', 'kind': 'push', 'title': 'T'});
      expect(foldNotifications([a, b]), hasLength(2));
    });
  });

  test('NotificationsPage refolds on new rows and keeps the raw offset', () {
    final page = NotificationsPage(
      rows: [row('n-app', 'in_app', '2026-11-12T10:00:00Z')],
      rawOffset: 1,
      hasMore: false,
    );
    final next = page.withRows([...page.rows, row('n-tg', 'telegram', '2026-11-12T10:00:20Z')]);
    expect(next.items.single.ids, ['n-app', 'n-tg']);
    expect(next.rawOffset, 1);
    expect(next.hasUnread, isTrue);
    final loading = next.copyWith(loadingMore: true);
    expect(loading.loadingMore, isTrue);
    expect(identical(loading.items, next.items), isTrue);
  });

  test('NotificationsPage.nextOffset: unread only counts the raw rows still unread', () {
    final page = NotificationsPage(
      rows: [
        row('n-app', 'in_app', '2026-11-12T10:00:00Z', read: true),
        row('n-tg', 'telegram', '2026-11-12T10:00:20Z', read: true),
        row('n-pay', 'in_app', '2026-11-12T09:00:00Z', data: {'event': 'payment_paid'}),
      ],
      rawOffset: 3,
      hasMore: true,
    );
    // O'qilgan ikki xom qator server "o'qilmaganlar" to'plamidan chiqdi.
    expect(page.nextOffset(unreadOnly: true), 1);
    expect(page.nextOffset(unreadOnly: false), 3);
  });
}
