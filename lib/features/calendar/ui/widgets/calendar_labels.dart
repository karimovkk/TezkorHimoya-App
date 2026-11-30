import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/uz_script.dart';

import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/deadline_result.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_days.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_rules.dart';

/// Kalendar matnlari: tur nomi va belgisi, eslatma, sana va vaqt — ilova
/// tilida va yozuvida (kirill, yangi lotin — `inUzScript`).
abstract final class CalendarLabels {
  /// Til tegi (`uz`, `uz_Cyrl`, `ru`, `en`).
  static String langOf(BuildContext context) => Localizations.localeOf(context).toString();

  static String _intl(String lang) => switch (lang.split(RegExp('[-_]')).first.toLowerCase()) {
    'ru' => 'ru',
    'en' => 'en',
    _ => 'uz',
  };

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static final _dayDash = RegExp(r'(\d)-(?=\p{L})', unicode: true);

  /// "23-noyabr" qator oxirida "23-" / "noyabr" bo'lib bo'linmasin (ko'rinmas
  /// bog'lovchi belgi — U+2060).
  static String glue(String s) => s.replaceAllMapped(_dayDash, (m) => '${m[1]}-\u2060');

  /// [format] natijasi ilova yozuvida; `intl` ma'lumoti bo'lmasa — [fallback].
  static String _fmt(DateFormat Function(String loc) format, DateTime d, String lang, String fallback) {
    try {
      return glue(inUzScript(format(_intl(lang)).format(d), lang));
    } catch (_) {
      return fallback;
    }
  }

  /// "Noyabr 2026" / "Ноябрь 2026" / "November 2026".
  static String month(CalendarMonth m, String lang) =>
      _cap(_fmt((loc) => DateFormat('LLLL y', loc), m.first, lang, '${m.month.toString().padLeft(2, '0')}.${m.year}'));

  /// "Chorshanba, 25-noyabr" (yil boshqa bo'lsa — yil bilan).
  static String weekdayDate(DateTime day, String lang, {required DateTime today}) => _cap(
    day.year == today.year
        ? _fmt(DateFormat.MMMMEEEEd, day, lang, formatDate(day))
        : _fmt(DateFormat.yMMMMEEEEd, day, lang, formatDate(day)),
  );

  /// [weekdayDate] ning ko'p kun uchun tezkor varianti (oy to'ri — 42 katak):
  /// formatlovchilar bir marta yasaladi.
  static String Function(DateTime day) weekdayDateFormatter(String lang, {required DateTime today}) {
    DateFormat? same;
    DateFormat? other;
    try {
      same = DateFormat.MMMMEEEEd(_intl(lang));
      other = DateFormat.yMMMMEEEEd(_intl(lang));
    } catch (_) {}
    return (day) {
      final f = day.year == today.year ? same : other;
      return f == null ? formatDate(day) : _cap(glue(inUzScript(f.format(day), lang)));
    };
  }

  /// "25-noyabr" (yil boshqa bo'lsa — "25-noyabr, 2027").
  static String shortDate(DateTime day, String lang, {required DateTime today}) => day.year == today.year
      ? _fmt(DateFormat.MMMMd, day, lang, formatDate(day))
      : _fmt(DateFormat.yMMMMd, day, lang, formatDate(day));

  /// Kun sarlavhasi: "Bugun, 23-noyabr", "Ertaga, 24-noyabr" yoki "Chorshanba, 25-noyabr".
  static String dayTitle(AppLocalizations l, DateTime day, String lang, {required DateTime today}) {
    final t = DateTime(today.year, today.month, today.day);
    if (CalendarDays.sameDay(day, t)) return l.calendarDayToday(shortDate(day, lang, today: t));
    if (CalendarDays.sameDay(day, CalendarDays.addDays(t, 1))) {
      return l.calendarDayTomorrow(shortDate(day, lang, today: t));
    }
    return weekdayDate(day, lang, today: t);
  }

  /// "10:00" yoki "10:00–11:30" (mahalliy vaqt).
  static String timeRange(CalendarEvent e) {
    final start = formatTime(e.startsAt);
    final end = e.endsAt;
    if (end == null || e.startsAt == null || !end.isAfter(e.startsAt!)) return start;
    return '$start–${formatTime(end)}';
  }

  /// "HH:MM" (soat va daqiqa).
  static String clock(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static String type(AppLocalizations l, String type) => switch (CalendarRules.kindOf(type)) {
    CalendarEventKind.hearing => l.calendarTypeHearing,
    CalendarEventKind.investigative => l.calendarTypeInvestigative,
    CalendarEventKind.meeting => l.calendarTypeMeeting,
    CalendarEventKind.filingDeadline => l.calendarTypeFilingDeadline,
    CalendarEventKind.appealDeadline => l.calendarTypeAppealDeadline,
    CalendarEventKind.deadline => l.calendarTypeDeadline,
    CalendarEventKind.other => l.calendarTypeOther,
  };

  static const _glyphs = 'assets/images/glyphs';

  /// Kalendar glifi (bosh, bo'sh holat, "Telefon kalendariga qo'shish").
  static const calendarGlyph = '$_glyphs/calendar.png';

  /// Muddat kalkulyatori glifi.
  static const timerGlyph = '$_glyphs/timer.png';

  /// Tur glifi (fonsiz, bir rangli rasm — "Xizmatlar" uslubi). `AppIcons.scales`
  /// gavel bilan bir kod nuqtasida — shuning uchun rasm yo'li to'g'ridan-to'g'ri.
  static String typeGlyph(String type) => switch (CalendarRules.kindOf(type)) {
    CalendarEventKind.hearing => '$_glyphs/gavel.png',
    CalendarEventKind.investigative => '$_glyphs/policy.png',
    CalendarEventKind.meeting => '$_glyphs/handshake.png',
    CalendarEventKind.filingDeadline => '$_glyphs/document.png',
    CalendarEventKind.appealDeadline => '$_glyphs/scales.png',
    CalendarEventKind.deadline => '$_glyphs/hourglass.png',
    CalendarEventKind.other => calendarGlyph,
  };

  /// Muddat turi glifi (kalkulyator kartalari).
  static String deadlineGlyph(DeadlineKind k) => switch (k) {
    DeadlineKind.appeal => '$_glyphs/scales.png',
    DeadlineKind.document => '$_glyphs/document.png',
    DeadlineKind.complaint => '$_glyphs/campaign.png',
    DeadlineKind.general => '$_glyphs/hourglass.png',
  };

  /// "30 daqiqa oldin", "1 soat oldin", "1 kun oldin"; null — "Eslatmasiz".
  static String reminder(AppLocalizations l, int? minutes) {
    if (minutes == null) return l.calendarReminderNone;
    final (n, unit) = CalendarRules.reminderParts(minutes);
    return switch (unit) {
      ReminderUnit.atStart => l.calendarReminderAtStart,
      ReminderUnit.minutes => l.calendarReminderMinutes(n),
      ReminderUnit.hours => l.calendarReminderHours(n),
      ReminderUnit.days => l.calendarReminderDays(n),
    };
  }

  /// Eslatma kapsulasi (formada; bo'lim nomi "Eslatma" — "oldin"siz):
  /// "30 daqiqa", "1 soat", "1 kun"; 0 — "Boshlanish vaqtida".
  static String reminderChip(AppLocalizations l, int minutes) {
    final (n, unit) = CalendarRules.reminderParts(minutes);
    return switch (unit) {
      ReminderUnit.atStart => l.calendarReminderAtStart,
      ReminderUnit.minutes => l.calendarReminderChipMinutes(n),
      ReminderUnit.hours => l.calendarReminderChipHours(n),
      ReminderUnit.days => l.calendarReminderChipDays(n),
    };
  }

  /// Voqea vaqti: "Seshanba, 24-noyabr · 10:00–11:30" (sana — [dayTitle]).
  static String when(AppLocalizations l, CalendarEvent e, String lang, {required DateTime today}) {
    final start = e.startsAt;
    return [
      if (start != null) dayTitle(l, CalendarDays.dayOf(start), lang, today: today),
      timeRange(e),
    ].where((s) => s.isNotEmpty).join(' · ');
  }

  /// Voqea holati (rejalashtirilgan bo'lsa — '').
  static String status(AppLocalizations l, CalendarEvent e) {
    if (CalendarRules.cancelled(e)) return l.calendarStatusCancelled;
    if (CalendarRules.finished(e)) return l.calendarStatusDone;
    return '';
  }

  static String deadlineKind(AppLocalizations l, DeadlineKind k) => switch (k) {
    DeadlineKind.appeal => l.calendarCalcAppeal,
    DeadlineKind.document => l.calendarCalcDocument,
    DeadlineKind.complaint => l.calendarCalcComplaint,
    DeadlineKind.general => l.calendarCalcGeneral,
  };

  /// Backend qoidasi: apellyatsiya — 1 oy, hujjat — 10 kun, shikoyat — 30 kun, umumiy — 7 kun.
  static String deadlineRule(AppLocalizations l, DeadlineKind k) => switch (k) {
    DeadlineKind.appeal => l.calendarCalcRuleMonth,
    DeadlineKind.document => l.calendarCalcRuleDays(10),
    DeadlineKind.complaint => l.calendarCalcRuleDays(30),
    DeadlineKind.general => l.calendarCalcRuleDays(7),
  };
}
