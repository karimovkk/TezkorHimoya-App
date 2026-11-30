import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/response_deadlines.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/weekly_day.dart';

/// `GET /lawyers/me/availability` — ish vaqti va javob muddatlari
/// (web `availability.ts`). Javob `availability` ichida yoki tekis keladi.
class SellerAvailability {
  const SellerAvailability({
    required this.timezone,
    required this.weekly,
    required this.exceptions,
    required this.deadlines,
    required this.custom,
  });

  static const defaultTimezone = 'Asia/Tashkent';

  final String timezone;

  /// Har doim 7 kun: 0 — dushanba ... 6 — yakshanba.
  final List<WeeklyDay> weekly;

  /// Ilova tahrirlamaydi; saqlashda o'zgarishsiz qaytariladi.
  final List<Map<String, dynamic>> exceptions;
  final ResponseDeadlines deadlines;

  /// `source == custom` — sotuvchi o'z jadvalini saqlagan.
  final bool custom;

  factory SellerAvailability.fromJson(Map<String, dynamic> j) {
    final a = j['availability'] is Map ? dict(j['availability']) : j;
    final rows = listOf(a['weekly']).whereType<Map>().map(dict).toList();
    // `always_available: true` — 24/7 (backend 2026-11-27): kunlar qanday kelmasin, hafta kecha-kunduz.
    final always = a['always_available'] == true;
    return SellerAvailability(
      timezone: strOrNull(a['timezone']) ?? defaultTimezone,
      weekly: always
          ? WeeklyDay.allDayWeek()
          : [
              for (var i = 0; i < 7; i++)
                WeeklyDay.fromJson(rows.where((r) => numOrNull(r['day']) == i).firstOrNull, day: i),
            ],
      exceptions: listOf(a['exceptions']).whereType<Map>().map(dict).toList(),
      deadlines: ResponseDeadlines.fromJson(a['response_deadlines_minutes']),
      custom: str(j['source']) == 'custom',
    );
  }

  SellerAvailability copyWith({List<WeeklyDay>? weekly, ResponseDeadlines? deadlines}) => SellerAvailability(
    timezone: timezone,
    weekly: weekly ?? this.weekly,
    exceptions: exceptions,
    deadlines: deadlines ?? this.deadlines,
    custom: custom,
  );

  /// 24/7 — haftaning 7 kuni kecha-kunduz.
  bool get alwaysAvailable => WeeklyDay.isAllDay(weekly);

  /// `PUT /lawyers/me/availability` tanasi (butun ta'rif: hafta, istisnolar, muddatlar).
  Map<String, dynamic> toJson() => {
    'timezone': timezone.isEmpty ? defaultTimezone : timezone,
    'always_available': alwaysAvailable,
    'weekly': [for (final w in weekly) w.toJson()],
    'exceptions': exceptions,
    'response_deadlines_minutes': deadlines.toJson(),
  };
}
