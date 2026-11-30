import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/calendar/data/calendar_api.dart';
import 'package:tezkor_himoya_app/features/calendar/data/calendar_caps.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_attachment.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_case.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_category.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event_input.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_holiday.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/deadline_result.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/series_scope.dart';

final calendarRepositoryProvider = Provider<CalendarRepository>(
  (ref) => CalendarRepository(CalendarApi(ref.read(apiClientProvider))),
);

/// Kalendar: JSON → modellar.
class CalendarRepository {
  CalendarRepository(this._api);

  final CalendarApi _api;

  /// [from]–[to] oralig'idagi voqealar (vaqtlar ISO UTC qilib yuboriladi).
  /// Ro'yxat `items`, `data` yoki `events` ichida kelishi mumkin. [q] —
  /// server qidiruvi (`CalendarCaps.search`).
  Future<List<CalendarEvent>> list({DateTime? from, DateTime? to, String? q}) async {
    final query = q?.trim();
    final body = await _api.list(
      from: from?.toUtc().toIso8601String(),
      to: to?.toUtc().toIso8601String(),
      q: query == null || query.isEmpty ? null : query,
    );
    return [
      for (final e in mapList(listFrom(body, const ['items', 'data', 'events']), CalendarEvent.fromJson))
        if (e.id.isNotEmpty) e,
    ];
  }

  static CalendarEvent _eventOf(Object? body) {
    final d = dict(body);
    final inner = dict(d['event']);
    return CalendarEvent.fromJson(inner.isNotEmpty && str(d['id']).isEmpty ? inner : d);
  }

  /// Yangi voqea; javob — yaratilgan voqea (ba'zan `event` ichida).
  /// [caps] — backend qo'llaydigan qo'shimcha maydonlar.
  Future<CalendarEvent> create(CalendarEventInput input, {CalendarCaps caps = CalendarCaps.none}) async =>
      _eventOf(await _api.create(input.toJson(caps)));

  /// Voqeani o'zgartirish ([before] — avvalgi holati: olib tashlangan
  /// maydonlar `null` bilan yuboriladi); javob — yangilangan voqea (ba'zan
  /// `event` ichida, qisqa bo'lishi ham mumkin). Takroriy seriyada — [scope].
  Future<CalendarEvent> update(
    CalendarEvent before,
    CalendarEventInput input, {
    CalendarCaps caps = CalendarCaps.none,
    SeriesScope? scope,
    bool keepEnd = false,
  }) async => _eventOf(
    await _api.update(
      before.id,
      input.toPatchJson(before, caps: caps, keepEnd: keepEnd),
      query: scope?.query(before.occurrence ?? before.recurrenceId),
    ),
  );

  /// O'chirish; takroriy seriyada — [scope] ([occurrence] — shu takror).
  Future<void> delete(String id, {SeriesScope? scope, DateTime? occurrence}) async {
    await _api.delete(id, query: scope?.query(occurrence));
  }

  /// `.ics` fayl (Bearer bilan yuklanadi, oddiy havola sifatida ochilmaydi).
  Future<DownloadedFile> ical(String id) => _api.ical(id);

  /// Protsessual muddat. [title] va [caseId] bo'sh bo'lsa yuborilmaydi.
  Future<DeadlineResult> deadline({
    required DeadlineKind kind,
    required String baseDate,
    required bool createEvent,
    String title = '',
    String caseId = '',
  }) async {
    final body = <String, dynamic>{
      'kind': kind.code,
      'base_date': baseDate,
      'create_event': createEvent,
      if (title.trim().isNotEmpty) 'title': title.trim(),
      if (caseId.trim().isNotEmpty) 'case_id': caseId.trim(),
    };
    return DeadlineResult.fromJson(dict(await _api.deadline(body)));
  }

  /// Advokatning ishlari (voqeani bog'lash uchun).
  Future<List<CalendarCase>> cases() async => [
    for (final c in mapList(listFrom(await _api.cases(), const ['cases', 'items', 'data']), CalendarCase.fromJson))
      if (c.id.isNotEmpty) c,
  ];

  /// Bayram (dam olish) kunlari.
  Future<List<CalendarHoliday>> holidays() async => CalendarHoliday.listFromBody(await _api.businessHours());

  /// Foydalanuvchi kalendarlari (rangli).
  Future<List<CalendarCategory>> categories() async => [
    for (final c in mapList(
      listFrom(await _api.categories(), const ['items', 'data', 'categories', 'calendars']),
      CalendarCategory.fromJson,
    ))
      if (c.id.isNotEmpty && c.name.isNotEmpty) c,
  ];

  /// Taklifga javob.
  Future<void> rsvp(String id, String status) async {
    await _api.rsvp(id, status);
  }

  /// Telefon kalendariga ulanadigan havola (`webcal://` yoki `https://`); bo'lmasa ''.
  Future<String> feedUrl() async {
    final d = dict(await _api.feed());
    return str(pick(d, const ['url', 'feed_url', 'webcal_url', 'ics_url'])).trim();
  }

  /// "Fayllarim"dagi fayllar (biriktirish uchun), yangisi oldin.
  Future<List<CalendarAttachment>> workspaceFiles() async {
    final body = dict(await _api.workspaceTree());
    final data = body['files'] == null && body['data'] is Map ? dict(body['data']) : body;
    return [
      for (final f in mapList(data['files'], CalendarAttachment.fromJson))
        if (f.fileId.isNotEmpty) f,
    ];
  }

  Future<DownloadedFile> download(String path) => _api.download(path);
}
