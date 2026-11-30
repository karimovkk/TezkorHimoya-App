import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/deadline_result.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_rules.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_labels.dart';

void main() {
  test('tur: web turlari va boshqa nomlar', () {
    expect(CalendarRules.kindOf('hearing'), CalendarEventKind.hearing);
    expect(CalendarRules.kindOf(' COURT '), CalendarEventKind.hearing);
    expect(CalendarRules.kindOf('investigative'), CalendarEventKind.investigative);
    expect(CalendarRules.kindOf('meeting'), CalendarEventKind.meeting);
    expect(CalendarRules.kindOf('filing_deadline'), CalendarEventKind.filingDeadline);
    expect(CalendarRules.kindOf('appeal_deadline'), CalendarEventKind.appealDeadline);
    expect(CalendarRules.kindOf('deadline'), CalendarEventKind.deadline);
    expect(CalendarRules.kindOf('task'), CalendarEventKind.other);
    expect(CalendarRules.creatableTypes, ['hearing', 'investigative', 'meeting', 'filing_deadline', 'appeal_deadline']);
    expect(CalendarRules.reminderPresets, [null, 15, 30, 60, 1440]);
    expect(CalendarRules.defaultReminder, 30);
  });

  test('eslatma birligi (web beforeLabel)', () {
    expect(CalendarRules.reminderParts(15), (15, ReminderUnit.minutes));
    expect(CalendarRules.reminderParts(60), (1, ReminderUnit.hours));
    expect(CalendarRules.reminderParts(90), (90, ReminderUnit.minutes));
    expect(CalendarRules.reminderParts(120), (2, ReminderUnit.hours));
    expect(CalendarRules.reminderParts(1440), (1, ReminderUnit.days));
    expect(CalendarRules.reminderParts(2880), (2, ReminderUnit.days));
    expect(CalendarRules.reminderParts(0), (0, ReminderUnit.atStart));
  });

  test('eslatma matnlari 4 tilda', () {
    for (final lang in ['uz', 'ru', 'en']) {
      final l = lookupAppLocalizations(Locale(lang));
      expect(CalendarLabels.reminder(l, null), l.calendarReminderNone);
      expect(CalendarLabels.reminder(l, 30), l.calendarReminderMinutes(30));
      expect(CalendarLabels.reminder(l, 60), l.calendarReminderHours(1));
      expect(CalendarLabels.reminder(l, 1440), l.calendarReminderDays(1));
    }
    final uz = lookupAppLocalizations(const Locale('uz'));
    expect(CalendarLabels.reminder(uz, 30), '30 daqiqa oldin');
    expect(CalendarLabels.reminder(uz, 1440), '1 kun oldin');
    final en = lookupAppLocalizations(const Locale('en'));
    expect(CalendarLabels.reminder(en, 60), '1 hour before');
    expect(CalendarLabels.reminder(en, 2880), '2 days before');
  });

  test('eslatma kapsulalari ("oldin"siz) va tur glif rasmlari', () {
    final uz = lookupAppLocalizations(const Locale('uz'));
    expect(CalendarLabels.reminderChip(uz, 15), '15 daqiqa');
    expect(CalendarLabels.reminderChip(uz, 60), '1 soat');
    expect(CalendarLabels.reminderChip(uz, 1440), '1 kun');
    expect(CalendarLabels.reminderChip(uz, 0), uz.calendarReminderAtStart);
    final ru = lookupAppLocalizations(const Locale('ru'));
    expect(CalendarLabels.reminderChip(ru, 30), '30 минут');
    expect(CalendarLabels.reminderChip(ru, 60), '1 час');
    expect(CalendarLabels.reminderChip(ru, 1440), '1 день');
    final en = lookupAppLocalizations(const Locale('en'));
    expect(CalendarLabels.reminderChip(en, 120), '2 hours');
    for (final t in [...CalendarRules.creatableTypes, 'deadline', 'task']) {
      expect(File(CalendarLabels.typeGlyph(t)).existsSync(), isTrue, reason: t);
    }
    expect(CalendarLabels.typeGlyph('appeal_deadline'), endsWith('scales.png'), reason: 'not the gavel code point');
    for (final k in DeadlineKind.values) {
      expect(File(CalendarLabels.deadlineGlyph(k)).existsSync(), isTrue, reason: k.code);
    }
    expect(File(CalendarLabels.calendarGlyph).existsSync(), isTrue);
    expect(File(CalendarLabels.timerGlyph).existsSync(), isTrue);
  });

  test('muddat kalkulyatori qoidalari (backend: 1 oy, 10, 30, 7 kun)', () {
    final l = lookupAppLocalizations(const Locale('uz'));
    expect(CalendarLabels.deadlineRule(l, DeadlineKind.appeal), '1 oy');
    expect(CalendarLabels.deadlineRule(l, DeadlineKind.document), '10 kun');
    expect(CalendarLabels.deadlineRule(l, DeadlineKind.complaint), '30 kun');
    expect(CalendarLabels.deadlineRule(l, DeadlineKind.general), '7 kun');
    expect(DeadlineKind.values.map((k) => k.code), ['appeal', 'document', 'complaint', 'general']);
  });

  group('.ics fayl nomi (sarlavhadan, xavfsiz, ≤ 40 belgi)', () {
    test('lotin: bo\'shliq va belgilar "_" bo\'ladi', () {
      expect(CalendarRules.icsFileName("Mehnat nizosi bo'yicha majlis"), 'Mehnat_nizosi_bo_yicha_majlis.ics');
      expect(CalendarRules.icsFileName('  Sud: 2-instansiya!  '), 'Sud_2-instansiya.ics');
    });

    test('kirill harflari saqlanadi', () {
      expect(CalendarRules.icsFileName('Суд мажлиси'), 'Суд_мажлиси.ics');
      expect(CalendarRules.icsFileName('Ўқиш ҳақида'), 'Ўқиш_ҳақида.ics');
    });

    test('40 belgidan uzun — kesiladi, oxiridagi "_" olib tashlanadi', () {
      final name = CalendarRules.icsFileName('${'a' * 39} bbbb');
      expect(name, '${'a' * 39}.ics');
      final long = CalendarRules.icsFileName('x' * 80);
      expect(long, '${'x' * 40}.ics');
    });

    test('bo\'sh yoki faqat belgilar — event.ics', () {
      expect(CalendarRules.icsFileName(''), 'event.ics');
      expect(CalendarRules.icsFileName('«»!?/\\'), 'event.ics');
      expect(CalendarRules.icsFileName('../../etc/passwd'), 'etc_passwd.ics', reason: 'yo\'l belgilari qolmaydi');
    });
  });

  test('holat: bekor qilingan, o\'tkazilgan; eslatma belgisi', () {
    const base = CalendarEvent(id: 'a', type: 'hearing', title: 'T');
    expect(CalendarRules.cancelled(const CalendarEvent(id: 'a', type: 't', title: 't', status: 'canceled')), isTrue);
    expect(CalendarRules.finished(const CalendarEvent(id: 'a', type: 't', title: 't', status: 'done')), isTrue);
    expect(CalendarRules.cancelled(base), isFalse);
    expect(CalendarRules.showsReminder(base), isFalse);
    expect(
      CalendarRules.showsReminder(
        const CalendarEvent(id: 'a', type: 't', title: 't', reminderMinutes: 30, reminderScheduled: true),
      ),
      isTrue,
    );
    expect(
      CalendarRules.showsReminder(const CalendarEvent(id: 'a', type: 't', title: 't', reminderMinutes: 30)),
      isFalse,
      reason: 'rejalashtirilmagan eslatma ko\'rsatilmaydi (web kabi)',
    );
  });

  test('"23-noyabr" qator oxirida bo\'linmaydi', () {
    expect(CalendarLabels.glue('Bugun, 23-noyabr'), 'Bugun, 23-⁠noyabr');
    expect(CalendarLabels.glue('23-ноябрь'), '23-⁠ноябрь');
    expect(CalendarLabels.glue('10:00–11:30'), '10:00–11:30');
  });
}
