import 'package:flutter/foundation.dart' show immutable;

/// Kalendar vaqt mintaqasi (2026-11-24, iOS "Vaqt mintaqasini tanlash"):
/// [device] — telefonning o'z vaqti (standart), qolganlari — doimiy siljishli
/// mintaqalar (yozgi vaqti yo'q: O'zbekiston, Markaziy Osiyo, Moskva,
/// Istanbul, Dubay, Seul, UTC). Ekrandagi soat va kun — "devor vaqti"
/// ([wall]: mahalliy `DateTime`, maydonlari shu mintaqadagi soat); backendga
/// har doim UTC ([toUtc]).
@immutable
class CalendarZone {
  const CalendarZone._(this.id, this.offset);

  /// IANA nomi ('' — telefon vaqti).
  final String id;

  /// UTC dan siljish (null — telefon vaqti).
  final Duration? offset;

  static const device = CalendarZone._('', null);
  static const tashkent = CalendarZone._('Asia/Tashkent', Duration(hours: 5));
  static const almaty = CalendarZone._('Asia/Almaty', Duration(hours: 5));
  static const dushanbe = CalendarZone._('Asia/Dushanbe', Duration(hours: 5));
  static const bishkek = CalendarZone._('Asia/Bishkek', Duration(hours: 6));
  static const moscow = CalendarZone._('Europe/Moscow', Duration(hours: 3));
  static const istanbul = CalendarZone._('Europe/Istanbul', Duration(hours: 3));
  static const dubai = CalendarZone._('Asia/Dubai', Duration(hours: 4));
  static const seoul = CalendarZone._('Asia/Seoul', Duration(hours: 9));
  static const utc = CalendarZone._('UTC', Duration.zero);

  /// Tanlanadigan mintaqalar (sozlamalar va forma).
  static const fixed = [tashkent, almaty, dushanbe, bishkek, moscow, istanbul, dubai, seoul, utc];

  /// [id] bo'yicha ('' yoki noma'lum — telefon vaqti).
  static CalendarZone of(String id) {
    final key = id.trim();
    if (key.isEmpty) return device;
    for (final z in fixed) {
      if (z.id.toLowerCase() == key.toLowerCase()) return z;
    }
    return device;
  }

  /// Testlar uchun: UTC + [offset].
  static CalendarZone fromOffset(Duration offset) => CalendarZone._('', offset);

  bool get isDevice => offset == null;

  /// "UTC+5", "UTC+5:30", "UTC" (telefon vaqti uchun — '').
  String get utcLabel {
    final o = offset;
    if (o == null) return '';
    if (o == Duration.zero) return 'UTC';
    final m = o.inMinutes.abs();
    final sign = o.isNegative ? '−' : '+';
    final h = m ~/ 60;
    final r = m % 60;
    return 'UTC$sign$h${r == 0 ? '' : ':${r.toString().padLeft(2, '0')}'}';
  }

  /// [t] (UTC yoki mahalliy) shu mintaqadagi devor vaqti — mahalliy `DateTime`.
  DateTime wall(DateTime t) {
    final o = offset;
    if (o == null) return t.toLocal();
    final u = t.toUtc().add(o);
    return DateTime(u.year, u.month, u.day, u.hour, u.minute, u.second, u.millisecond);
  }

  /// Devor vaqti ([wall] maydonlari) → UTC lahza.
  DateTime toUtc(DateTime wall) {
    final o = offset;
    if (o == null) {
      return DateTime(wall.year, wall.month, wall.day, wall.hour, wall.minute, wall.second, wall.millisecond).toUtc();
    }
    return DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
      wall.millisecond,
    ).subtract(o);
  }

  /// [t] qaysi kunga tushadi (soatsiz mahalliy `DateTime`).
  DateTime dayOf(DateTime t) {
    final w = wall(t);
    return DateTime(w.year, w.month, w.day);
  }

  /// Hozirgi devor vaqti.
  DateTime now(DateTime Function() clock) => wall(clock());

  @override
  bool operator ==(Object other) => other is CalendarZone && other.id == id && other.offset == offset;

  @override
  int get hashCode => Object.hash(id, offset);

  @override
  String toString() => id.isEmpty ? (offset == null ? 'device' : utcLabel) : id;
}
