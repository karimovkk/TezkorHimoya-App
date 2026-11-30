import 'package:flutter/foundation.dart' show immutable, setEquals;

/// Takrorlanish chastotasi (RFC 5545 `FREQ`).
enum RepeatFreq { daily, weekly, monthly, yearly }

/// Takrorlanish qoidasi — RFC 5545 `RRULE` ning iOS kalendari ishlatadigan
/// qismi (2026-11-24, iOS "Takrorlash" va "Boshqa…"): `FREQ`, `INTERVAL`,
/// `BYDAY` (hafta kunlari; oyda/yilda "2-seshanba", "oxirgi juma" — `2TU`,
/// `-1FR` yoki `BYSETPOS`), `BYMONTHDAY`, `BYMONTH`, `COUNT`, `UNTIL`.
/// Hafta boshi — dushanba (`WKST=MO`, RFC standarti).
@immutable
class RecurrenceRule {
  const RecurrenceRule({
    required this.freq,
    this.interval = 1,
    this.weekdays = const {},
    this.monthDays = const {},
    this.setPos,
    this.months = const {},
    this.count,
    this.until,
  });

  final RepeatFreq freq;

  /// Har nechanchi davrda (1 — har gal).
  final int interval;

  /// `BYDAY`: 1 = dushanba … 7 = yakshanba. Haftada — qaysi kunlar; oyda va
  /// yilda [setPos] bilan — "nechanchi … kuni" to'plami.
  final Set<int> weekdays;

  /// `BYMONTHDAY`: 1…31, −1 — oyning oxirgi kuni.
  final Set<int> monthDays;

  /// Nechanchisi: 1…5 yoki −1 (oxirgisi); null — ishlatilmaydi.
  final int? setPos;

  /// `BYMONTH`: 1…12 (yillik).
  final Set<int> months;

  /// Necha marta (birinchisi ham kiradi); null — cheklanmagan.
  final int? count;

  /// Shu lahzagacha (shu ham kiradi), UTC; null — cheklanmagan.
  final DateTime? until;

  static const _days = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

  /// Oddiy tayyor qoidalar (iOS ro'yxati).
  static const daily = RecurrenceRule(freq: RepeatFreq.daily);
  static const weekly = RecurrenceRule(freq: RepeatFreq.weekly);
  static const biweekly = RecurrenceRule(freq: RepeatFreq.weekly, interval: 2);
  static const monthly = RecurrenceRule(freq: RepeatFreq.monthly);
  static const yearly = RecurrenceRule(freq: RepeatFreq.yearly);

  /// Faqat chastota va oraliq (qo'shimcha `BY…` yo'q) — tayyor qoidalardan biri.
  bool get isSimple => weekdays.isEmpty && monthDays.isEmpty && setPos == null && months.isEmpty;

  /// Tugash shartisiz nusxa.
  RecurrenceRule get withoutEnd => copyWith(count: () => null, until: () => null);

  RecurrenceRule copyWith({
    RepeatFreq? freq,
    int? interval,
    Set<int>? weekdays,
    Set<int>? monthDays,
    int? Function()? setPos,
    Set<int>? months,
    int? Function()? count,
    DateTime? Function()? until,
  }) => RecurrenceRule(
    freq: freq ?? this.freq,
    interval: interval ?? this.interval,
    weekdays: weekdays ?? this.weekdays,
    monthDays: monthDays ?? this.monthDays,
    setPos: setPos == null ? this.setPos : setPos(),
    months: months ?? this.months,
    count: count == null ? this.count : count(),
    until: until == null ? this.until : until(),
  );

  /// `FREQ=WEEKLY;INTERVAL=2;BYDAY=MO,WE;COUNT=10` ("RRULE:" bilan ham); noto'g'ri — null.
  static RecurrenceRule? parse(String text) {
    var s = text.trim();
    if (s.isEmpty) return null;
    // Bir necha qatorli matnda (DTSTART va RRULE) — faqat RRULE qatori.
    for (final line in s.split(RegExp(r'[\r\n]+'))) {
      if (line.toUpperCase().startsWith('RRULE:')) {
        s = line;
        break;
      }
    }
    if (s.toUpperCase().startsWith('RRULE:')) s = s.substring(6);
    final parts = <String, String>{};
    for (final p in s.split(';')) {
      final i = p.indexOf('=');
      if (i <= 0) continue;
      parts[p.substring(0, i).trim().toUpperCase()] = p.substring(i + 1).trim();
    }
    final freq = switch (parts['FREQ']?.toUpperCase()) {
      'DAILY' => RepeatFreq.daily,
      'WEEKLY' => RepeatFreq.weekly,
      'MONTHLY' => RepeatFreq.monthly,
      'YEARLY' => RepeatFreq.yearly,
      _ => null,
    };
    if (freq == null) return null;
    final interval = int.tryParse(parts['INTERVAL'] ?? '') ?? 1;
    final weekdays = <int>{};
    int? setPos;
    for (final raw in (parts['BYDAY'] ?? '').split(',')) {
      final m = RegExp(r'^([+-]?\d{1,2})?([A-Za-z]{2})$').firstMatch(raw.trim());
      if (m == null) continue;
      final day = _days.indexOf(m.group(2)!.toUpperCase());
      if (day < 0) continue;
      weekdays.add(day + 1);
      final n = int.tryParse(m.group(1) ?? '');
      if (n != null && n != 0) setPos = n;
    }
    final pos = int.tryParse(parts['BYSETPOS'] ?? '');
    if (pos != null && pos != 0) setPos = pos;
    final monthDays = <int>{
      for (final x in (parts['BYMONTHDAY'] ?? '').split(','))
        if (int.tryParse(x.trim()) case final n? when n != 0 && n >= -31 && n <= 31) n,
    };
    final months = <int>{
      for (final x in (parts['BYMONTH'] ?? '').split(','))
        if (int.tryParse(x.trim()) case final n? when n >= 1 && n <= 12) n,
    };
    final count = int.tryParse(parts['COUNT'] ?? '');
    return RecurrenceRule(
      freq: freq,
      interval: interval < 1 ? 1 : interval,
      weekdays: weekdays,
      monthDays: monthDays,
      setPos: setPos != null && setPos >= -5 && setPos <= 5 ? setPos : null,
      months: months,
      count: count != null && count > 0 ? count : null,
      until: _untilOf(parts['UNTIL'] ?? ''),
    );
  }

  /// `20261231T235959Z`, `20261231` (kun oxirigacha) yoki ISO.
  static DateTime? _untilOf(String v) {
    final s = v.trim();
    if (s.isEmpty) return null;
    final m = RegExp(r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})Z?)?$').firstMatch(s);
    if (m != null) {
      final y = int.parse(m.group(1)!);
      final mo = int.parse(m.group(2)!);
      final d = int.parse(m.group(3)!);
      if (m.group(4) == null) return DateTime.utc(y, mo, d, 23, 59, 59);
      return DateTime.utc(y, mo, d, int.parse(m.group(4)!), int.parse(m.group(5)!), int.parse(m.group(6)!));
    }
    return DateTime.tryParse(s)?.toUtc();
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// RFC 5545 matni ("RRULE:" siz).
  String format() {
    final out = <String>['FREQ=${freq.name.toUpperCase()}'];
    if (interval > 1) out.add('INTERVAL=$interval');
    if (weekdays.isNotEmpty) {
      final days = (weekdays.toList()..sort()).map((d) => _days[d - 1]);
      final pos = setPos;
      // Bitta kun va nechanchisi — `2TU`; bir necha kun — `BYSETPOS`.
      if (pos != null && weekdays.length == 1) {
        out.add('BYDAY=$pos${days.single}');
      } else {
        out.add('BYDAY=${days.join(',')}');
        if (pos != null) out.add('BYSETPOS=$pos');
      }
    }
    if (monthDays.isNotEmpty) out.add('BYMONTHDAY=${(monthDays.toList()..sort()).join(',')}');
    if (months.isNotEmpty) out.add('BYMONTH=${(months.toList()..sort()).join(',')}');
    final c = count;
    final u = until?.toUtc();
    if (c != null) {
      out.add('COUNT=$c');
    } else if (u != null) {
      out.add(
        'UNTIL=${u.year}${_two(u.month)}${_two(u.day)}T${_two(u.hour)}${_two(u.minute)}${_two(u.second)}Z',
      );
    }
    return out.join(';');
  }

  @override
  bool operator ==(Object other) =>
      other is RecurrenceRule &&
      other.freq == freq &&
      other.interval == interval &&
      setEquals(other.weekdays, weekdays) &&
      setEquals(other.monthDays, monthDays) &&
      other.setPos == setPos &&
      setEquals(other.months, months) &&
      other.count == count &&
      other.until == until;

  @override
  int get hashCode => Object.hash(
    freq,
    interval,
    Object.hashAllUnordered(weekdays),
    Object.hashAllUnordered(monthDays),
    setPos,
    Object.hashAllUnordered(months),
    count,
    until,
  );

  @override
  String toString() => format();
}
