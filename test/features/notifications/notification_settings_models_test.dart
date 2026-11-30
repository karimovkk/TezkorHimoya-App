import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category_counts.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_prefs.dart';

void main() {
  group('NotificationCategoryCounts.fromJson', () {
    test('flat dict', () {
      final c = NotificationCategoryCounts.fromJson({'orders': 2, 'documents': '1', 'chat': 4, 'unknown': 9});
      expect(c.of(NotificationCategory.orders), 2);
      expect(c.of(NotificationCategory.documents), 1);
      expect(c.of(NotificationCategory.chat), 4);
      expect(c.of(NotificationCategory.system), 0);
      expect(c.total, 7);
    });

    test('list of rows, also under items/categories', () {
      final top = NotificationCategoryCounts.fromJson([
        {'category': 'Documents', 'count': 3},
        {'name': 'system', 'unread': 1},
        {'key': 'nope', 'value': 5},
      ]);
      expect(top.of(NotificationCategory.documents), 3);
      expect(top.of(NotificationCategory.system), 1);
      expect(top.total, 4);
      final nested = NotificationCategoryCounts.fromJson({
        'categories': [
          {'key': 'chat', 'unread_count': 2},
        ],
      });
      expect(nested.of(NotificationCategory.chat), 2);
      expect(const NotificationCategoryCounts.empty().total, 0);
    });
  });

  group('NotificationPrefs.fromJson', () {
    test('flat keys first, then channels, then events/categories', () {
      final p = NotificationPrefs.fromJson({
        'push': true,
        'sms': 'off',
        'channels': {
          'push': false,
          'telegram': {'enabled': 'on'},
          'email': 1,
        },
        'events': {'orders': 'yes', 'messages': 'maybe'},
      });
      expect(p[NotificationPrefKey.push], isTrue);
      expect(p[NotificationPrefKey.sms], isFalse);
      expect(p[NotificationPrefKey.telegram], isTrue);
      expect(p[NotificationPrefKey.email], isTrue);
      expect(p[NotificationPrefKey.orders], isTrue);
      // Tushunarsiz qiymat — yo'q hisoblanadi.
      expect(p[NotificationPrefKey.messages], isFalse);
    });

    test('categories map is the events fallback; withValue changes one key', () {
      final p = NotificationPrefs.fromJson({
        'categories': {'messages': 'enabled'},
      });
      expect(p[NotificationPrefKey.messages], isTrue);
      final q = p.withValue(NotificationPrefKey.messages, false);
      expect(q[NotificationPrefKey.messages], isFalse);
      expect(p[NotificationPrefKey.messages], isTrue);
      expect(NotificationPrefKey.values.where((k) => k.isChannel).map((k) => k.name), [
        'push',
        'sms',
        'telegram',
        'email',
      ]);
      expect(NotificationPrefKey.values.where((k) => !k.isChannel).map((k) => k.name), ['orders', 'messages']);
    });
  });
}
