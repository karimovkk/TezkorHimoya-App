import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';

/// Voqea turi (ekranda belgi va nom; rang-barang emas).
enum CalendarEventKind { hearing, investigative, meeting, filingDeadline, appealDeadline, deadline, other }

/// Eslatma vaqtining birligi ("30 daqiqa", "1 soat", "1 kun oldin").
enum ReminderUnit { atStart, minutes, hours, days }

/// Kalendar qoidalari (web `CalendarPanel.tsx` bilan bir xil).
abstract final class CalendarRules {
  /// Formada tanlanadigan turlar (web `TYPES`).
  static const creatableTypes = ['hearing', 'investigative', 'meeting', 'filing_deadline', 'appeal_deadline'];

  /// Eslatma variantlari (daqiqa; null — eslatmasiz), web `REMINDERS`.
  static const reminderPresets = <int?>[null, 15, 30, 60, 1440];

  /// Yangi voqeadagi eslatma.
  static const defaultReminder = 30;

  /// Vaqt tanlanmasa — 09:00 (web ham shunday).
  static const defaultStartHour = 9;

  /// Muddat kalkulyatori yozuvidagi eslatma (backend qoidasi): 1 kun oldin.
  static const deadlineReminderDays = 1;

  static CalendarEventKind kindOf(String type) => switch (type.trim().toLowerCase()) {
    'hearing' || 'court' || 'court_hearing' => CalendarEventKind.hearing,
    'investigative' || 'investigation' => CalendarEventKind.investigative,
    'meeting' || 'call' || 'consultation' => CalendarEventKind.meeting,
    'filing_deadline' || 'document' || 'document_deadline' => CalendarEventKind.filingDeadline,
    'appeal_deadline' || 'appeal' => CalendarEventKind.appealDeadline,
    'deadline' || 'complaint' || 'general' => CalendarEventKind.deadline,
    _ => CalendarEventKind.other,
  };

  static bool cancelled(CalendarEvent e) => const {'cancelled', 'canceled'}.contains(e.status);

  /// O'tkazilgan (yakunlangan) voqea.
  static bool finished(CalendarEvent e) => const {'done', 'completed', 'archived'}.contains(e.status);

  /// Eslatma qatori ko'rsatiladimi: backend rejalashtirgan va vaqti ma'lum.
  static bool showsReminder(CalendarEvent e) => e.reminderScheduled && e.reminderMinutes != null;

  /// Eslatma: son va birlik (web `beforeLabel`: butun kun — kun, butun soat —
  /// soat, qolgani — daqiqa).
  static (int, ReminderUnit) reminderParts(int minutes) {
    if (minutes <= 0) return (0, ReminderUnit.atStart);
    if (minutes % 1440 == 0) return (minutes ~/ 1440, ReminderUnit.days);
    if (minutes % 60 == 0) return (minutes ~/ 60, ReminderUnit.hours);
    return (minutes, ReminderUnit.minutes);
  }

  /// `.ics` fayl nomi sarlavhadan: lotin va kirill harflar, raqamlar va "-"
  /// qoladi, qolgani "_" (ketma-ketligi bitta); ko'pi bilan 40 belgi; bo'sh
  /// bo'lsa — `event`. Web: `title.replace(/[^\w\d-]+/g, "_").slice(0, 40) || "event"`.
  static String icsFileName(String title) {
    var s = title.replaceAll(RegExp(r'[^A-Za-z0-9\-Ѐ-ӿ]+'), '_');
    s = s.replaceAll(RegExp(r'^_+'), '');
    if (s.length > 40) s = s.substring(0, 40);
    s = s.replaceAll(RegExp(r'_+$'), '');
    return '${s.isEmpty ? 'event' : s}.ics';
  }
}
