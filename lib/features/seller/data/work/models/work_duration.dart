import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Bajarish muddati: qiymat + birlik (daqiqa/soat/kun/hafta/oy) va kalendar
/// turi (ish kunlari yoki kalendar kunlari).
///
/// Web: `normDuration`, `calendarKindOf` (`marketRuntime.ts`).
class WorkDuration {
  const WorkDuration({required this.value, required this.unit, required this.business});

  final num value;

  /// `minute` | `hour` | `day` | `week` | `month` | boshqa (server so'zi).
  final String unit;

  /// Ish kunlari (dushanba–juma) bo'yicha.
  final bool business;

  static const units = {'minute', 'hour', 'day', 'week', 'month'};

  /// Ko'rsatsa bo'ladimi (musbat qiymat va ma'lum birlik).
  bool get known => value > 0 && units.contains(unit);

  static String _unit(Object? v) {
    final s = trimmed(v).toLowerCase();
    if (s.isEmpty) return '';
    if (s.startsWith('min')) return 'minute';
    if (RegExp('^(h|hour|soat)').hasMatch(s)) return 'hour';
    if (RegExp('^(d|day|kun)').hasMatch(s)) return 'day';
    if (s.startsWith('w')) return 'week';
    if (s.startsWith('mon')) return 'month';
    return s;
  }

  factory WorkDuration.fromJson(Map<String, dynamic> d) {
    final cal = trimmed(d['calendar'] ?? d['calendar_type'] ?? d['duration_calendar']).toLowerCase();
    return WorkDuration(
      value: numOf(d['value'] ?? d['amount'] ?? d['duration_value']),
      unit: _unit(d['unit'] ?? d['duration_unit']),
      business: RegExp(r'^(business|work|working)([_\s-]?days?)?$').hasMatch(cal),
    );
  }

  /// Buyurtma qatoridagi muddat: bo'sh yoki qiymatsiz bo'lsa null.
  static WorkDuration? ofRow(Object? v) {
    final d = filledDict(v);
    if (d == null) return null;
    final x = WorkDuration.fromJson(d);
    return x.value > 0 ? x : null;
  }
}
