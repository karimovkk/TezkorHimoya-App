// Kalendar (sud majlislari, muddatlar, kalkulyator, .ics) uchun soxta
// ma'lumot — ko'rinish va testlar. Faqat kalendar repository, eksport va soat
// almashtiriladi; sessiya va qolgani — chaqiruvchida (`base_fakes.dart`,
// `sellerBasePreviewOverrides()`). Tarmoqqa hech narsa ketmaydi.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/tasks/day_tasks.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/calendar/data/calendar_caps.dart';
import 'package:tezkor_himoya_app/features/calendar/data/calendar_repository.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_attachment.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_case.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_category.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event_input.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_holiday.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/deadline_result.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/series_scope.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_controller.dart';

/// Ishlar (ko'rinishdagi "Mening ishlarim" bilan bir xil nomlar).
const calendarPreviewCases = [
  CalendarCase(id: 'case-court', title: 'Mehnat nizosi — ishga tiklash', number: 'CASE-2026-0412', status: 'court'),
  CalendarCase(
    id: 'case-fraud',
    title: "Firibgarlik ayblovi bo'yicha himoya",
    number: 'CASE-2026-0398',
    status: 'investigation',
  ),
  CalendarCase(id: 'case-divorce', title: 'Ajrim va aliment', number: 'CASE-2026-0377', status: 'active'),
];

/// Xotiradagi kalendar: voqealar [now] ga nisbatan. Chaqiruvlar yoziladi
/// (testlar tekshiradi); `fail*` — shu amal xato beradi.
class PreviewCalendarRepository implements CalendarRepository {
  PreviewCalendarRepository({
    DateTime? now,
    this.loading = false,
    bool empty = false,
    this.forbidden = false,
    this.failList = false,
    this.failDelete = false,
    this.failIcal = false,
    this.createError,
    this.deadlineError,
  }) : now = now ?? DateTime.now() {
    if (!empty) _events.addAll(_seed(this.now));
  }

  final DateTime now;
  final bool loading;
  final bool forbidden;
  bool failList;
  bool failDelete;
  bool failIcal;

  /// `create` shu xatoni tashlaydi (masalan, 422).
  Object? createError;

  /// `update` shu xatoni tashlaydi.
  Object? updateError;
  Object? deadlineError;

  /// Javob kelishini qo'lda boshqarish (testlar: darhol ko'rinadigan holat).
  Completer<void>? gate;

  Future<void> _wait() async {
    final g = gate;
    if (g != null) await g.future;
  }

  final _events = <CalendarEvent>[];
  final listCalls = <({DateTime? from, DateTime? to})>[];
  final createdBodies = <Map<String, dynamic>>[];

  /// `PATCH` tanalari: voqea id → tana.
  final updatedBodies = <(String, Map<String, dynamic>)>[];
  final deleted = <String>[];
  final icalCalls = <String>[];
  final deadlineCalls = <Map<String, Object>>[];
  int casesCalls = 0;

  List<CalendarEvent> get events => List.unmodifiable(_events);

  static DateTime _at(DateTime now, int days, int hour, [int minute = 0]) =>
      DateTime(now.year, now.month, now.day + days, hour, minute).toUtc();

  static List<CalendarEvent> _seed(DateTime now) => [
    CalendarEvent(
      id: 'ev-hearing',
      type: 'hearing',
      title: "Mehnat nizosi bo'yicha dastlabki majlis",
      caseId: 'case-court',
      startsAt: _at(now, 0, 10),
      endsAt: _at(now, 0, 11, 30),
      location: 'Yunusobod tumanlararo fuqarolik sudi, 3-zal',
      status: 'scheduled',
      reminderMinutes: 30,
      reminderScheduled: true,
    ),
    CalendarEvent(
      id: 'ev-meeting',
      type: 'meeting',
      title: 'Mijoz bilan uchrashuv: hujjatlarni kelishish',
      startsAt: _at(now, 0, 15),
      location: "Ofis, Amir Temur ko'chasi 15",
      status: 'scheduled',
      reminderMinutes: 60,
      reminderScheduled: true,
    ),
    CalendarEvent(
      id: 'ev-filing',
      type: 'filing_deadline',
      title: "Da'vo arizasini sudga topshirish",
      caseId: 'case-court',
      startsAt: _at(now, 1, 9),
      status: 'scheduled',
      reminderMinutes: 1440,
      reminderScheduled: true,
    ),
    CalendarEvent(
      id: 'ev-investigative',
      type: 'investigative',
      title: "Guvohni so'roq qilish",
      caseId: 'case-fraud',
      startsAt: _at(now, 3, 14),
      endsAt: _at(now, 3, 15),
      location: 'Toshkent shahar IIBB tergov bo\'limi',
      status: 'scheduled',
      reminderMinutes: 60,
      reminderScheduled: true,
    ),
    CalendarEvent(
      id: 'ev-appeal',
      type: 'appeal_deadline',
      title: 'Apellyatsiya shikoyati — Karimov ishi',
      startsAt: _at(now, 9, 9),
      status: 'scheduled',
      reminderMinutes: 1440,
      reminderScheduled: true,
    ),
    CalendarEvent(
      id: 'ev-cancelled',
      type: 'meeting',
      title: 'Konsultatsiya',
      startsAt: _at(now, 5, 11),
      status: 'cancelled',
    ),
    CalendarEvent(
      id: 'ev-past',
      type: 'hearing',
      title: 'Ish materiallari bilan tanishish',
      startsAt: _at(now, -2, 11),
      status: 'done',
    ),
    CalendarEvent(
      id: 'ev-later',
      type: 'hearing',
      title: 'Ikkinchi instansiya majlisi',
      caseId: 'case-court',
      startsAt: _at(now, 34, 10),
      location: 'Toshkent shahar sudi',
      status: 'scheduled',
      reminderMinutes: 30,
      reminderScheduled: true,
    ),
  ];

  @override
  Future<List<CalendarEvent>> list({DateTime? from, DateTime? to, String? q}) async {
    listCalls.add((from: from, to: to));
    if (loading) return Completer<List<CalendarEvent>>().future;
    if (forbidden) throw ApiError(403, code: 'role_page_access_denied');
    if (failList) throw ApiError.network();
    final query = (q ?? '').trim().toLowerCase();
    return [
      for (final e in _events)
        if (e.startsAt != null &&
            (from == null || !e.startsAt!.isBefore(from.toUtc())) &&
            (to == null || !e.startsAt!.isAfter(to.toUtc())) &&
            (query.isEmpty || e.title.toLowerCase().contains(query)))
          e,
    ];
  }

  @override
  Future<CalendarEvent> create(CalendarEventInput input, {CalendarCaps caps = CalendarCaps.none}) async {
    final body = input.toJson(caps);
    createdBodies.add(body);
    await _wait();
    final err = createError;
    if (err != null) throw err;
    final e = CalendarEvent.fromJson({
      ...body,
      'id': 'ev-new-${createdBodies.length}',
      'status': 'scheduled',
      'reminder_scheduled': body.containsKey('reminder_minutes_before'),
    });
    _events.add(e);
    return e;
  }

  @override
  Future<CalendarEvent> update(
    CalendarEvent before,
    CalendarEventInput input, {
    CalendarCaps caps = CalendarCaps.none,
    SeriesScope? scope,
    bool keepEnd = false,
  }) async {
    final body = input.toPatchJson(before, caps: caps, keepEnd: keepEnd);
    updatedBodies.add((before.id, body));
    await _wait();
    final err = updateError;
    if (err != null) throw err;
    final e = CalendarEvent.fromJson({
      'id': before.id,
      'status': before.status.isEmpty ? 'scheduled' : before.status,
      'type': body['type'],
      'title': body['title'],
      'starts_at': body['starts_at'],
      'ends_at': body.containsKey('ends_at') ? body['ends_at'] : before.endsAt?.toIso8601String(),
      'location': body.containsKey('location') ? body['location'] : before.location,
      'reminder_minutes_before': body.containsKey('reminder_minutes_before')
          ? body['reminder_minutes_before']
          : before.reminderMinutes,
      'reminder_scheduled':
          (body.containsKey('reminder_minutes_before') ? body['reminder_minutes_before'] : before.reminderMinutes) !=
          null,
      'case_id': body.containsKey('case_id') ? body['case_id'] : before.caseId,
    });
    final i = _events.indexWhere((x) => x.id == before.id);
    if (i >= 0) _events[i] = e;
    return e;
  }

  @override
  Future<void> delete(String id, {SeriesScope? scope, DateTime? occurrence}) async {
    deleted.add(id);
    await _wait();
    if (failDelete) throw ApiError(500);
    _events.removeWhere((e) => e.id == id);
  }

  /// Bayram kunlari (`GET /calendar/business-hours` → `holidays`).
  List<CalendarHoliday> holidayList = const [];

  /// Foydalanuvchi kalendarlari (backend hali yo'q — standart bo'sh).
  List<CalendarCategory> categoryList = const [];

  /// Taklifga javoblar: voqea id → holat.
  final rsvps = <(String, String)>[];

  @override
  Future<List<CalendarHoliday>> holidays() async => holidayList;

  @override
  Future<List<CalendarCategory>> categories() async => categoryList;

  @override
  Future<void> rsvp(String id, String status) async => rsvps.add((id, status));

  @override
  Future<String> feedUrl() async => '';

  @override
  Future<List<CalendarAttachment>> workspaceFiles() async => const [];

  @override
  Future<DownloadedFile> download(String path) async =>
      DownloadedFile(bytes: utf8.encode('file'), fileName: path.split('/').last);

  @override
  Future<DownloadedFile> ical(String id) async {
    icalCalls.add(id);
    await _wait();
    if (failIcal) throw ApiError(500);
    return DownloadedFile(
      bytes: utf8.encode('BEGIN:VCALENDAR\nVERSION:2.0\nBEGIN:VEVENT\nUID:$id\nEND:VEVENT\nEND:VCALENDAR\n'),
      fileName: 'event.ics',
      contentType: 'text/calendar; charset=utf-8',
    );
  }

  @override
  Future<DeadlineResult> deadline({
    required DeadlineKind kind,
    required String baseDate,
    required bool createEvent,
    String title = '',
    String caseId = '',
  }) async {
    deadlineCalls.add({
      'kind': kind.code,
      'base_date': baseDate,
      'create_event': createEvent,
      'title': title,
      'case_id': caseId,
    });
    await _wait();
    final err = deadlineError;
    if (err != null) throw err;
    final base = DateTime.parse(baseDate);
    final due = switch (kind) {
      DeadlineKind.appeal => DateTime(base.year, base.month + 1, base.day),
      DeadlineKind.document => DateTime(base.year, base.month, base.day + 10),
      DeadlineKind.complaint => DateTime(base.year, base.month, base.day + 30),
      DeadlineKind.general => DateTime(base.year, base.month, base.day + 7),
    };
    CalendarEvent? event;
    if (createEvent) {
      event = CalendarEvent(
        id: 'ev-deadline-${deadlineCalls.length}',
        type: kind == DeadlineKind.appeal ? 'appeal_deadline' : 'filing_deadline',
        title: title,
        caseId: caseId,
        startsAt: DateTime(due.year, due.month, due.day, 9).toUtc(),
        status: 'scheduled',
        reminderMinutes: 1440,
        reminderScheduled: true,
      );
      _events.add(event);
    }
    return DeadlineResult(kind: kind.code, baseDate: baseDate, deadline: due, event: event);
  }

  @override
  Future<List<CalendarCase>> cases() async {
    casesCalls++;
    return calendarPreviewCases;
  }
}

/// Kalendardagi vazifalar namunasi: [day] da uchta (biri bajarilgan), ertasiga bitta.
Map<String, List<DayTask>> previewDayTasks(DateTime day) {
  String key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  final next = DateTime(day.year, day.month, day.day + 1);
  return {
    key(day): [
      DayTask(
        id: 't1',
        title: "Mijozga sud qarorini yuborish",
        status: 'todo',
        priority: 'high',
        dueDate: key(day),
        caseTitle: 'Mehnat nizosi — ishga tiklash',
      ),
      DayTask(
        id: 't2',
        title: "Ishonchnomani rasmiylashtirish",
        status: 'doing',
        priority: 'medium',
        dueDate: key(day),
      ),
      DayTask(id: 't3', title: "Bojxona hujjatlarini tekshirish", status: 'done', priority: 'low', dueDate: key(day)),
    ],
    key(next): [
      DayTask(
        id: 't4',
        title: "Apellyatsiya shikoyatini yozish",
        status: 'todo',
        priority: 'medium',
        dueDate: key(next),
      ),
    ],
  };
}

/// Telefon kalendariga uzatilgan fayllar (testlar tekshiradi).
final calendarExportedFiles = <DownloadedFile>[];

/// Kalendar ko'rinishi: [repo] (bo'lmasa — yangi soxta), [now] — soat
/// (bo'lmasa — haqiqiy vaqt). Eksport xotiraga yoziladi.
List<Override> calendarPreviewOverrides({
  PreviewCalendarRepository? repo,
  DateTime? now,
  Map<String, List<DayTask>> tasks = const {},
}) => [
  calendarRepositoryProvider.overrideWithValue(repo ?? PreviewCalendarRepository(now: now)),
  dayTasksProvider.overrideWith((ref) async => tasks),
  calendarExportProvider.overrideWithValue((file) async {
    calendarExportedFiles.add(file);
    return true;
  }),
  if (now != null) calendarClockProvider.overrideWithValue(() => now),
];
