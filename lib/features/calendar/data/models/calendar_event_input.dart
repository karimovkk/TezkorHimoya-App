/// Yangi yoki o'zgartirilgan voqea (`POST /calendar-events`,
/// `PATCH /calendar-events/{id}`): vaqtlar lahza sifatida beriladi va ISO
/// (UTC) qilib yuboriladi — web `new Date('YYYY-MM-DDTHH:MM').toISOString()`
/// bilan bir xil.
///
/// iOS kalendari bilan teng maydonlar (kun bo'yi, vaqt mintaqasi,
/// takrorlash, yo'l vaqti, kalendar, taklif etilganlar, ikkinchi eslatma,
/// band/bo'sh, biriktirmalar, havola, izoh) faqat backend qo'llasa
/// yuboriladi ([CalendarCaps]); o'chiq imkoniyat maydoni tanaga kirmaydi.
///
/// Web: `createCalendarEvent`, `CalendarEventInput` (`law/lib/services/backend.ts`).
library;

import 'package:tezkor_himoya_app/features/calendar/data/calendar_caps.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_attendee.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';

class CalendarEventInput {
  const CalendarEventInput({
    required this.type,
    required this.title,
    required this.startsAt,
    this.endsAt,
    this.location = '',
    this.reminderMinutes,
    this.caseId = '',
    this.allDay = false,
    this.timeZone = '',
    this.rrule = '',
    this.travelMinutes,
    this.categoryId = '',
    this.attendees = const [],
    this.alerts = const [],
    this.busy = true,
    this.attachmentIds = const [],
    this.url = '',
    this.notes = '',
  });

  final String type;
  final String title;

  /// Boshlanish lahzasi (mahalliy yoki UTC — yuborishda UTC).
  final DateTime startsAt;

  /// Tugash lahzasi (null — yo'q). Kun bo'yi voqeada — oxirgi kundan keyingi kun boshi.
  final DateTime? endsAt;
  final String location;

  /// Birinchi eslatma (daqiqa oldin; null — eslatmasiz).
  final int? reminderMinutes;
  final String caseId;
  final bool allDay;
  final String timeZone;

  /// RFC 5545 `RRULE` ('' — takrorlanmaydi).
  final String rrule;
  final int? travelMinutes;
  final String categoryId;
  final List<CalendarAttendee> attendees;

  /// Qo'shimcha eslatmalar ([reminderMinutes] dan keyin).
  final List<int> alerts;
  final bool busy;
  final List<String> attachmentIds;
  final String url;
  final String notes;

  /// Hamma eslatmalar tartibda, takrorsiz.
  List<int> get allAlerts {
    final out = <int>[];
    for (final m in [?reminderMinutes, ...alerts]) {
      if (!out.contains(m)) out.add(m);
    }
    return out;
  }

  Map<String, dynamic> toJson([CalendarCaps caps = CalendarCaps.none]) {
    final end = endsAt;
    final alertList = allAlerts;
    return {
      'type': type,
      'title': title.trim(),
      'starts_at': startsAt.toUtc().toIso8601String(),
      // Tugash boshlanishdan keyin bo'lsagina (web ham shunday).
      if (end != null && end.isAfter(startsAt)) 'ends_at': end.toUtc().toIso8601String(),
      if (location.trim().isNotEmpty) 'location': location.trim(),
      if (reminderMinutes != null && (reminderMinutes! >= 0 || (caps.allDay && allDay)))
        'reminder_minutes_before': reminderMinutes,
      if (caseId.trim().isNotEmpty) 'case_id': caseId.trim(),
      if (caps.allDay) 'all_day': allDay,
      if (caps.timeZone && timeZone.trim().isNotEmpty) 'time_zone': timeZone.trim(),
      if (caps.recurrence && rrule.trim().isNotEmpty) 'rrule': rrule.trim(),
      if (caps.travelTime && travelMinutes != null && travelMinutes! > 0) 'travel_time_minutes': travelMinutes,
      if (caps.categories && categoryId.trim().isNotEmpty) 'calendar_id': categoryId.trim(),
      if (caps.attendees && attendees.isNotEmpty) 'attendees': [for (final a in attendees) a.toJson()],
      if (caps.alerts && alertList.isNotEmpty) 'alerts': alertList,
      if (caps.availability) 'availability': busy ? 'busy' : 'free',
      if (caps.attachments && attachmentIds.isNotEmpty) 'attachment_file_ids': attachmentIds,
      if (caps.url && url.trim().isNotEmpty) 'url': url.trim(),
      if (caps.notes && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };
  }

  /// `PATCH /calendar-events/{id}`: [toJson] maydonlari, avval bo'lib endi
  /// olib tashlangan ixtiyoriy maydon — `null` (faqat backend qo'llaydigan
  /// maydonlar). [keepEnd] — tugash vaqti o'zgarmaydi (yuborilmaydi).
  Map<String, dynamic> toPatchJson(CalendarEvent before, {CalendarCaps caps = CalendarCaps.none, bool keepEnd = false}) {
    final body = toJson(caps);
    void clear(String key, bool had) {
      if (!body.containsKey(key) && had) body[key] = null;
    }

    if (keepEnd) {
      body.remove('ends_at');
    } else {
      clear('ends_at', before.endsAt != null);
    }
    clear('location', before.location.isNotEmpty);
    clear('reminder_minutes_before', before.reminderMinutes != null);
    clear('case_id', before.caseId.isNotEmpty);
    if (caps.timeZone) clear('time_zone', before.timeZone.isNotEmpty);
    if (caps.recurrence) clear('rrule', before.rrule.isNotEmpty);
    if (caps.travelTime) clear('travel_time_minutes', before.travelMinutes != null);
    if (caps.categories) clear('calendar_id', before.categoryId.isNotEmpty);
    if (caps.attendees && attendees.isEmpty && before.attendees.isNotEmpty) body['attendees'] = <Object>[];
    if (caps.alerts && body['alerts'] == null && before.allAlerts.isNotEmpty) body['alerts'] = <Object>[];
    if (caps.attachments && attachmentIds.isEmpty && before.attachments.isNotEmpty) {
      body['attachment_file_ids'] = <Object>[];
    }
    if (caps.url) clear('url', before.url.isNotEmpty);
    if (caps.notes) clear('notes', before.notes.isNotEmpty);
    return body;
  }
}
