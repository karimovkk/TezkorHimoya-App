import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calendar/calendar_settings.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

/// Oy varag'i: [month] ning 1-sanasidan oldingi (yoki o'sha) hafta boshidan
/// ([weekStart] — `DateTime.monday` yoki `DateTime.sunday`) boshlab doim
/// 6 hafta (42 kun) — bosh sahifa va "Kalendar" sahifasidagi daftar bir xil,
/// varaqlar bir xil balandlikda.
List<DateTime> calendarGridOf(DateTime month, {int weekStart = DateTime.monday}) {
  final first = DateTime(month.year, month.month);
  final lead = (first.weekday - weekStart) % 7;
  final start = DateTime(first.year, first.month, first.day - lead);
  return [for (var i = 0; i < 42; i++) DateTime(start.year, start.month, start.day + i)];
}

/// Ikkala hafta boshi uchun ham yetadigan oraliq (dushanbali va yakshanbali
/// varaqlarning birlashmasi): voqealar bir marta o'qiladi, sozlama
/// o'zgarganda qayta so'ralmaydi.
({DateTime from, DateTime to}) calendarPageSpanOf(DateTime month) {
  final mon = calendarGridOf(month);
  final sun = calendarGridOf(month, weekStart: DateTime.sunday);
  final from = mon.first.isBefore(sun.first) ? mon.first : sun.first;
  final last = mon.last.isAfter(sun.last) ? mon.last : sun.last;
  return (from: from, to: DateTime(last.year, last.month, last.day, 23, 59, 59));
}

/// ISO hafta raqami (dushanbadan boshlanadigan hafta; 1-hafta — yilning
/// birinchi payshanbasi bor hafta).
int isoWeekOf(DateTime day) {
  // UTC — yozgi vaqt kun farqini buzmasin.
  final d = DateTime.utc(day.year, day.month, day.day);
  final thursday = d.add(Duration(days: DateTime.thursday - d.weekday));
  return thursday.difference(DateTime.utc(thursday.year)).inDays ~/ 7 + 1;
}

/// Bosh sahifa kalendari (advokat/yurist, 2026-11-23) uchun oy varag'idagi voqeali kunlar: kalendar bo'limi bilan
/// bir xil manba — `GET /calendar-events?from&to` (varaq oralig'i, UTC). Bo'limni import qilmaslik uchun faqat
/// boshlanish vaqti o'qiladi; kun — sozlamadagi vaqt mintaqasida ([calendarZoneProvider]). Kalit — mahalliy kun
/// (soatsiz), qiymat — voqealar soni. O'qib bo'lmasa — bo'sh (karta baribir chiziladi, nuqtasiz). Faqat o'qish.
final calendarMonthMarksProvider = FutureProvider.autoDispose.family<Map<DateTime, int>, DateTime>((ref, month) async {
  final span = calendarPageSpanOf(month);
  final zone = ref.watch(calendarZoneProvider);
  try {
    final body = await ref
        .read(apiClientProvider)
        .get(
          '/calendar-events',
          query: {'from': zone.toUtc(span.from).toIso8601String(), 'to': zone.toUtc(span.to).toIso8601String()},
        );
    final out = <DateTime, int>{};
    for (final e in listFrom(body, const ['items', 'data', 'events'])) {
      final start = dateOf(pick(dict(e), const ['starts_at', 'start_at', 'startsAt', 'start']));
      if (start == null) continue;
      final day = zone.dayOf(start);
      out[day] = (out[day] ?? 0) + 1;
    }
    return out;
  } catch (_) {
    return const {};
  }
});
