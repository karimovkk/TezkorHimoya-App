import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';

import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';

/// Elementning kuni (mahalliy sana, vaqtsiz); sana yo'q bo'lsa — null.
DateTime? notificationDay(DateTime? at) {
  if (at == null) return null;
  final d = at.toLocal();
  return DateTime(d.year, d.month, d.day);
}

/// Ro'yxatni kunlar bo'yicha guruhlaydi (tartib saqlanadi: server yangisini
/// birinchi beradi). Sanasiz elementlar — alohida guruh (kun = null).
List<({DateTime? day, List<NotificationItem> items})> groupNotificationsByDay(List<NotificationItem> items) {
  final groups = <({DateTime? day, List<NotificationItem> items})>[];
  for (final item in items) {
    final day = notificationDay(item.createdAt);
    if (groups.isNotEmpty && groups.last.day == day) {
      groups.last.items.add(item);
    } else {
      groups.add((day: day, items: [item]));
    }
  }
  return groups;
}

/// Guruh sarlavhasi: "Bugun", "Kecha", "12 noyabr" (boshqa yil — yil bilan),
/// sanasiz — "Avvalroq".
String notificationDayLabel(AppLocalizations l, DateTime? day, String lang, DateTime now) {
  if (day == null) return l.notificationsEarlier;
  // Kunlar farqi UTC sanalar bilan (soat mintaqasi o'zgarishlari ta'sir qilmasin).
  final today = DateTime.utc(now.year, now.month, now.day);
  final diff = today.difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  if (diff == 0) return l.notificationsToday;
  if (diff == 1) return l.notificationsYesterday;
  // Oy nomi ilova yozuvida (kirill, yangi lotin) — `l.localeName` dan.
  return formatDatePattern(day, day.year == now.year ? 'd MMMM' : 'd MMMM y', dateLocale(lang, l.localeName));
}
