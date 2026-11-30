import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/calendar/data/calendar_api.dart';
import 'package:tezkor_himoya_app/features/calendar/data/calendar_repository.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_case.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event_input.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/day_text.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/deadline_result.dart';

/// So'rovlarni yozib oladigan soxta API (tarmoq yo'q).
class _FakeApi implements CalendarApi {
  _FakeApi(this.reply);

  final Object? reply;
  final calls = <String>[];
  final bodies = <Map<String, dynamic>>[];
  ({String? from, String? to})? range;

  @override
  Future<dynamic> list({String? from, String? to, String? q}) async {
    calls.add('list');
    range = (from: from, to: to);
    return reply;
  }

  @override
  Future<dynamic> create(Map<String, dynamic> body) async {
    calls.add('create');
    bodies.add(body);
    return reply;
  }

  @override
  Future<dynamic> update(String id, Map<String, dynamic> body, {Map<String, String>? query}) async {
    calls.add('update $id');
    bodies.add(body);
    return reply;
  }

  @override
  Future<dynamic> delete(String id, {Map<String, String>? query}) async => calls.add('delete $id');

  // Kalendarning boshqa yo'llari (bayramlar, kalendarlar, taklif …) bu testda
  // chaqirilmaydi.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<DownloadedFile> ical(String id) async {
    calls.add('ical $id');
    return const DownloadedFile(bytes: [1], fileName: 'x.ics');
  }

  @override
  Future<dynamic> deadline(Map<String, dynamic> body) async {
    calls.add('deadline');
    bodies.add(body);
    return reply;
  }

  @override
  Future<dynamic> cases() async {
    calls.add('cases');
    return reply;
  }
}

void main() {
  group('CalendarEvent.fromJson', () {
    test('asosiy maydonlar (web normEvent)', () {
      final e = CalendarEvent.fromJson({
        'id': 'ev-1',
        'type': 'hearing',
        'title': '  Sud majlisi  ',
        'case_id': 42,
        'starts_at': '2026-11-25T05:00:00Z',
        'ends_at': '2026-11-25T06:30:00Z',
        'location': 'Sud',
        'status': 'Scheduled',
        'reminder_minutes_before': 30,
        'reminder_scheduled': true,
      });
      expect(e.id, 'ev-1');
      expect(e.type, 'hearing');
      expect(e.title, 'Sud majlisi');
      expect(e.caseId, '42', reason: 'raqamli id matnga aylanadi');
      expect(e.startsAt, DateTime.utc(2026, 11, 25, 5));
      expect(e.endsAt, DateTime.utc(2026, 11, 25, 6, 30));
      expect(e.status, 'scheduled', reason: 'kichik harflarda');
      expect(e.reminderMinutes, 30);
      expect(e.reminderScheduled, isTrue);
    });

    test('zaxira kalitlari va payload ichidagi maydonlar', () {
      final e = CalendarEvent.fromJson({
        'event_id': 'ev-2',
        'name': 'Uchrashuv',
        'payload': {
          'event_type': 'meeting',
          'start_at': '2026-11-26 09:00:00',
          'end': '2026-11-26T10:00:00+05:00',
          'place': 'Ofis',
          'caseId': 'c-1',
          'reminderMinutesBefore': '60',
          'reminderScheduled': 'true',
        },
      });
      expect(e.id, 'ev-2');
      expect(e.title, 'Uchrashuv');
      expect(e.type, 'meeting');
      expect(e.startsAt, DateTime.utc(2026, 11, 26, 9), reason: 'zonasiz vaqt — UTC');
      expect(e.endsAt, DateTime.utc(2026, 11, 26, 5));
      expect(e.location, 'Ofis');
      expect(e.caseId, 'c-1');
      expect(e.reminderMinutes, 60);
      expect(e.reminderScheduled, isTrue);
    });

    test('eslatmasiz: null; 0 — qiymat (boshlanish vaqtida)', () {
      expect(CalendarEvent.fromJson({'id': 'a'}).reminderMinutes, isNull);
      expect(CalendarEvent.fromJson({'id': 'a', 'reminder_minutes_before': 0}).reminderMinutes, 0);
      expect(CalendarEvent.fromJson({'id': 'a'}).reminderScheduled, isFalse);
      expect(CalendarEvent.fromJson({'id': 'a'}).startsAt, isNull);
    });
  });

  test('CalendarCase: nom, raqam va yopilganligi', () {
    final c = CalendarCase.fromJson({'id': 'c', 'case_type': 'Jinoiy ish', 'work_id': 'CASE-1', 'status': 'Archived'});
    expect(c.label, 'Jinoiy ish');
    expect(c.number, 'CASE-1');
    expect(c.closed, isTrue);
    expect(CalendarCase.fromJson({'id': 'c', 'case_number': 'CASE-2'}).label, 'CASE-2', reason: 'nomsiz — raqam');
    expect(CalendarCase.fromJson({'id': 'c', 'status': 'court'}).closed, isFalse);
  });

  group('DeadlineResult', () {
    test('kun va yaratilgan yozuv', () {
      final r = DeadlineResult.fromJson({
        'kind': 'appeal',
        'base_date': '2026-11-23',
        'deadline': '2026-12-23',
        'event': {
          'id': 'ev-9',
          'type': 'appeal_deadline',
          'title': 'Apellyatsiya',
          'starts_at': '2026-12-23T04:00:00Z',
        },
      });
      expect(r.kind, 'appeal');
      expect(r.baseDate, '2026-11-23');
      expect(r.deadline, DateTime(2026, 12, 23));
      expect(r.event?.id, 'ev-9');
    });

    test('yozuv yo\'q va ISO vaqt ko\'rinishidagi muddat', () {
      final r = DeadlineResult.fromJson({'deadline': '2027-01-02T00:00:00Z', 'event': null});
      expect(r.deadline, DateTime(2027, 1, 2));
      expect(r.event, isNull);
      expect(DeadlineResult.fromJson(const {}).deadline, isNull);
    });

    test('dayFromText: noto\'g\'ri sana toshib ketmaydi', () {
      expect(dayFromText('2026-02-31'), isNull);
      expect(dayFromText('2026-13-01'), isNull);
      expect(dayFromText('abc'), isNull);
      expect(dayFromText('2028-02-29'), DateTime(2028, 2, 29));
    });
  });

  group('CalendarEventInput.toJson', () {
    test('mahalliy vaqt → ISO UTC (web toISOString kabi), ixtiyoriylar yuborilmaydi', () {
      final start = DateTime(2026, 11, 25, 9);
      final body = CalendarEventInput(type: 'hearing', title: '  Majlis ', startsAt: start).toJson();
      expect(body, {'type': 'hearing', 'title': 'Majlis', 'starts_at': start.toUtc().toIso8601String()});
      expect(body['starts_at'], endsWith('Z'));
    });

    test('tugash faqat boshlanishdan keyin bo\'lsa; eslatma va ish', () {
      final start = DateTime(2026, 11, 25, 9);
      final ok = CalendarEventInput(
        type: 'meeting',
        title: 'U',
        startsAt: start,
        endsAt: DateTime(2026, 11, 25, 10),
        location: ' Ofis ',
        reminderMinutes: 0,
        caseId: 'c-1',
      ).toJson();
      expect(ok['ends_at'], DateTime(2026, 11, 25, 10).toUtc().toIso8601String());
      expect(ok['location'], 'Ofis');
      expect(ok['reminder_minutes_before'], 0);
      expect(ok['case_id'], 'c-1');
      final bad = CalendarEventInput(type: 'meeting', title: 'U', startsAt: start, endsAt: start).toJson();
      expect(bad.containsKey('ends_at'), isFalse);
      expect(bad.containsKey('reminder_minutes_before'), isFalse);
    });
  });

  group('CalendarEventInput.toPatchJson (tahrirlash)', () {
    final start = DateTime(2026, 11, 25, 9);
    final before = CalendarEvent(
      id: 'ev-1',
      type: 'hearing',
      title: 'Eski',
      caseId: 'c-1',
      startsAt: DateTime(2026, 11, 24, 10).toUtc(),
      endsAt: DateTime(2026, 11, 24, 11).toUtc(),
      location: 'Sud',
      reminderMinutes: 30,
      reminderScheduled: true,
    );

    test('hamma maydon yangidan; olib tashlangan ixtiyoriylar — null', () {
      final body = CalendarEventInput(type: 'meeting', title: ' Yangi ', startsAt: start).toPatchJson(before);
      expect(body, {
        'type': 'meeting',
        'title': 'Yangi',
        'starts_at': start.toUtc().toIso8601String(),
        'ends_at': null,
        'location': null,
        'reminder_minutes_before': null,
        'case_id': null,
      });
    });

    test('o\'zgarmagan qiymatlar o\'z qiymati bilan; avval bo\'lmagani null bilan yuborilmaydi', () {
      final body = CalendarEventInput(
        type: 'hearing',
        title: 'Eski',
        startsAt: start,
        endsAt: DateTime(2026, 11, 25, 10),
        location: 'Sud',
        reminderMinutes: 30,
        caseId: 'c-1',
      ).toPatchJson(before);
      expect(body['ends_at'], DateTime(2026, 11, 25, 10).toUtc().toIso8601String());
      expect(body['location'], 'Sud');
      expect(body['reminder_minutes_before'], 30);
      expect(body['case_id'], 'c-1');
      const bare = CalendarEvent(id: 'ev-2', type: 'meeting', title: 'T');
      expect(
        CalendarEventInput(type: 'meeting', title: 'T', startsAt: start).toPatchJson(bare).keys,
        unorderedEquals(['type', 'title', 'starts_at']),
      );
    });

    test('keepEnd — tugash vaqti boshqa kunda: ends_at yuborilmaydi (o\'zgarmaydi)', () {
      final body = CalendarEventInput(type: 'hearing', title: 'T', startsAt: start).toPatchJson(before, keepEnd: true);
      expect(body.containsKey('ends_at'), isFalse);
    });
  });

  group('CalendarRepository', () {
    test('ro\'yxat items/data/events ichida; id siz qatorlar tashlanadi; oraliq ISO UTC', () async {
      for (final key in ['items', 'data', 'events']) {
        final api = _FakeApi({
          key: [
            {'id': 'a', 'title': 'A'},
            {'title': 'id yo\'q'},
          ],
        });
        final list = await CalendarRepository(api).list(from: DateTime(2026, 11), to: DateTime(2026, 11, 30, 23, 59));
        expect(list.map((e) => e.id), ['a'], reason: key);
        expect(api.range?.from, DateTime(2026, 11).toUtc().toIso8601String());
      }
      expect(
        await CalendarRepository(
          _FakeApi([
            {'id': 'x'},
          ]),
        ).list(),
        hasLength(1),
        reason: 'yalang\'och ro\'yxat',
      );
    });

    test('yaratish javobi `event` ichida kelishi mumkin', () async {
      final api = _FakeApi({
        'event': {'id': 'ev-1', 'title': 'T'},
      });
      final e = await CalendarRepository(api)
          .create(CalendarEventInput(type: 'hearing', title: 'T', startsAt: DateTime(2026)));
      expect(e.id, 'ev-1');
    });

    test('tahrirlash: PATCH id bilan; javob `event` ichida yoki qisqa', () async {
      const before = CalendarEvent(id: 'ev 1', type: 'hearing', title: 'T', location: 'Sud');
      final api = _FakeApi({
        'event': {'id': 'ev 1', 'title': 'Yangi'},
      });
      final e = await CalendarRepository(api)
          .update(before, CalendarEventInput(type: 'hearing', title: 'Yangi', startsAt: DateTime(2026, 11, 25, 9)));
      expect(api.calls.single, 'update ev 1');
      expect(api.bodies.single['location'], isNull);
      expect(api.bodies.single.containsKey('location'), isTrue, reason: 'cleared — null');
      expect(e.id, 'ev 1');
      expect(e.title, 'Yangi');
    });

    test('muddat: bo\'sh nom va ish yuborilmaydi', () async {
      final api = _FakeApi({'deadline': '2026-12-01'});
      await CalendarRepository(api).deadline(kind: DeadlineKind.document, baseDate: '2026-11-21', createEvent: false);
      expect(api.bodies.single, {'kind': 'document', 'base_date': '2026-11-21', 'create_event': false});
      await CalendarRepository(api)
          .deadline(kind: DeadlineKind.appeal, baseDate: '2026-11-21', createEvent: true, title: ' X ', caseId: 'c');
      expect(api.bodies.last, {
        'kind': 'appeal',
        'base_date': '2026-11-21',
        'create_event': true,
        'title': 'X',
        'case_id': 'c',
      });
    });

    test('ishlar `cases`/`items` ichida', () async {
      final list = await CalendarRepository(
        _FakeApi({
          'cases': [
            {'id': 'c1', 'title': 'Ish'},
            {'title': 'id yo\'q'},
          ],
        }),
      ).cases();
      expect(list.single.id, 'c1');
    });
  });
}
