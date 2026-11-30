import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Kalendar va protsessual muddatlar (advokat va yurist).
///
/// Web: `listCalendarEvents`, `createCalendarEvent`, `deleteCalendarEvent`,
/// `downloadEventIcal`, `calculateDeadline`, `getMyCases`
/// (`law/lib/services/backend.ts`). Tahrirlash (`PATCH`) web'da yo'q —
/// backend ro'yxatida bor (`MD/mobile/2026-09-29__LEXGO_MOBILE_APP_API_GUIDE.md`,
/// T1B-04 "yopilgan"; `reminder_minutes_before` ni qabul qiladi).
class CalendarApi {
  const CalendarApi(this._api);

  final ApiClient _api;

  static String _id(String id) => Uri.encodeComponent(id);

  /// `GET /calendar-events?from&to` (ISO vaqtlar; bo'sh — yuborilmaydi);
  /// [q] — server qidiruvi (faqat `CalendarCaps.search` yoqilganda).
  Future<dynamic> list({String? from, String? to, String? q}) =>
      _api.get('/calendar-events', query: {'from': from, 'to': to, 'q': q});

  /// `POST /calendar-events`.
  Future<dynamic> create(Map<String, dynamic> body) => _api.post('/calendar-events', body: body);

  /// `PATCH /calendar-events/{id}` — voqeani o'zgartirish; [query] —
  /// takroriy seriyada qaysi qismi (`scope`, `occurrence_start`).
  Future<dynamic> update(String id, Map<String, dynamic> body, {Map<String, String>? query}) =>
      _api.patch('/calendar-events/${_id(id)}', body: body, query: query);

  /// `DELETE /calendar-events/{id}` ([query] — takroriy seriyada qaysi qismi).
  Future<dynamic> delete(String id, {Map<String, String>? query}) =>
      _api.delete('/calendar-events/${_id(id)}', query: query);

  /// `GET /calendar/business-hours` — ish vaqti va bayram kunlari (`holidays`).
  Future<dynamic> businessHours() => _api.get('/calendar/business-hours');

  /// `GET /calendar-categories` — foydalanuvchi kalendarlari (backend hali yo'q).
  Future<dynamic> categories() => _api.get('/calendar-categories');

  /// `POST /calendar-events/{id}/rsvp {status}` — taklifga javob (backend hali yo'q).
  Future<dynamic> rsvp(String id, String status) =>
      _api.post('/calendar-events/${_id(id)}/rsvp', body: {'status': status});

  /// `GET /calendar/feed` — telefon kalendariga ulanadigan havola (backend hali yo'q).
  Future<dynamic> feed() => _api.get('/calendar/feed');

  /// `GET /workspace/tree` — biriktirish uchun "Fayllarim"dagi fayllar.
  Future<dynamic> workspaceTree() => _api.get('/workspace/tree');

  /// Fayl (Bearer bilan; API hostidagi yo'l).
  Future<DownloadedFile> download(String path) => _api.download(path);

  /// `GET /calendar-events/{id}/ical` — `.ics` fayl (Bearer bilan).
  Future<DownloadedFile> ical(String id) => _api.download('/calendar-events/${_id(id)}/ical');

  /// `POST /calendar/deadline-calculator`
  /// `{kind, base_date, create_event, title?, case_id?}`.
  Future<dynamic> deadline(Map<String, dynamic> body) => _api.post('/calendar/deadline-calculator', body: body);

  /// `GET /lawyers/me/cases` — voqeani ishga bog'lash uchun.
  Future<dynamic> cases() => _api.get('/lawyers/me/cases');
}
