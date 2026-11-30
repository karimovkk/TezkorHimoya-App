import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_days.dart';

CalendarEvent _ev(String id, DateTime? startUtc, {String status = 'scheduled', String title = ''}) =>
    CalendarEvent(id: id, type: 'hearing', title: title.isEmpty ? id : title, startsAt: startUtc, status: status);

void main() {
  const tashkent = Duration(hours: 5);

  group('CalendarMonth', () {
    test('yil chegarasi va oy uzunligi', () {
      const dec = CalendarMonth(2026, 12);
      expect(dec.shift(1), const CalendarMonth(2027, 1));
      expect(const CalendarMonth(2027, 1).shift(-1), dec);
      expect(const CalendarMonth(2026, 1).shift(-13), const CalendarMonth(2024, 12));
      expect(CalendarMonth.of(DateTime(2026, 13, 5)), const CalendarMonth(2027, 1));
      expect(const CalendarMonth(2028, 2).length, 29, reason: 'kabisa yil');
      expect(const CalendarMonth(2026, 2).length, 28);
      expect(dec.contains(DateTime(2026, 12, 31)), isTrue);
      expect(dec.contains(DateTime(2027, 1, 1)), isFalse);
      expect(dec.toString(), '2026-12');
    });
  });

  group('to\'r: dushanbadan boshlanadi', () {
    test('2026-noyabr: 1-sana yakshanba — oldingi 6 kun oktyabrdan', () {
      final days = CalendarDays.grid(const CalendarMonth(2026, 11));
      expect(days.first, DateTime(2026, 10, 26));
      expect(days.first.weekday, DateTime.monday);
      expect(days.last, DateTime(2026, 12, 6));
      expect(days.last.weekday, DateTime.sunday);
      expect(days.length, 42);
      expect(days.length % 7, 0);
    });

    test('2027-fevral: 1-sana dushanba, 28 kun — roppa-rosa 4 hafta', () {
      final days = CalendarDays.grid(const CalendarMonth(2027, 2));
      expect(days.first, DateTime(2027, 2, 1));
      expect(days.last, DateTime(2027, 2, 28));
      expect(days.length, 28);
    });

    test('2026-dekabr → yanvar chegarasi', () {
      final days = CalendarDays.grid(const CalendarMonth(2026, 12));
      expect(days.first, DateTime(2026, 11, 30));
      expect(days.last, DateTime(2027, 1, 3));
      expect(days.length, 35);
      // Kunlar ketma-ket, takrorsiz.
      for (var i = 1; i < days.length; i++) {
        expect(days[i].difference(days[i - 1]).inHours.round(), anyOf(23, 24, 25));
        expect(CalendarDays.sameDay(days[i], days[i - 1]), isFalse);
      }
    });

    test('to\'r oralig\'i — birinchi kun 00:00 dan oxirgi kun 23:59:59 gacha', () {
      final r = CalendarDays.gridRange(const CalendarMonth(2026, 11));
      expect(r.from, DateTime(2026, 10, 26));
      expect(r.to, DateTime(2026, 12, 6, 23, 59, 59));
    });

    test('daftar varag\'i — doim 42 kun (6 hafta); oralig\'i ikkala hafta boshini ham qamraydi', () {
      const dec = CalendarMonth(2026, 12);
      final page = CalendarDays.page(dec);
      expect(page, hasLength(42), reason: 'pages are the same height');
      expect(page.first, DateTime(2026, 11, 30));
      expect(page.last, DateTime(2027, 1, 10), reason: 'the 6th week is from January');
      final sunday = CalendarDays.page(dec, weekStart: DateTime.sunday);
      expect(sunday.first, DateTime(2026, 11, 29));
      expect(sunday.first.weekday, DateTime.sunday);
      final r = CalendarDays.pageRange(dec);
      expect(r.from, DateTime(2026, 11, 29), reason: 'covers the Sunday-first page too');
      expect(r.to, DateTime(2027, 1, 10, 23, 59, 59));
      expect(CalendarDays.page(const CalendarMonth(2027, 2)), hasLength(42), reason: 'a 4-week month too');
    });

    test('kun tartibi oralig\'i — bugundan bir yil', () {
      final r = CalendarDays.agendaRange(DateTime(2026, 11, 23, 15, 40));
      expect(r.from, DateTime(2026, 11, 23));
      expect(r.to, DateTime(2027, 11, 24, 23, 59, 59));
    });
  });

  group('vaqt mintaqasi', () {
    test('UTC 20:00 — Toshkentda ertasi kun (oy chegarasi)', () {
      final t = DateTime.utc(2026, 11, 30, 20);
      expect(CalendarDays.dayOf(t, offset: tashkent), DateTime(2026, 12, 1));
      expect(CalendarDays.dayOf(DateTime.utc(2026, 11, 30, 18, 59), offset: tashkent), DateTime(2026, 11, 30));
    });

    test('kunlar bo\'yicha guruh mahalliy kunda, vaqt tartibida', () {
      final groups = CalendarDays.byDay([
        _ev('late', DateTime.utc(2026, 11, 30, 20)),
        _ev('b', DateTime.utc(2026, 11, 30, 9)),
        _ev('a', DateTime.utc(2026, 11, 30, 4)),
        _ev('no-time', null),
      ], offset: tashkent);
      expect(groups.keys, ['2026-11-30', '2026-12-01']);
      expect(groups['2026-11-30']!.map((e) => e.id), ['a', 'b']);
      expect(groups['2026-12-01']!.single.id, 'late');
    });
  });

  test('kalit va o\'qish', () {
    expect(CalendarDays.keyOf(DateTime(2026, 3, 7)), '2026-03-07');
    expect(CalendarDays.parseKey('2026-03-07'), DateTime(2026, 3, 7));
    expect(CalendarDays.parseKey('2026-02-30'), isNull);
    expect(CalendarDays.parseKey(''), isNull);
    expect(CalendarDays.addDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
    expect(CalendarDays.addDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
  });

  test('oraliq ikkala chegarani ham o\'z ichiga oladi', () {
    final from = DateTime.utc(2026, 11, 1);
    final to = DateTime.utc(2026, 11, 30, 23, 59, 59);
    expect(CalendarDays.inRange(_ev('a', from), from, to), isTrue);
    expect(CalendarDays.inRange(_ev('a', to), from, to), isTrue);
    expect(CalendarDays.inRange(_ev('a', to.add(const Duration(seconds: 1))), from, to), isFalse);
    expect(CalendarDays.inRange(_ev('a', null), from, to), isFalse);
  });

  test('tartib: vaqt, keyin nom; vaqtsizlar oxirida', () {
    final t = DateTime.utc(2026, 11, 25, 5);
    final out = CalendarDays.sorted([
      _ev('x', null),
      _ev('b', t, title: 'B'),
      _ev('a', t, title: 'A'),
      _ev('first', t.subtract(const Duration(hours: 1))),
    ]);
    expect(out.map((e) => e.id), ['first', 'a', 'b', 'x']);
  });

  group('yaqinlashayotgan', () {
    final now = DateTime.utc(2026, 11, 23, 10); // Toshkentda 15:00

    test('bugungi o\'tganlari ham (web kabi), kechagilar va bekor qilinganlar yo\'q, 8 tadan ko\'p emas', () {
      final events = [
        _ev('yesterday', DateTime.utc(2026, 11, 22, 10)),
        _ev('today-morning', DateTime.utc(2026, 11, 23, 4)),
        _ev('cancelled', DateTime.utc(2026, 11, 24, 4), status: 'cancelled'),
        for (var i = 1; i <= 10; i++) _ev('d$i', DateTime.utc(2026, 11, 23 + i, 4)),
      ];
      final up = CalendarDays.upcoming(events, now, offset: tashkent);
      expect(up.first.id, 'today-morning');
      expect(up.map((e) => e.id), isNot(contains('yesterday')));
      expect(up.map((e) => e.id), isNot(contains('cancelled')));
      expect(up, hasLength(8));
      expect(up.last.id, 'd7');
    });

    test('limit', () {
      final events = [for (var i = 0; i < 3; i++) _ev('e$i', DateTime.utc(2026, 11, 24 + i, 4))];
      expect(CalendarDays.upcoming(events, now, limit: 2, offset: tashkent), hasLength(2));
    });
  });
}
