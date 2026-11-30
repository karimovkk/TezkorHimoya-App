import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Backend kalendarda nimani qo'llaydi (2026-11-24, iOS kalendari bilan
/// tenglik): har imkoniyat uchun bitta belgi. O'CHIQ imkoniyatning maydoni
/// formada ko'rsatilmaydi va so'rovga qo'shilmaydi — ilova hech narsani
/// "saqladim" deb aldamaydi va yozilgan narsa jimgina yo'qolmaydi. Backend
/// shu maydonni qo'shgach — tegishli belgi yoqiladi ([today] da).
///
/// Bugun backendda bor (web va `MD/mobile/2026-09-29__LEXGO_MOBILE_APP_API_GUIDE.md`):
/// `GET/POST/DELETE /calendar-events`, `PATCH /calendar-events/{id}`
/// (hujjatda bor, web ishlatmaydi — [edit]; 404/405 bo'lsa sessiya
/// davomida o'chadi), `…/{id}/ical`, `POST /calendar/deadline-calculator`,
/// `GET /calendar/business-hours` (bayram kunlari).
/// Maydonlar: `type`, `title`, `starts_at`, `ends_at`, `location`,
/// `reminder_minutes_before` (bitta eslatma), `case_id`.
@immutable
class CalendarCaps {
  const CalendarCaps({
    this.edit = true,
    this.allDay = false,
    this.timeZone = false,
    this.recurrence = false,
    this.travelTime = false,
    this.categories = false,
    this.attendees = false,
    this.alerts = false,
    this.availability = false,
    this.attachments = false,
    this.url = false,
    this.notes = false,
    this.search = false,
    this.feed = false,
  });

  /// `PATCH /calendar-events/{id}` — tahrirlash, surib ko'chirish va cho'zish.
  final bool edit;

  /// `all_day`.
  final bool allDay;

  /// `time_zone` (IANA).
  final bool timeZone;

  /// `rrule` + `exdates` + takrorni o'zgartirishda `scope` (`this|following|all`).
  final bool recurrence;

  /// `travel_time_minutes`.
  final bool travelTime;

  /// `GET /calendar-categories` va `calendar_id` (rangli kalendarlar).
  final bool categories;

  /// `attendees[]` va javob (`POST /calendar-events/{id}/rsvp`).
  final bool attendees;

  /// Ikkinchi eslatma: `alerts[]` (daqiqa oldin).
  final bool alerts;

  /// `availability`: `busy` / `free`.
  final bool availability;

  /// `attachment_file_ids[]` ("Fayllarim"dan).
  final bool attachments;

  /// `url`.
  final bool url;

  /// `notes`.
  final bool notes;

  /// Server qidiruvi: `GET /calendar-events?q=` (aks holda — yuklanganlar ichida).
  final bool search;

  /// Telefon kalendariga ulanadigan havola: `GET /calendar/feed` → `{url}`.
  final bool feed;

  /// Bugungi backend.
  static const today = CalendarCaps();

  /// Hammasi o'chiq (eski shartnoma — testlar).
  static const none = CalendarCaps(edit: false);

  /// Hammasi yoqilgan (testlar va ko'rinishlar: backend tayyor bo'lgandagi holat).
  static const all = CalendarCaps(
    allDay: true,
    timeZone: true,
    recurrence: true,
    travelTime: true,
    categories: true,
    attendees: true,
    alerts: true,
    availability: true,
    attachments: true,
    url: true,
    notes: true,
    search: true,
    feed: true,
  );

  CalendarCaps copyWith({bool? edit}) => CalendarCaps(
    edit: edit ?? this.edit,
    allDay: allDay,
    timeZone: timeZone,
    recurrence: recurrence,
    travelTime: travelTime,
    categories: categories,
    attendees: attendees,
    alerts: alerts,
    availability: availability,
    attachments: attachments,
    url: url,
    notes: notes,
    search: search,
    feed: feed,
  );
}

/// Backend imkoniyatlari (testlarda almashtiriladi).
final calendarCapsProvider = Provider<CalendarCaps>((ref) => CalendarCaps.today);
