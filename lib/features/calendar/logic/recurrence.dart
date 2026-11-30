import 'dart:math' as math;

import 'package:tezkor_himoya_app/core/calendar/calendar_zone.dart';

import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/recurrence_rule.dart';

/// Takrorlanishni yoyish (ko'rsatish uchun; RFC 5545): seriyaning
/// boshlanishi ([start], devor vaqti) va qoidadan oraliqqa tushadigan
/// takrorlar. `COUNT` birinchi takrordan sanaladi va `EXDATE` bilan
/// chiqarilganlar ham sanaladi (RFC: avval qoida, keyin chiqarish); `UNTIL`
/// — shu lahza ham kiradi. Oyda yo'q kun (31-sana, 29-fevral) — o'tkazib
/// yuboriladi (RFC). Hafta boshi — dushanba (`WKST=MO`).
abstract final class Recurrence {
  /// Bitta seriya uchun eng ko'p davr (cheksiz aylanish bo'lmasin).
  static const maxPeriods = 4000;

  /// Devor vaqtining daqiqa kaliti (`EXDATE` solishtirish uchun).
  static int keyOf(DateTime wall) =>
      DateTime(wall.year, wall.month, wall.day, wall.hour, wall.minute).millisecondsSinceEpoch ~/ 60000;

  /// [from]–[to] (devor vaqti, ikkalasi ham kiradi) bilan kesishadigan
  /// takrorlar boshlanishi. [duration] — bitta takror uzunligi, [exdates] —
  /// chiqarilganlar ([keyOf]), [until] — qoidaning `UNTIL` i devor vaqtida.
  static List<DateTime> starts(
    RecurrenceRule rule,
    DateTime start, {
    required DateTime from,
    required DateTime to,
    Duration duration = Duration.zero,
    Set<int> exdates = const {},
    DateTime? until,
  }) {
    final out = <DateTime>[];
    final interval = math.max(1, rule.interval);
    final count = rule.count;
    var produced = 0;
    // Hisob yo'q bo'lsa — oraliqqa yaqin davrdan boshlanadi.
    final first = count == null ? _skip(rule.freq, start, from.subtract(duration), interval) : 0;
    for (var p = first; p < first + maxPeriods; p++) {
      final shift = p * interval;
      if (_anchor(rule.freq, start, shift).isAfter(to)) break;
      for (final c in _period(rule, start, shift)) {
        if (c.isBefore(start)) continue;
        if (until != null && c.isAfter(until)) return out;
        if (c.isAfter(to)) return out;
        produced++;
        if (count != null && produced > count) return out;
        final end = c.add(duration);
        final hits = end.isAfter(from) || !c.isBefore(from);
        if (hits && !exdates.contains(keyOf(c))) out.add(c);
      }
    }
    return out;
  }

  /// Seriyaning hamma takrorlari soni cheklanganmi va oxirgisi qachon (devor vaqti; cheksiz — null).
  static DateTime? lastStart(RecurrenceRule rule, DateTime start, {DateTime? until}) {
    if (rule.count == null && until == null) return null;
    final all = starts(rule, start, from: start, to: until ?? DateTime(start.year + 200), until: until);
    return all.isEmpty ? null : all.last;
  }

  static DateTime _date(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  /// Oraliqdan oldingi davrlar — sakrab o'tiladi (bitta davr zaxira bilan).
  static int _skip(RepeatFreq freq, DateTime start, DateTime from, int interval) {
    if (!from.isAfter(start)) return 0;
    final days = _date(from).difference(_date(start)).inDays;
    final months = (from.year - start.year) * 12 + from.month - start.month;
    final periods = switch (freq) {
      RepeatFreq.daily => days ~/ interval,
      RepeatFreq.weekly => (days ~/ 7) ~/ interval,
      RepeatFreq.monthly => months ~/ interval,
      RepeatFreq.yearly => (from.year - start.year) ~/ interval,
    };
    return math.max(0, periods - 1);
  }

  /// Davr boshi (tugatish sharti uchun).
  static DateTime _anchor(RepeatFreq freq, DateTime start, int shift) => switch (freq) {
    RepeatFreq.daily => DateTime(start.year, start.month, start.day + shift),
    RepeatFreq.weekly => DateTime(start.year, start.month, start.day - (start.weekday - DateTime.monday) + shift * 7),
    RepeatFreq.monthly => DateTime(start.year, start.month + shift),
    RepeatFreq.yearly => DateTime(start.year + shift),
  };

  static DateTime _at(DateTime day, DateTime time) =>
      DateTime(day.year, day.month, day.day, time.hour, time.minute, time.second);

  /// Bitta davrdagi takrorlar (vaqt tartibida).
  static List<DateTime> _period(RecurrenceRule rule, DateTime start, int shift) {
    switch (rule.freq) {
      case RepeatFreq.daily:
        return [DateTime(start.year, start.month, start.day + shift, start.hour, start.minute, start.second)];
      case RepeatFreq.weekly:
        final monday = DateTime(start.year, start.month, start.day - (start.weekday - DateTime.monday) + shift * 7);
        final days = rule.weekdays.isEmpty ? {start.weekday} : rule.weekdays;
        return [
          for (final wd in days.toList()..sort())
            _at(DateTime(monday.year, monday.month, monday.day + wd - DateTime.monday), start),
        ];
      case RepeatFreq.monthly:
        final m = DateTime(start.year, start.month + shift);
        return [for (final d in _daysIn(rule, start, m.year, m.month)) _at(d, start)];
      case RepeatFreq.yearly:
        final year = start.year + shift;
        final months = rule.months.isEmpty ? {start.month} : rule.months;
        return [
          for (final month in months.toList()..sort())
            for (final d in _daysIn(rule, start, year, month)) _at(d, start),
        ];
    }
  }

  /// Oy ichidagi kunlar: "nechanchi hafta kuni" ([RecurrenceRule.setPos]),
  /// hafta kunlari yoki oy kunlari (standart — boshlanish kuni).
  static List<DateTime> _daysIn(RecurrenceRule rule, DateTime start, int year, int month) {
    final length = DateTime(year, month + 1, 0).day;
    final pos = rule.setPos;
    if (pos != null || (rule.weekdays.isNotEmpty && rule.freq != RepeatFreq.yearly) || rule.weekdays.isNotEmpty) {
      final wds = rule.weekdays.isEmpty ? {start.weekday} : rule.weekdays;
      final set = [
        for (var d = 1; d <= length; d++)
          if (wds.contains(DateTime(year, month, d).weekday)) DateTime(year, month, d),
      ];
      if (pos == null) return set;
      final i = pos > 0 ? pos - 1 : set.length + pos;
      return i >= 0 && i < set.length ? [set[i]] : const [];
    }
    final days = rule.monthDays.isEmpty ? {start.day} : rule.monthDays;
    final resolved = <int>{
      for (final d in days)
        if (d > 0 && d <= length) d else if (d < 0 && length + d + 1 >= 1) length + d + 1,
    }.toList()..sort();
    return [for (final d in resolved) DateTime(year, month, d)];
  }
}

/// Ro'yxatdagi takroriy seriyalarni oraliq ichidagi nusxalarga yoyadi.
abstract final class CalendarOccurrences {
  /// [events] → [from]–[to] (devor vaqti) bilan kesishadigan voqealar:
  /// takroriy seriya — har takror alohida nusxa ([CalendarEvent.occurrence]
  /// bilan), alohida o'zgartirilgan takrorlar (`recurrence_id`) seriyadan
  /// chiqariladi. Takrorlanmaydiganlar — o'zi.
  static List<CalendarEvent> expand(
    Iterable<CalendarEvent> events, {
    required DateTime from,
    required DateTime to,
    CalendarZone zone = CalendarZone.device,
  }) {
    final overrides = <String, Set<int>>{};
    for (final e in events) {
      final rid = e.recurrenceId;
      if (rid != null && e.seriesId.isNotEmpty) (overrides[e.seriesId] ??= {}).add(Recurrence.keyOf(zone.wall(rid)));
    }
    final out = <CalendarEvent>[];
    for (final e in events) {
      final rule = e.isRecurring && e.recurrenceId == null && e.occurrence == null ? RecurrenceRule.parse(e.rrule) : null;
      final s = e.startsAt;
      if (rule == null || s == null) {
        out.add(e);
        continue;
      }
      final duration = e.endsAt == null || e.endsAt!.isBefore(s) ? Duration.zero : e.endsAt!.difference(s);
      final ex = <int>{
        for (final x in e.exdates) Recurrence.keyOf(zone.wall(x)),
        ...?overrides[e.id],
      };
      final until = rule.until;
      for (final w in Recurrence.starts(
        rule,
        zone.wall(s),
        from: from,
        to: to,
        duration: duration,
        exdates: ex,
        until: until == null ? null : zone.wall(until),
      )) {
        final start = zone.toUtc(w);
        out.add(e.copyWith(startsAt: start, endsAt: e.endsAt == null ? null : start.add(duration), occurrence: start));
      }
    }
    return out;
  }
}
