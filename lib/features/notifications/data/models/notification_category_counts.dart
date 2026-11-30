import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'notification_category.dart';

/// Bo'limlar bo'yicha o'qilmaganlar soni (`GET /notifications/categories`).
/// Javob tekis `{orders: 2, ...}` yoki `[{category, count}]` (ro'yxat
/// `items`/`categories`/`data` ichida ham) bo'lishi mumkin.
/// Web: `getNotificationCategoryCounts` (lib/services/notify.ts).
class NotificationCategoryCounts {
  const NotificationCategoryCounts(this.counts);

  const NotificationCategoryCounts.empty() : counts = const {};

  final Map<NotificationCategory, int> counts;

  int of(NotificationCategory c) => c == NotificationCategory.hidden ? 0 : counts[c] ?? 0;

  /// Ko'rsatiladigan bo'limlar bo'yicha jami ([NotificationCategory.hidden] sanalmaydi).
  int get total => counts.entries.where((e) => e.key != NotificationCategory.hidden).fold(0, (a, e) => a + e.value);

  /// Ekranda to'liq yuklangan ro'yxat bilan tuzatish (2026-11-26, egasi: "o'qilgan bo'lsa ham son qolib
  /// ketyapti"): server soni kechikishi yoki umumiy son bo'lishi mumkin. Ro'yxat to'liq yuklangan bo'lsa
  /// ([complete]), ko'rsatilgan bo'limlar ([shown]; null — hammasi) uchun o'qilmaganlar yuklangan qatorlardan
  /// sanaladi. Hammasi o'qilgan bo'lsa, nishon qolmaydi.
  NotificationCategoryCounts withLoaded(
    Iterable<({NotificationCategory category, bool read})> items, {
    required bool complete,
    NotificationCategory? shown,
  }) {
    if (!complete) return this;
    final local = {for (final c in NotificationCategory.values) c: 0};
    for (final i in items) {
      if (!i.read) local[i.category] = local[i.category]! + 1;
    }
    return NotificationCategoryCounts({
      for (final c in NotificationCategory.values) c: shown == null || shown == c ? local[c]! : of(c),
    });
  }

  factory NotificationCategoryCounts.fromJson(Object? raw) {
    final out = {for (final c in NotificationCategory.values) c: 0};
    final j = dict(raw);
    final rows = raw is List ? raw : listOf(pickDefined(j, const ['items', 'categories', 'data']));
    if (rows.isNotEmpty) {
      for (final row in rows) {
        final d = dict(row);
        final cat = NotificationCategory.fromWire(str(pickDefined(d, const ['category', 'name', 'key'])));
        if (cat != null) {
          out[cat] = out[cat]! + numOf(pickDefined(d, const ['unread_count', 'unread', 'count', 'value'])).round();
        }
      }
    } else {
      for (final w in NotificationCategory.wireNames) {
        final cat = NotificationCategory.fromWire(w)!;
        if (j.containsKey(w)) out[cat] = out[cat]! + numOf(j[w]).round();
      }
    }
    return NotificationCategoryCounts(out);
  }
}
