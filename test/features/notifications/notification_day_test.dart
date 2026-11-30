import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_day.dart';

NotificationItem _at(String id, DateTime? at) => NotificationItem.fromJson({
      'id': id,
      'title': 't',
      'body': 'b',
      'kind': 'in_app',
      'created_at': at?.toUtc().toIso8601String(),
    });

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));
  final now = DateTime(2026, 11, 14, 10, 30);

  test('items are grouped by local day, order kept; undated items form their own group', () {
    final groups = groupNotificationsByDay([
      _at('a', DateTime(2026, 11, 14, 9, 0)),
      _at('b', DateTime(2026, 11, 14, 0, 5)),
      _at('c', DateTime(2026, 11, 13, 23, 59)),
      _at('d', null),
    ]);
    expect(groups.map((g) => g.items.map((i) => i.id).toList()), [
      ['a', 'b'],
      ['c'],
      ['d'],
    ]);
    expect(groups.first.day, DateTime(2026, 11, 14));
    expect(groups.last.day, isNull);
  });

  test('day labels: today, yesterday, a date, and "earlier" for undated rows', () {
    expect(notificationDayLabel(l, DateTime(2026, 11, 14), 'uz', now), l.notificationsToday);
    expect(notificationDayLabel(l, DateTime(2026, 11, 13), 'uz', now), l.notificationsYesterday);
    expect(notificationDayLabel(l, null, 'uz', now), l.notificationsEarlier);
    // Boshqa kun — sana (intl ma'lumoti yuklanmagan bo'lsa ham bo'sh emas).
    final other = notificationDayLabel(l, DateTime(2026, 11, 10), 'uz', now);
    expect(other, isNotEmpty);
    expect(other, isNot(l.notificationsToday));
    expect(other, isNot(l.notificationsYesterday));
  });

  test('yesterday across a month boundary', () {
    expect(notificationDayLabel(l, DateTime(2026, 11, 30), 'uz', DateTime(2026, 12, 1, 8)), l.notificationsYesterday);
  });
}
