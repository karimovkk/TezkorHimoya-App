import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/response_deadlines.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/seller_availability.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/weekly_day.dart';

void main() {
  group('SellerAvailability', () {
    test('nested availability with custom source', () {
      final a = SellerAvailability.fromJson({
        'availability': {
          'timezone': 'Asia/Samarkand',
          'weekly': [
            {'day': 0, 'enabled': true, 'start': '08:30', 'end': '17:00'},
            {'day': '6', 'enabled': true, 'start': '10:00', 'end': '14:00'},
            {'day': 2, 'enabled': false, 'start': '09:00', 'end': '19:00'},
          ],
          'exceptions': [
            {'date': '2026-12-31', 'enabled': false},
          ],
          'response_deadlines_minutes': {'manual': 45, 'auto': 10, 'sos': 3},
        },
        'source': 'custom',
      });
      expect(a.timezone, 'Asia/Samarkand');
      expect(a.weekly, hasLength(7));
      expect(a.weekly[0].start, '08:30');
      expect(a.weekly[2].enabled, isFalse);
      expect(a.weekly[6].enabled, isTrue, reason: 'string day index');
      expect(a.weekly[1].enabled, isTrue, reason: 'missing row -> Mon..Sat on');
      expect(a.weekly[1].start, WeeklyDay.defaultStart);
      expect(a.exceptions, hasLength(1));
      expect(a.deadlines.manual, 45);
      expect(a.custom, isTrue);
    });

    test('flat default answer and PUT body echoes timezone and exceptions', () {
      final a = SellerAvailability.fromJson({
        'weekly': <dynamic>[],
        'exceptions': [
          {'date': '2026-01-01'},
        ],
        'source': 'default',
      });
      expect(a.timezone, SellerAvailability.defaultTimezone);
      expect(a.weekly[5].enabled, isTrue);
      expect(a.weekly[6].enabled, isFalse, reason: 'Sunday off by default');
      expect(a.deadlines.manual, 30);
      expect(a.deadlines.auto, 15);
      expect(a.deadlines.sos, 5);
      expect(a.custom, isFalse);
      final body = a
          .copyWith(
            weekly: [for (final d in a.weekly) d.day == 6 ? d.copyWith(enabled: true, end: '13:00') : d],
            deadlines: const ResponseDeadlines(manual: 20, auto: 10, sos: 2),
          )
          .toJson();
      expect(body['timezone'], 'Asia/Tashkent');
      expect(body['exceptions'], [
        {'date': '2026-01-01'},
      ]);
      expect((body['weekly'] as List).last, {'day': 6, 'enabled': true, 'start': '09:00', 'end': '13:00'});
      expect(body['response_deadlines_minutes'], {'manual': 20, 'auto': 10, 'sos': 2});
      expect(body['always_available'], isFalse);
    });

    test('24/7 (backend 2026-11-27): always_available is read and sent; the week is 00:00–24:00', () {
      final a = SellerAvailability.fromJson({
        'availability': {
          'always_available': true,
          'weekly': [
            {'day': 0, 'enabled': true, 'start': '09:00', 'end': '18:00'},
          ],
        },
        'source': 'custom',
      });
      expect(WeeklyDay.isAllDay(a.weekly), isTrue, reason: 'the flag wins over the rows');
      expect(a.alwaysAvailable, isTrue);
      final body = a.toJson();
      expect(body['always_available'], isTrue);
      expect((body['weekly'] as List).first, {'day': 0, 'enabled': true, 'start': '00:00', 'end': '24:00'});
      expect((body['weekly'] as List), hasLength(7));
    });

    test('an old 00:00–23:59 week still reads as 24/7 and is sent with the flag', () {
      final a = SellerAvailability.fromJson({
        'weekly': [
          for (var d = 0; d < 7; d++) {'day': d, 'enabled': true, 'start': '00:00', 'end': '23:59'},
        ],
      });
      expect(a.alwaysAvailable, isTrue);
      expect(a.toJson()['always_available'], isTrue);
      final one = a.weekly.first.copyWith(end: '18:00');
      expect(a.copyWith(weekly: [one, ...a.weekly.skip(1)]).toJson()['always_available'], isFalse);
    });
  });

  test('ResponseDeadlines zero or missing values fall back', () {
    final d = ResponseDeadlines.fromJson({'manual': 0, 'auto': '12'});
    expect(d.manual, 30);
    expect(d.auto, 12);
    expect(d.sos, 5);
  });

  test('WeeklyDay keeps explicit values and trims blanks to defaults', () {
    final w = WeeklyDay.fromJson({'enabled': 'yes', 'start': '', 'end': '18:00'}, day: 3);
    expect(w.day, 3);
    expect(w.enabled, isTrue);
    expect(w.start, '09:00');
    expect(w.end, '18:00');
  });
}
