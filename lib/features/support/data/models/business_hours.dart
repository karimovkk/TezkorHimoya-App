import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Qo'ng'iroq markazi ish vaqti: `GET /calendar/business-hours` (web
/// `getBusinessHours`). Standart — Dushanba–Shanba 09:00–19:00, Toshkent
/// vaqti. Backend bayram kunlarini hozircha saqlamaydi.
class BusinessHours {
  const BusinessHours({
    this.timezone = 'Asia/Tashkent',
    this.days = const [1, 2, 3, 4, 5, 6],
    this.start = '09:00',
    this.end = '19:00',
    this.isWorkingDay,
    this.isWorkingTime,
    this.serverNow,
    this.fetchedAt,
  });

  /// So'rov bo'lmaganda yoki xato bo'lsa — mahalliy jadval (web `DEFAULT_BUSINESS_HOURS`).
  static const fallback = BusinessHours();

  final String timezone;

  /// ISO hafta kunlari: 1 = Dushanba … 7 = Yakshanba.
  final List<int> days;

  /// `HH:MM`.
  final String start;
  final String end;

  /// Serverning javob paytidagi bayroqlari (null — aytmagan).
  final bool? isWorkingDay;
  final bool? isWorkingTime;

  /// Server soati (faqat zonali vaqt yoki epoch bo'lsa ishoniladi).
  final DateTime? serverNow;

  /// Javob olingan payt (qurilma soati); null — [fallback].
  final DateTime? fetchedAt;

  /// [fetchedAt] — so'rov boshlangan qurilma vaqti.
  factory BusinessHours.fromJson(Object? raw, {required DateTime fetchedAt}) {
    final d = dict(raw);
    final status = d['status'];
    final cur = dict(d['current'] ?? d['now_status'] ?? (status is Map ? status : null));
    final hours = dict(d['hours'] ?? d['working_hours'] ?? d['business_hours']);
    final first = dict(listOf(d['schedule']).firstOrNull);
    bool? flag(List<String> keys) {
      for (final k in keys) {
        final b = _boolOrNull(d[k] ?? cur[k]);
        if (b != null) return b;
      }
      return null;
    }

    final statusStr = status is String ? status.toLowerCase() : '';
    final nowRaw = d['now'] ?? d['current_time'] ?? d['server_time'] ?? cur['now'] ?? cur['local_time'];
    // Zonasiz vaqt (UTC'mi yoki Toshkentmi — noma'lum) e'tiborsiz; epoch — aniq.
    DateTime? serverNow;
    if (nowRaw is num) {
      serverNow = dateOf(nowRaw);
    } else if (nowRaw is String && RegExp(r'(?:Z|[+-]\d{2}:?\d{2})$', caseSensitive: false).hasMatch(nowRaw.trim())) {
      serverNow = DateTime.tryParse(nowRaw.trim())?.toUtc();
    }
    final tz = d['timezone'] ?? d['time_zone'] ?? d['tz'];
    return BusinessHours(
      timezone: tz is String && tz.trim().isNotEmpty ? tz.trim() : 'Asia/Tashkent',
      days:
          _isoDays(d['working_days'] ?? d['business_days'] ?? d['days'] ?? hours['days'] ?? d['schedule']) ??
          fallback.days,
      start: _hm(
        d['start'] ??
            d['start_time'] ??
            d['work_start'] ??
            d['opens_at'] ??
            hours['start'] ??
            hours['from'] ??
            first['start'],
        '09:00',
      ),
      end: _hm(
        d['end'] ?? d['end_time'] ?? d['work_end'] ?? d['closes_at'] ?? hours['end'] ?? hours['to'] ?? first['end'],
        '19:00',
      ),
      isWorkingDay: flag(const ['is_working_day', 'is_business_day', 'working_day', 'is_workday']),
      isWorkingTime:
          flag(const [
            'is_business_hours',
            'is_working_hours',
            'is_open',
            'open_now',
            'within_business_hours',
            'is_working_time',
            'working_time',
          ]) ??
          (statusStr == 'open' ? true : (statusStr == 'closed' ? false : null)),
      serverNow: serverNow,
      fetchedAt: fetchedAt,
    );
  }

  static bool? _boolOrNull(Object? v) {
    if (v == true || v == 1 || v == 'true' || v == '1') return true;
    if (v == false || v == 0 || v == 'false' || v == '0') return false;
    return null;
  }

  static String _hm(Object? v, String fallback) {
    final m = v is String ? RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(v.trim()) : null;
    if (m == null) return fallback;
    final h = int.parse(m[1]!);
    final min = int.parse(m[2]!);
    if ((h < 24 && min < 60) || (h == 24 && min == 0)) return '${h.toString().padLeft(2, '0')}:${m[2]}';
    return fallback;
  }

  /// Faqat kun nomlari (`monday`, `Mon`, `{day: "tue"}`): raqamli massivlar
  /// e'tiborsiz — 0/1 dan va yakshanba/dushanbadan boshlanishi noaniq (web kabi).
  static List<int>? _isoDays(Object? v) {
    const names = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    final out = <int>{};
    for (final x in listOf(v)) {
      final r = dict(x);
      if (r['closed'] == true || r['is_working_day'] == false || r['working'] == false || r['open'] == false) continue;
      final name = r['day'] ?? x;
      final idx = name is String && name.trim().length >= 3
          ? names.indexOf(name.trim().toLowerCase().substring(0, 3))
          : -1;
      if (idx < 0) return null;
      out.add(idx + 1);
    }
    if (out.isEmpty) return null;
    return out.toList()..sort();
  }
}

/// Hozirgi holat: ish vaqti, ish kuni, lekin vaqtdan tashqari, dam olish kuni.
enum BusinessStatus { open, closed, dayOff }

/// O'zbekiston UTC+05:00 (1992 dan beri yozgi vaqt yo'q) — aniq.
const _tashkentOffset = Duration(hours: 5);

int _minutes(String hm) {
  final parts = hm.split(':');
  return (int.tryParse(parts.first) ?? 0) * 60 + (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0);
}

/// Jadval bo'yicha holat [nowUtc] da (web `evalBusinessHours`).
({bool workingDay, bool workingTime}) evalBusinessHours(BusinessHours bh, DateTime nowUtc) {
  final t = nowUtc.toUtc().add(_tashkentOffset);
  final isoDay = t.weekday; // 1 = Dushanba.
  final minute = t.hour * 60 + t.minute;
  final workingDay = bh.days.contains(isoDay);
  return (workingDay: workingDay, workingTime: workingDay && minute >= _minutes(bh.start) && minute < _minutes(bh.end));
}

/// Ekrandagi holat (web `BusinessHoursBadge`): server soati farqi hisobga
/// olinadi; server bayroqlari hisob-kitobdan farq qilsa (biz bilmaydigan
/// qoida yoki boshqa zona) — 30 daqiqagacha server aytgani ishoniladi.
BusinessStatus businessStatusOf(BusinessHours bh, DateTime nowUtc) {
  final fetchedAt = bh.fetchedAt;
  final skew = bh.serverNow != null && fetchedAt != null ? bh.serverNow!.difference(fetchedAt) : Duration.zero;
  var s = evalBusinessHours(bh, nowUtc.add(skew));
  final serverTime = bh.isWorkingTime;
  if (fetchedAt != null && serverTime != null && nowUtc.difference(fetchedAt) < const Duration(minutes: 30)) {
    final atFetch = evalBusinessHours(bh, fetchedAt.add(skew));
    if (bh.timezone != 'Asia/Tashkent' ||
        atFetch.workingTime != serverTime ||
        (bh.isWorkingDay != null && atFetch.workingDay != bh.isWorkingDay)) {
      s = (workingDay: bh.isWorkingDay ?? atFetch.workingDay, workingTime: serverTime);
    }
  }
  if (s.workingTime) return BusinessStatus.open;
  return s.workingDay ? BusinessStatus.closed : BusinessStatus.dayOff;
}
