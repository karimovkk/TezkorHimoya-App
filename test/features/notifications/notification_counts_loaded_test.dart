import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_category_counts.dart';

void main() {
  test('unread_count wins over count (count may be the total)', () {
    final c = NotificationCategoryCounts.fromJson([
      {'category': 'orders', 'count': 3, 'unread_count': 0},
    ]);
    expect(c.of(NotificationCategory.orders), 0);
  });

  test('a fully loaded list overrides stale server counts for the shown section', () {
    final server = NotificationCategoryCounts.fromJson({'documents': 1, 'orders': 4});
    final fixed = server.withLoaded(
      [(category: NotificationCategory.documents, read: true)],
      complete: true,
      shown: NotificationCategory.documents,
    );
    expect(fixed.of(NotificationCategory.documents), 0);
    expect(fixed.of(NotificationCategory.orders), 4, reason: 'other sections keep the server count');
    expect(server.withLoaded(const [], complete: false).of(NotificationCategory.orders), 4);
  });

  test('hidden backend sections are never counted (two wire names, one hidden section)', () {
    final flat = NotificationCategoryCounts.fromJson({'payments': 2, 'marketing': 5, 'orders': 1, 'chat': 3});
    expect(flat.of(NotificationCategory.hidden), 0);
    expect(flat.total, 4);
    final rows = NotificationCategoryCounts.fromJson([
      {'category': 'payments', 'unread_count': 2},
      {'category': 'orders', 'unread_count': 1},
    ]);
    expect(rows.total, 1);
  });
}
