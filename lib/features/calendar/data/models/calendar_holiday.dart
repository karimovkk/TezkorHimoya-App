import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/calendar/data/models/day_text.dart';

/// Bayram (dam olish) kuni: `GET /calendar/business-hours` → `holidays`
/// (`"YYYY-MM-DD"` yoki `{date|day, title|name}`; web `getBusinessHours`).
/// Nom kelmasa — ekranda umumiy "Bayram kuni".
class CalendarHoliday {
  const CalendarHoliday({required this.day, this.title = ''});

  /// Mahalliy kun (soatsiz).
  final DateTime day;
  final String title;

  /// Ro'yxat → kunlar (noto'g'ri sanalar tashlanadi, takrorlar birlashadi).
  static List<CalendarHoliday> listFromBody(Object? body) {
    final d = dict(body);
    final out = <DateTime, CalendarHoliday>{};
    for (final raw in listFrom(d, const ['holidays'])) {
      final m = dict(raw);
      final text = raw is String ? raw : str(pick(m, const ['date', 'day']));
      final day = dayFromText(text);
      if (day == null) continue;
      final title = raw is String ? '' : str(pick(m, const ['title', 'name', 'label'])).trim();
      final prev = out[day];
      out[day] = CalendarHoliday(day: day, title: title.isNotEmpty ? title : (prev?.title ?? ''));
    }
    final list = out.values.toList()..sort((a, b) => a.day.compareTo(b.day));
    return list;
  }
}
