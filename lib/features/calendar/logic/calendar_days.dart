import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/calendar/month_marks.dart';

import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/day_text.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_rules.dart';

/// Ko'rinadigan oy (yil va oy, 1–12) — kalendar to'ri va provayder kaliti.
@immutable
class CalendarMonth {
  const CalendarMonth(this.year, this.month);

  /// [d] ning oyi (yil chegarasi to'g'ri normallashadi: 13-oy → keyingi yil yanvar).
  factory CalendarMonth.of(DateTime d) {
    final n = DateTime(d.year, d.month);
    return CalendarMonth(n.year, n.month);
  }

  final int year;
  final int month;

  /// [delta] oy oldinga (manfiy — orqaga).
  CalendarMonth shift(int delta) => CalendarMonth.of(DateTime(year, month + delta));

  /// Oyning 1-kuni (mahalliy, vaqtsiz).
  DateTime get first => DateTime(year, month);

  /// Oydagi kunlar soni.
  int get length => DateTime(year, month + 1, 0).day;

  bool contains(DateTime day) => day.year == year && day.month == month;

  @override
  bool operator ==(Object other) => other is CalendarMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}

/// Kalendar to'ri va kunlar matematikasi (mahalliy vaqtda). Kun — vaqtsiz
/// `DateTime(y, m, d)`; qo'shish konstruktor orqali — oy va yil chegarasi
/// (va yozgi vaqt bo'lgan joylarda ham) to'g'ri.
///
/// [offset] — testlar uchun: mahalliy vaqt o'rniga UTC + [offset]
/// (masalan, Toshkent +5 soat) — kompyuter vaqt mintaqasiga bog'liq emas.
abstract final class CalendarDays {
  /// [t] (UTC yoki mahalliy) qaysi mahalliy kunga tushadi.
  static DateTime dayOf(DateTime t, {Duration? offset}) {
    final l = offset == null ? t.toLocal() : t.toUtc().add(offset);
    return DateTime(l.year, l.month, l.day);
  }

  /// `YYYY-MM-DD`.
  static String keyOf(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  /// `YYYY-MM-DD` (yoki shu bilan boshlanadigan matn) → kun; noto'g'ri bo'lsa null.
  static DateTime? parseKey(String text) => dayFromText(text);

  static DateTime addDays(DateTime day, int n) => DateTime(day.year, day.month, day.day + n);

  static bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  /// Dushanbadan boshlanadigan to'r: 1-sanadan oldingi (yoki o'sha) dushanbadan
  /// oxirgi kundan keyingi (yoki o'sha) yakshanbagacha — 4, 5 yoki 6 hafta.
  static List<DateTime> grid(CalendarMonth m) {
    final first = m.first;
    final lead = (first.weekday - DateTime.monday) % 7;
    final last = DateTime(m.year, m.month, m.length);
    final trail = (DateTime.sunday - last.weekday) % 7;
    final start = addDays(first, -lead);
    return [for (var i = 0; i < lead + m.length + trail; i++) addDays(start, i)];
  }

  /// To'r oralig'i (so'rov uchun): birinchi kunning 00:00 dan oxirgi kunning
  /// 23:59:59 gacha, mahalliy vaqtda.
  static ({DateTime from, DateTime to}) gridRange(CalendarMonth m) {
    final days = grid(m);
    final last = days.last;
    return (from: days.first, to: DateTime(last.year, last.month, last.day, 23, 59, 59));
  }

  /// Daftar varag'i — doim 6 hafta (42 kun) hafta boshidan ([weekStart];
  /// bosh sahifadagi kalendar bilan bir xil — [calendarGridOf]): varaqlar
  /// bir xil balandlikda, oy almashganda ostidagi mazmun sakramaydi.
  static List<DateTime> page(CalendarMonth m, {int weekStart = DateTime.monday}) =>
      calendarGridOf(m.first, weekStart: weekStart);

  /// Varaq oralig'i (so'rov uchun): dushanbali va yakshanbali varaqlarning
  /// birlashmasi ([calendarPageSpanOf]) — hafta boshi sozlamasi o'zgarsa ham
  /// qayta so'ralmaydi, keyingi oyning xira kunlarida ham nuqta bor.
  static ({DateTime from, DateTime to}) pageRange(CalendarMonth m) => calendarPageSpanOf(m.first);

  /// "Ro'yxat" va "Yaqinlashayotgan" oralig'i: bugundan bir yil oldinga.
  static ({DateTime from, DateTime to}) agendaRange(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final end = addDays(today, 366);
    return (from: today, to: DateTime(end.year, end.month, end.day, 23, 59, 59));
  }

  /// Voqea [from]–[to] oralig'ida boshlanadimi (ikkala chegara ham kiradi).
  static bool inRange(CalendarEvent e, DateTime from, DateTime to) {
    final s = e.startsAt;
    return s != null && !s.isBefore(from) && !s.isAfter(to);
  }

  /// Boshlanish vaqti bo'yicha (bir xil bo'lsa — nomi bo'yicha); vaqtsizlar oxirida.
  static List<CalendarEvent> sorted(Iterable<CalendarEvent> events) {
    final out = events.toList();
    out.sort((a, b) {
      final x = a.startsAt;
      final y = b.startsAt;
      if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1;
      final c = x.compareTo(y);
      return c != 0 ? c : a.title.compareTo(b.title);
    });
    return out;
  }

  /// Kunlar bo'yicha guruh (`YYYY-MM-DD` → vaqt tartibidagi voqealar).
  static Map<String, List<CalendarEvent>> byDay(Iterable<CalendarEvent> events, {Duration? offset}) {
    final out = <String, List<CalendarEvent>>{};
    for (final e in sorted(events)) {
      final s = e.startsAt;
      if (s == null) continue;
      (out[keyOf(dayOf(s, offset: offset))] ??= []).add(e);
    }
    return out;
  }

  /// "Yaqinlashayotgan": bugundan boshlab (bugungi o'tganlari ham — web
  /// kabi), bekor qilinganlarsiz, vaqt tartibida, ko'pi bilan [limit] ta.
  static List<CalendarEvent> upcoming(Iterable<CalendarEvent> events, DateTime now, {int limit = 8, Duration? offset}) {
    final today = offset == null ? DateTime(now.year, now.month, now.day) : dayOf(now, offset: offset);
    final out = <CalendarEvent>[];
    for (final e in sorted(events)) {
      final s = e.startsAt;
      if (s == null || CalendarRules.cancelled(e)) continue;
      if (dayOf(s, offset: offset).isBefore(today)) continue;
      out.add(e);
      if (out.length >= limit) break;
    }
    return out;
  }
}
