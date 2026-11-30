import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/tasks/day_tasks.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_calendar.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/page_flip.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event_input.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_days.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_rules.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/calendar_event_form_screen.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/calendar_screen.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_event_sheet.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_labels.dart';

import '../../../test_preview/fakes/calendar_fakes.dart';
import 'calendar_test_harness.dart';

// "Kalendar" sahifasi (2026-11-24 qayta dizayn, egasi: "template dizaynlari
// umuman bo'lmasin" — `design/references/image copy 55.png`): daftar-kalendar
// va varaqlanish, "Oy | Ro'yxat" yo'q, tanlangan kun kartalari, glifli bo'sh
// karta, "Yaqinlashayotgan" bo'limi (bo'sh bo'lsa — yo'q), vosita kartasi,
// voqea oynasi (.ics, tahrirlash, ish, o'chirish), ?day / ?case / ?new=1.

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));
  // Dushanba, 23-noyabr 2026, 08:00 (sud majlisidan oldin).
  final now = DateTime(2026, 11, 23, 8);
  final today = DateTime(2026, 11, 23);

  Future<PreviewCalendarRepository> pump(
    WidgetTester tester, {
    Widget screen = const CalendarScreen(),
    PreviewCalendarRepository? repo,
    SessionController Function()? session,
    double height = 2200,
    Map<String, List<DayTask>> tasks = const {},
  }) async {
    final r = repo ?? PreviewCalendarRepository(now: now);
    await pumpScreen(
      tester,
      screen,
      overrides: sellerOverrides(
        calendarPreviewOverrides(repo: r, now: now, tasks: tasks),
        session: session,
      ),
      height: height,
    );
    return r;
  }

  /// Varaqlanish va almashish tugashi uchun.
  Future<void> settle(WidgetTester tester) => frames(tester, 9);

  /// Ro'yxatning pastidagi narsa ekranga suriladi (ekrandan tashqarisi ham topiladi).
  Future<Finder> reveal(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(ValueKey(key), skipOffstage: false));
    await tester.pump();
    return find.byKey(ValueKey(key));
  }

  Future<void> openEvent(WidgetTester tester, String id, {String where = 'day'}) async {
    await tester.tap(await reveal(tester, 'calendar-event-$where-$id'));
    await frames(tester, 6);
  }

  testWidgets('notebook on top; no "Month | List" toggle; today\'s events as cards', (tester) async {
    await pump(tester);
    expect(find.byType(NotebookCalendar), findsOneWidget);
    expect(find.byType(CapsuleFilterBar<bool>), findsNothing, reason: 'no view toggle');
    expect(find.text(CalendarLabels.month(const CalendarMonth(2026, 11), 'uz')), findsOneWidget);
    expect(find.text(CalendarLabels.dayTitle(l, today, 'uz', today: today)), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-event-day-ev-hearing')), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-event-day-ev-meeting')), findsOneWidget);
    // Kartada: vaqt (boshlanishi va tugashi), tur, eslatma va ish nomi.
    final hearing = find.byKey(const ValueKey('calendar-event-day-ev-hearing'));
    expect(find.descendant(of: hearing, matching: find.text('10:00')), findsOneWidget);
    expect(find.descendant(of: hearing, matching: find.text('11:30')), findsOneWidget);
    expect(find.text(l.calendarTypeHearing), findsWidgets);
    expect(find.text(l.calendarReminderMinutes(30)), findsWidgets);
    expect(find.text('Mehnat nizosi — ishga tiklash'), findsWidgets);
    // "Bugun" — bugun tanlangan, tugma kerak emas.
    expect(find.byKey(const ValueKey('calendar-today')), findsNothing);
    // Muddat kalkulyatori olib tashlangan (egasi, 2026-11-25).
    expect(find.byKey(const ValueKey('calendar-open-calculator'), skipOffstage: false), findsNothing);
  });

  testWidgets('selecting a day switches the cards smoothly; an empty day is a glyph card with "Add event"', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('calendar-day-2026-11-26')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    // Almashish paytida ikkalasi ham bor (eskisi so'nmoqda).
    expect(find.byKey(const ValueKey('calendar-event-day-ev-investigative')), findsOneWidget);
    await settle(tester);
    expect(find.byKey(const ValueKey('calendar-event-day-ev-investigative')), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-event-day-ev-hearing')), findsNothing);
    expect(find.byKey(const ValueKey('calendar-today')), findsOneWidget, reason: '"Today" appears');

    await tester.tap(find.byKey(const ValueKey('calendar-day-2026-11-25')));
    await settle(tester);
    expect(find.text(l.calendarDayEmpty), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-add-for-day')), findsOneWidget);
    expect(find.text(l.calendarEmptyText), findsNothing, reason: 'the calendar itself is not empty');
  });

  testWidgets('upcoming: grouped by day, the selected day and cancelled ones not repeated', (tester) async {
    await pump(tester);
    expect(find.text(l.calendarUpcoming), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-event-up-ev-hearing')), findsNothing, reason: 'shown above');
    expect(find.byKey(const ValueKey('calendar-event-up-ev-filing')), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-event-up-ev-cancelled')), findsNothing);
    expect(find.byKey(const ValueKey('calendar-event-up-ev-past')), findsNothing);
    expect(
      find.text(CalendarLabels.dayTitle(l, CalendarDays.addDays(today, 1), 'uz', today: today)),
      findsOneWidget,
      reason: '"Ertaga, …" group',
    );
    expect(find.byKey(const ValueKey('calendar-upcoming-more')), findsNothing, reason: 'only 4 upcoming');
  });

  testWidgets('upcoming: "Show more" reveals the next events', (tester) async {
    final repo = PreviewCalendarRepository(now: now);
    for (var i = 0; i < 8; i++) {
      await repo.create(
        CalendarEventInput(type: 'meeting', title: 'Uchrashuv $i', startsAt: DateTime(2026, 12, 5 + i, 10)),
      );
    }
    await pump(tester, repo: repo, height: 3200);
    final all = find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('calendar-event-up-'),
      skipOffstage: false,
    );
    expect(all, findsNWidgets(CalendarScreen.upcomingStep));
    final more = await reveal(tester, 'calendar-upcoming-more');
    await tester.tap(more);
    await settle(tester);
    expect(all, findsNWidgets(12), reason: 'all 12 upcoming now');
    expect(more, findsNothing);
  });

  testWidgets('month change turns the page, loads the next page range; "Today" returns', (tester) async {
    final repo = await pump(tester);
    final before = repo.listCalls.length;
    await tester.tap(find.byKey(const ValueKey('notebook-next')));
    await tester.pump();
    expect(find.byType(PageFlipLayer), findsNWidgets(2), reason: 'the page turns');
    await settle(tester);
    expect(find.byType(PageFlipLayer), findsOneWidget);
    expect(repo.listCalls.length, greaterThan(before));
    expect(repo.listCalls.last.from, CalendarDays.pageRange(const CalendarMonth(2026, 12)).from);
    expect(find.text(CalendarLabels.month(const CalendarMonth(2026, 12), 'uz')), findsOneWidget);
    // Bugun boshqa oyda — 1-dekabr tanlanadi.
    expect(find.text(CalendarLabels.dayTitle(l, DateTime(2026, 12), 'uz', today: today)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('calendar-today')));
    await settle(tester);
    expect(find.text(CalendarLabels.month(const CalendarMonth(2026, 11), 'uz')), findsOneWidget);
    expect(find.text(CalendarLabels.dayTitle(l, today, 'uz', today: today)), findsOneWidget);
  });

  testWidgets('swiping the notebook changes the month (left — next, right — previous)', (tester) async {
    await pump(tester);
    await tester.fling(find.byKey(const ValueKey('calendar-day-2026-11-11')), const Offset(-260, 0), 1200);
    await settle(tester);
    expect(find.text(CalendarLabels.month(const CalendarMonth(2026, 12), 'uz')), findsOneWidget);
    await tester.fling(find.byKey(const ValueKey('calendar-day-2026-12-09')), const Offset(260, 0), 1200);
    await settle(tester);
    expect(find.text(CalendarLabels.month(const CalendarMonth(2026, 11), 'uz')), findsOneWidget);
  });

  testWidgets('pull to refresh reloads the month and the upcoming list', (tester) async {
    final repo = await pump(tester);
    final before = repo.listCalls.length;
    // RefreshIndicator yoyiladi: tortish ko'rinish balandligining ~25% idan oshishi kerak.
    await tester.drag(find.byType(ListView).first, const Offset(0, 900));
    await frames(tester, 14);
    expect(repo.listCalls.length, greaterThanOrEqualTo(before + 2));
  });

  testWidgets('event sheet: glyph header and actions; delete — at once, rolls back on error, retry works', (
    tester,
  ) async {
    final repo = await pump(tester);
    repo
      ..failDelete = true
      ..gate = Completer<void>();
    await openEvent(tester, 'ev-hearing');
    expect(find.byType(CalendarEventSheet), findsOneWidget);
    expect(find.text("Mehnat nizosi bo'yicha dastlabki majlis"), findsWidgets);
    for (final k in ['calendar-action-ics', 'calendar-action-edit', 'calendar-action-case', 'calendar-action-delete']) {
      expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
    }
    await tester.tap(find.text(l.calendarActionDelete));
    await frames(tester, 6);
    expect(find.text(l.calendarDeleteTitle), findsOneWidget);
    await tester.tap(find.text(l.commonDelete).last);
    await frames(tester, 4);
    expect(find.byKey(const ValueKey('calendar-event-day-ev-hearing')), findsNothing, reason: 'optimistic');
    repo.gate!.complete();
    await settle(tester);
    expect(find.byKey(const ValueKey('calendar-event-day-ev-hearing')), findsOneWidget, reason: 'came back');
    expect(find.text(l.calendarDeleteFailed), findsOneWidget);
    repo
      ..failDelete = false
      ..gate = null;
    await tester.tap(find.text(l.commonRetry));
    await settle(tester);
    expect(repo.deleted, ['ev-hearing', 'ev-hearing']);
    expect(find.byKey(const ValueKey('calendar-event-day-ev-hearing')), findsNothing);
    expect(find.text(l.calendarDeleted), findsOneWidget);
  });

  testWidgets('.ics: loaded with Bearer, named from the title; on error "Retry"', (tester) async {
    calendarExportedFiles.clear();
    final repo = await pump(tester);
    await openEvent(tester, 'ev-hearing');
    await tester.tap(find.text(l.calendarActionIcs));
    await frames(tester, 6);
    expect(repo.icalCalls, ['ev-hearing']);
    final file = calendarExportedFiles.single;
    expect(file.fileName, CalendarRules.icsFileName("Mehnat nizosi bo'yicha dastlabki majlis"));
    expect(file.fileName, 'Mehnat_nizosi_bo_yicha_dastlabki_majlis.ics');
    expect(file.contentType, startsWith('text/calendar'));
    expect(utf8.decode(file.bytes), contains('BEGIN:VCALENDAR'));

    repo.failIcal = true;
    await openEvent(tester, 'ev-meeting');
    await tester.tap(find.text(l.calendarActionIcs));
    await frames(tester, 6);
    expect(find.text(l.calendarIcsFailed), findsOneWidget);
    repo.failIcal = false;
    await tester.tap(find.text(l.commonRetry));
    await frames(tester, 6);
    expect(repo.icalCalls, ['ev-hearing', 'ev-meeting', 'ev-meeting']);
    expect(calendarExportedFiles.last.fileName, 'Mijoz_bilan_uchrashuv_hujjatlarni_kelish.ics');
  });

  testWidgets('edit: the form opens filled in; PATCH sends the change; the card updates', (tester) async {
    final repo = await pump(tester);
    await openEvent(tester, 'ev-meeting');
    await tester.tap(find.byKey(const ValueKey('calendar-action-edit')));
    await frames(tester, 8);
    expect(find.byType(CalendarEventFormScreen), findsOneWidget);
    expect(find.text(l.calendarEditTitle), findsWidgets);
    await tester.enterText(find.byKey(const ValueKey('calendar-form-title')), 'Mijoz bilan uchrashuv: shartnoma');
    await tester.tap(find.byKey(const ValueKey('calendar-form-save')));
    await frames(tester, 20);
    expect(find.byType(CalendarEventFormScreen), findsNothing);
    final (id, body) = repo.updatedBodies.single;
    expect(id, 'ev-meeting');
    expect(body['title'], 'Mijoz bilan uchrashuv: shartnoma');
    expect(body['type'], 'meeting');
    expect(find.text('Mijoz bilan uchrashuv: shartnoma'), findsOneWidget);
    expect(find.text(l.calendarUpdated), findsOneWidget);
  });

  testWidgets('"Open case" — only if "My cases" is open', (tester) async {
    await pump(tester);
    await openEvent(tester, 'ev-hearing');
    expect(find.text(l.calendarActionCase), findsOneWidget);
    await closeScreen(tester);

    final repo = await pump(tester, session: PlainSellerSession.new);
    await openEvent(tester, 'ev-hearing');
    expect(find.text(l.calendarActionCase), findsNothing);
    expect(repo.casesCalls, 0, reason: 'no request to a closed section');
  });

  testWidgets('pending account and 403 — "This section is closed for your account"', (tester) async {
    final repo = await pump(tester, session: PendingSellerSession.new);
    expect(find.text(l.commonPageClosed), findsOneWidget);
    expect(repo.listCalls, isEmpty);
    expect(find.byKey(const ValueKey('calendar-add')), findsNothing);
    await closeScreen(tester);

    await pump(tester, repo: PreviewCalendarRepository(now: now, forbidden: true));
    expect(find.text(l.commonPageClosed), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-add')), findsNothing);
  });

  testWidgets('empty calendar: one designed card with an explanation; no upcoming section, no lone sentence', (
    tester,
  ) async {
    await pump(tester, repo: PreviewCalendarRepository(now: now, empty: true));
    expect(find.text(l.calendarEmptyTitle), findsOneWidget);
    expect(find.text(l.calendarEmptyText), findsOneWidget);
    expect(find.byKey(const ValueKey('calendar-add-for-day')), findsOneWidget);
    expect(find.text(l.calendarUpcoming), findsNothing);
    await tester.tap(find.byKey(const ValueKey('calendar-add-for-day')));
    await frames(tester, 8);
    // Nima qo'shiladi: voqea yoki vazifa.
    expect(find.text(l.calendarAddTask), findsOneWidget);
    await tester.tap(find.text(l.calendarAddEventShort));
    await frames(tester, 8);
    expect(find.byType(CalendarEventFormScreen), findsOneWidget);
  });

  testWidgets('loading: skeleton cards; list error: inline error with retry', (tester) async {
    await pump(tester, repo: PreviewCalendarRepository(now: now, loading: true));
    expect(find.byType(NotebookCalendar), findsOneWidget, reason: 'the notebook is drawn while loading');
    await closeScreen(tester);

    final repo = PreviewCalendarRepository(now: now, failList: true);
    await pump(tester, repo: repo);
    expect(find.text(l.commonRetry), findsWidgets);
    repo.failList = false;
    await tester.tap(find.text(l.commonRetry).first);
    await settle(tester);
    expect(find.byKey(const ValueKey('calendar-event-day-ev-hearing')), findsOneWidget);
  });

  testWidgets('create=true: the form opens; after saving the event is on its day, with a message', (tester) async {
    final repo = await pump(
      tester,
      screen: const CalendarScreen(create: true, caseId: 'case-court', day: '2026-11-27'),
    );
    await frames(tester, 6);
    expect(find.byType(CalendarEventFormScreen), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('calendar-form-title')), 'Ekspert bilan uchrashuv');
    await tester.tap(find.byKey(const ValueKey('calendar-form-save')));
    await frames(tester, 20);
    expect(find.byType(CalendarEventFormScreen), findsNothing);
    final body = repo.createdBodies.single;
    expect(body['type'], 'hearing');
    expect(body['title'], 'Ekspert bilan uchrashuv');
    expect(body['starts_at'], DateTime(2026, 11, 27, 9).toUtc().toIso8601String(), reason: 'empty time — 09:00');
    expect(body['reminder_minutes_before'], 30);
    expect(body['case_id'], 'case-court');
    expect(find.text(l.calendarCreated), findsOneWidget);
    expect(find.text('Ekspert bilan uchrashuv'), findsWidgets);
    expect(find.text(CalendarLabels.dayTitle(l, DateTime(2026, 11, 27), 'uz', today: today)), findsOneWidget);
  });

  testWidgets('no frames when idle (after loading, after a page turn)', (tester) async {
    await pump(tester);
    await frames(tester, 30);
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.tap(find.byKey(const ValueKey('notebook-next')));
    await frames(tester, 30);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('tasks due on the selected day sit under its events; done ones last and struck through', (tester) async {
    await pump(tester, tasks: previewDayTasks(today));
    await tester.ensureVisible(find.byKey(const ValueKey('calendar-task-t1'), skipOffstage: false));
    await tester.pump();
    expect(find.text('${l.calendarDayTasks}\u00a0·\u00a03'), findsOneWidget);
    expect(find.text('Mijozga sud qarorini yuborish'), findsOneWidget);
    final t1 = tester.getTopLeft(find.byKey(const ValueKey('calendar-task-t1'))).dy;
    final t3 = tester.getTopLeft(find.byKey(const ValueKey('calendar-task-t3'))).dy;
    expect(t1, lessThan(t3), reason: 'bajarilgani oxirida');
  });

  testWidgets('"+" asks what to add: event or a task for myself', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('calendar-add')));
    await frames(tester, 8);
    expect(find.text(l.calendarAddChoose), findsOneWidget);
    expect(find.text(l.calendarAddEventShort), findsOneWidget);
    expect(find.text(l.calendarAddTask), findsOneWidget);
  });
}
