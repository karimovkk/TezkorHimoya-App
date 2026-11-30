import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Haftaning bir kuni: `{day 0..6 (0 = dushanba), enabled, start, end}`.
class WeeklyDay {
  const WeeklyDay({required this.day, required this.enabled, required this.start, required this.end});

  final int day;
  final bool enabled;

  /// `HH:MM`.
  final String start;
  final String end;

  static const defaultStart = '09:00';
  static const defaultEnd = '19:00';

  /// Qator yo'q bo'lsa: dushanba–shanba ish kuni, 09:00–19:00.
  factory WeeklyDay.fromJson(Map<String, dynamic>? j, {required int day}) => WeeklyDay(
    day: day,
    enabled: j == null ? day < 6 : j['enabled'] != false,
    start: strOrNull(j?['start']) ?? defaultStart,
    end: strOrNull(j?['end']) ?? defaultEnd,
  );

  WeeklyDay copyWith({bool? enabled, String? start, String? end}) =>
      WeeklyDay(day: day, enabled: enabled ?? this.enabled, start: start ?? this.start, end: end ?? this.end);

  Map<String, dynamic> toJson() => {'day': day, 'enabled': enabled, 'start': start, 'end': end};

  /// "24/7 bog'lana olaman" (2026-11-27, egasi). Backend (2026-11-27 javobi): `always_available: true` va 7 kun
  /// `00:00`–`24:00` (`24:00` faqat tugash vaqti sifatida qabul qilinadi; server o'zi ham shunday to'g'rilaydi).
  static const allDayStart = '00:00';
  static const allDayEnd = '24:00';

  /// Shu kun kecha-kunduzmi (eski yozuvlardagi `23:59` ham).
  bool get allDay => enabled && start == allDayStart && (end == allDayEnd || end == '23:59');

  /// Hafta 24/7 mi: 7 kunning hammasi kecha-kunduz.
  static bool isAllDay(List<WeeklyDay> weekly) => weekly.length == 7 && weekly.every((d) => d.allDay);

  /// 24/7 hafta (7 kun, 00:00–24:00).
  static List<WeeklyDay> allDayWeek() => [
    for (var d = 0; d < 7; d++) WeeklyDay(day: d, enabled: true, start: allDayStart, end: allDayEnd),
  ];
}
