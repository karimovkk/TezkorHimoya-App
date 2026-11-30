import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_attachment.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_attendee.dart';

/// Kalendar voqeasi (`GET /calendar-events`, `POST /calendar-events`):
/// sud majlisi, tergov harakati, uchrashuv yoki protsessual muddat.
///
/// Maydonlar ba'zan `payload` ichida yoki boshqa nom bilan keladi — zaxira
/// kalitlari bilan o'qiladi. Vaqtlar UTC ([dateOf]); ekranda — kalendar
/// vaqt mintaqasida (`CalendarZone`).
///
/// iOS kalendari bilan teng maydonlar (2026-11-24: kun bo'yi, izoh, havola,
/// vaqt mintaqasi, yo'l vaqti, band/bo'sh, takrorlash, ikkinchi eslatma,
/// kalendar, taklif etilganlar, biriktirmalar) — backend yuborsa o'qiladi;
/// yuborish `CalendarCaps` orqali.
///
/// Web: `normEvent` (`law/lib/services/backend.ts`).
class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.type,
    required this.title,
    this.caseId = '',
    this.startsAt,
    this.endsAt,
    this.location = '',
    this.status = '',
    this.reminderMinutes,
    this.reminderScheduled = false,
    this.allDay = false,
    this.notes = '',
    this.url = '',
    this.timeZone = '',
    this.travelMinutes,
    this.busy = true,
    this.rrule = '',
    this.exdates = const [],
    this.seriesId = '',
    this.recurrenceId,
    this.alerts = const [],
    this.categoryId = '',
    this.color = '',
    this.attendees = const [],
    this.attachments = const [],
    this.occurrence,
  });

  final String id;

  /// `hearing`, `investigative`, `meeting`, `filing_deadline`,
  /// `appeal_deadline` (boshqasi ham kelishi mumkin — `deadline`, `court` …).
  final String type;
  final String title;

  /// Bog'langan ish ('' — yo'q).
  final String caseId;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String location;

  /// `scheduled`, `done`, `cancelled` … ('' — noma'lum).
  final String status;

  /// Necha daqiqa oldin eslatiladi (null — eslatmasiz).
  final int? reminderMinutes;

  /// Eslatmani backend rejalashtirganmi.
  final bool reminderScheduled;

  /// Kun bo'yi: [startsAt] — kun boshi, [endsAt] — oxirgi kundan keyingi kun boshi.
  final bool allDay;
  final String notes;

  /// Havola (onlayn uchrashuv va h.k.; faqat https ochiladi).
  final String url;

  /// IANA vaqt mintaqasi ('' — ko'rsatilmagan).
  final String timeZone;

  /// Yo'lga ketadigan vaqt (daqiqa; null — yo'q).
  final int? travelMinutes;

  /// Band (true) yoki bo'sh (false) deb ko'rsatiladi.
  final bool busy;

  /// RFC 5545 `RRULE` ('' — takrorlanmaydi).
  final String rrule;

  /// Takrorlanishdan chiqarilgan boshlanishlar (UTC).
  final List<DateTime> exdates;

  /// Alohida o'zgartirilgan takror: seriya id si va asl boshlanishi.
  final String seriesId;
  final DateTime? recurrenceId;

  /// Eslatmalar (daqiqa oldin, tartibda; bo'sh bo'lsa — [reminderMinutes]).
  final List<int> alerts;

  /// Foydalanuvchi kalendari (bo'sh — voqea turi kalendar hisoblanadi).
  final String categoryId;

  /// Backend bergan rang (kalendar rangi; '' — tur rangi).
  final String color;
  final List<CalendarAttendee> attendees;
  final List<CalendarAttachment> attachments;

  /// Ilovada yoyilgan takror: shu nusxaning asl boshlanishi (UTC); seriyaning o'zi — null.
  final DateTime? occurrence;

  bool get isRecurring => rrule.trim().isNotEmpty;

  /// Takroriy seriyaga tegishli (seriya, uning nusxasi yoki alohida o'zgartirilgan takror).
  bool get inSeries => isRecurring || occurrence != null || recurrenceId != null || seriesId.isNotEmpty;

  /// Ro'yxatdagi kalit: takror nusxalari uchun boshlanish bilan.
  String get instanceKey => occurrence == null ? id : '$id@${occurrence!.millisecondsSinceEpoch}';

  /// Hamma eslatmalar (birinchisi — [reminderMinutes]).
  List<int> get allAlerts {
    if (alerts.isNotEmpty) return alerts;
    final r = reminderMinutes;
    return r == null ? const [] : [r];
  }

  static const _keep = Object();

  CalendarEvent copyWith({
    String? id,
    String? type,
    String? title,
    String? caseId,
    Object? startsAt = _keep,
    Object? endsAt = _keep,
    String? location,
    String? status,
    Object? reminderMinutes = _keep,
    bool? reminderScheduled,
    bool? allDay,
    String? notes,
    String? url,
    String? timeZone,
    Object? travelMinutes = _keep,
    bool? busy,
    String? rrule,
    List<DateTime>? exdates,
    List<int>? alerts,
    String? categoryId,
    List<CalendarAttendee>? attendees,
    List<CalendarAttachment>? attachments,
    Object? occurrence = _keep,
  }) => CalendarEvent(
    id: id ?? this.id,
    type: type ?? this.type,
    title: title ?? this.title,
    caseId: caseId ?? this.caseId,
    startsAt: identical(startsAt, _keep) ? this.startsAt : startsAt as DateTime?,
    endsAt: identical(endsAt, _keep) ? this.endsAt : endsAt as DateTime?,
    location: location ?? this.location,
    status: status ?? this.status,
    reminderMinutes: identical(reminderMinutes, _keep) ? this.reminderMinutes : reminderMinutes as int?,
    reminderScheduled: reminderScheduled ?? this.reminderScheduled,
    allDay: allDay ?? this.allDay,
    notes: notes ?? this.notes,
    url: url ?? this.url,
    timeZone: timeZone ?? this.timeZone,
    travelMinutes: identical(travelMinutes, _keep) ? this.travelMinutes : travelMinutes as int?,
    busy: busy ?? this.busy,
    rrule: rrule ?? this.rrule,
    exdates: exdates ?? this.exdates,
    seriesId: seriesId,
    recurrenceId: recurrenceId,
    alerts: alerts ?? this.alerts,
    categoryId: categoryId ?? this.categoryId,
    color: color,
    attendees: attendees ?? this.attendees,
    attachments: attachments ?? this.attachments,
    occurrence: identical(occurrence, _keep) ? this.occurrence : occurrence as DateTime?,
  );

  static bool? _busyOf(Object? availability, Object? busy, Object? transparency) {
    final a = str(availability).trim().toLowerCase();
    if (a == 'free' || a == 'available') return false;
    if (a == 'busy' || a == 'tentative' || a == 'out_of_office') return true;
    if (busy is bool) return busy;
    final t = str(transparency).trim().toLowerCase();
    if (t == 'transparent') return false;
    if (t == 'opaque') return true;
    return null;
  }

  static List<int> _alertsOf(Object? v) {
    final out = <int>[];
    for (final a in listOf(v)) {
      final m = a is Map ? intOrNull(pick(dict(a), const ['minutes_before', 'minutes', 'offset_minutes'])) : intOrNull(a);
      if (m != null && !out.contains(m)) out.add(m);
    }
    return out;
  }

  static String _rruleOf(Object? v) {
    if (v is Map) return str(pick(dict(v), const ['rrule', 'rule'])).trim();
    return str(v).trim();
  }

  factory CalendarEvent.fromJson(Map<String, dynamic> j) {
    final p = dict(j['payload']);
    Object? read(List<String> keys) => pick(j, keys) ?? pick(p, keys);
    Object? defined(List<String> keys) => pickDefined(j, keys) ?? pickDefined(p, keys);
    final category = dict(read(const ['calendar', 'category']));
    return CalendarEvent(
      id: str(read(const ['id', 'event_id'])).trim(),
      type: str(read(const ['type', 'event_type', 'kind'])).trim(),
      title: str(read(const ['title', 'name'])).trim(),
      caseId: str(read(const ['case_id', 'caseId'])).trim(),
      startsAt: dateOf(read(const ['starts_at', 'start_at', 'startsAt', 'start'])),
      endsAt: dateOf(read(const ['ends_at', 'end_at', 'endsAt', 'end'])),
      location: str(read(const ['location', 'place', 'address'])).trim(),
      status: str(read(const ['status'])).trim().toLowerCase(),
      reminderMinutes: intOrNull(
        defined(const ['reminder_minutes_before', 'reminderMinutesBefore', 'reminder_minutes']),
      ),
      reminderScheduled: boolOf(defined(const ['reminder_scheduled', 'reminderScheduled'])),
      allDay: boolOf(defined(const ['all_day', 'allDay', 'is_all_day'])),
      notes: str(read(const ['notes', 'description', 'note'])).trim(),
      url: str(read(const ['url', 'link', 'meeting_url', 'join_url'])).trim(),
      timeZone: str(read(const ['time_zone', 'timezone', 'tz'])).trim(),
      travelMinutes: intOrNull(defined(const ['travel_time_minutes', 'travel_minutes', 'travel_time'])),
      busy:
          _busyOf(
            read(const ['availability', 'show_as']),
            defined(const ['busy', 'is_busy']),
            read(const ['transparency']),
          ) ??
          true,
      rrule: _rruleOf(read(const ['rrule', 'recurrence_rule', 'recurrence'])),
      exdates: [
        for (final x in listOf(read(const ['exdates', 'exdate', 'recurrence_exceptions'])))
          ?dateOf(x),
      ],
      seriesId: str(read(const ['series_id', 'recurring_event_id', 'parent_event_id'])).trim(),
      recurrenceId: dateOf(read(const ['recurrence_id', 'original_start', 'original_starts_at'])),
      alerts: _alertsOf(read(const ['alerts', 'reminders'])),
      categoryId: str(read(const ['calendar_id', 'category_id']) ?? category['id']).trim(),
      color: str(read(const ['color', 'colour']) ?? category['color']).trim().toLowerCase(),
      attendees: [
        for (final a in mapList(read(const ['attendees', 'invitees', 'participants']), CalendarAttendee.fromJson))
          if (a.userId.isNotEmpty || a.email.isNotEmpty || a.name.isNotEmpty) a,
      ],
      attachments: [
        for (final a in mapList(read(const ['attachments', 'files']), CalendarAttachment.fromJson))
          if (a.fileId.isNotEmpty) a,
      ],
    );
  }
}
