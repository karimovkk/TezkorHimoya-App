import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calendar/calendar_settings.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_days.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/calendar_event_form_screen.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_labels.dart';

import '../../../test_preview/fakes/calendar_fakes.dart';
import 'calendar_test_harness.dart';

// "Yangi voqea" / "Voqeani tahrirlash" va muddat kalkulyatori — forma
// to'plami bilan (2026-11-24, egasi: `design/references/image copy 56.png`
// dagi oddiy ro'yxat-forma o'rniga): glifli bosh, tur kartalari, tezkor
// sana va eslatma kapsulalari, bitta "Saqlash" (kutish → ✓ → yopiladi).

/// Formani ochadigan sahifa (natija yoziladi) — "orqaga" va natija tekshirilsin.
class _Host extends StatefulWidget {
  const _Host({required this.open});

  final Future<Object?> Function(BuildContext context) open;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  Object? result = 'none';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            key: const ValueKey('host-open'),
            onPressed: () async {
              final r = await widget.open(context);
              setState(() => result = r);
            },
            child: const Text('open'),
          ),
          Text(
            'result: ${result is CalendarEvent ? (result! as CalendarEvent).id : result}',
            key: const ValueKey('host-result'),
          ),
        ],
      ),
    ),
  );
}

/// Saqlangan sozlamalar (darhol, xotirasiz).
class _FixedSettings extends CalendarSettingsController {
  @override
  CalendarSettings build() => const CalendarSettings(defaultType: 'meeting', timedAlert: 60);
}

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));
  final now = DateTime(2026, 11, 23, 8);

  Future<PreviewCalendarRepository> pumpHost(
    WidgetTester tester,
    Future<Object?> Function(BuildContext context) open, {
    PreviewCalendarRepository? repo,
    bool fixedSettings = false,
  }) async {
    final r = repo ?? PreviewCalendarRepository(now: now);
    await pumpScreen(
      tester,
      _Host(open: open),
      overrides: sellerOverrides([
        ...calendarPreviewOverrides(repo: r, now: now),
        if (fixedSettings) calendarSettingsProvider.overrideWith(_FixedSettings.new),
      ]),
      height: 1800,
    );
    await tester.tap(find.byKey(const ValueKey('host-open')));
    await frames(tester, 8);
    return r;
  }

  String result(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('host-result'))).data!;

  /// Kapsula yoki karta (surilgan qatorda ham) ko'rinadigan joyga keladi va bosiladi.
  Future<void> tapText(WidgetTester tester, String text) async {
    final f = find.text(text, skipOffstage: false).last;
    await tester.ensureVisible(f);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(text).last);
    await frames(tester, 4);
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('calendar-form-save')));
    // Kutish → ✓ (≈ 0,7 s) → sahifa yopiladi.
    await frames(tester, 20);
  }

  group('new event form', () {
    testWidgets('glyph header, type cards, quick chips — no grey CAPS captions', (tester) async {
      await pumpHost(tester, (c) => openCalendarEventForm(c, day: DateTime(2026, 11, 25)));
      expect(find.byType(FormHero), findsOneWidget);
      expect(find.text(l.calendarFormLead), findsOneWidget);
      expect(find.byType(FormChoiceCards<String>), findsOneWidget);
      expect(find.byType(FormQuickChips<int>), findsOneWidget, reason: 'reminder chips');
      expect(find.text(l.calendarGroupTime.toUpperCase()), findsNothing);
      expect(find.byType(FormSaveBar), findsOneWidget);
    });

    testWidgets('a title is required — the error is under the field', (tester) async {
      final repo = await pumpHost(tester, (c) => openCalendarEventForm(c, day: DateTime(2026, 11, 25)));
      await tester.tap(find.byKey(const ValueKey('calendar-form-save')));
      await frames(tester, 4);
      expect(find.text(l.calendarErrTitle), findsOneWidget);
      expect(repo.createdBodies, isEmpty);
    });

    testWidgets('defaults and the created event as the result', (tester) async {
      final repo = await pumpHost(tester, (c) => openCalendarEventForm(c, day: DateTime(2026, 11, 25)));
      expect(find.text(l.calendarTypeHearing), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text(l.calendarReminderChipMinutes(30)), findsOneWidget);
      expect(find.text(CalendarLabels.weekdayDate(DateTime(2026, 11, 25), 'uz', today: now)), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('calendar-form-title')), '  Majlis  ');
      await save(tester);
      expect(repo.createdBodies.single, {
        'type': 'hearing',
        'title': 'Majlis',
        'starts_at': DateTime(2026, 11, 25, 9).toUtc().toIso8601String(),
        'reminder_minutes_before': 30,
      });
      expect(find.byType(CalendarEventFormScreen), findsNothing, reason: 'closes after ✓');
      expect(result(tester), 'result: ev-new-1');
    });

    testWidgets('type card, "no reminder" chip, end time (+1 hour) and quick date chips', (tester) async {
      final repo = await pumpHost(tester, (c) => openCalendarEventForm(c, day: DateTime(2026, 11, 25)));
      await tester.enterText(find.byKey(const ValueKey('calendar-form-title')), 'Ekspert');
      await tapText(tester, l.calendarTypeMeeting);
      await tapText(tester, l.calendarReminderNone);
      // Tezkor sana: "Ertaga" — 24-noyabr.
      await tapText(tester, l.calendarQuickTomorrow);
      expect(find.text(CalendarLabels.weekdayDate(DateTime(2026, 11, 24), 'uz', today: now)), findsOneWidget);
      await tapText(tester, l.calendarQuickWeek);
      expect(
        find.text(CalendarLabels.weekdayDate(CalendarDays.addDays(DateTime(2026, 11, 23), 7), 'uz', today: now)),
        findsOneWidget,
      );
      // Tugash vaqti — taklif qilingan (boshlanishdan 1 soat keyin).
      await tester.ensureVisible(find.byKey(const ValueKey('calendar-form-end')));
      await tester.tap(find.byKey(const ValueKey('calendar-form-end')));
      await frames(tester, 6);
      await tester.tap(find.text(l.commonDone));
      await frames(tester, 6);
      expect(find.text('10:00'), findsOneWidget);
      await save(tester);
      final body = repo.createdBodies.single;
      expect(body['type'], 'meeting');
      expect(body.containsKey('reminder_minutes_before'), isFalse);
      expect(body['starts_at'], DateTime(2026, 11, 30, 9).toUtc().toIso8601String());
      expect(body['ends_at'], DateTime(2026, 11, 30, 10).toUtc().toIso8601String());
    });

    testWidgets('end time removed with "×"', (tester) async {
      final repo = await pumpHost(tester, (c) => openCalendarEventForm(c, day: DateTime(2026, 11, 25)));
      await tester.enterText(find.byKey(const ValueKey('calendar-form-title')), 'U');
      await tester.ensureVisible(find.byKey(const ValueKey('calendar-form-end')));
      await tester.tap(find.byKey(const ValueKey('calendar-form-end')));
      await frames(tester, 6);
      await tester.tap(find.text(l.commonDone));
      await frames(tester, 6);
      await tester.tap(find.byTooltip(l.calendarEndClear));
      await frames(tester, 2);
      expect(find.text(l.calendarFieldEndNone), findsOneWidget);
      await save(tester);
      expect(repo.createdBodies.single.containsKey('ends_at'), isFalse);
    });

    testWidgets('case preselected (with its number); pick another from the list', (tester) async {
      final repo = await pumpHost(tester, (c) => openCalendarEventForm(c, caseId: 'case-court'));
      expect(find.text('Mehnat nizosi — ishga tiklash'), findsOneWidget);
      expect(find.text('CASE-2026-0412'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('calendar-form-case')));
      await tester.tap(find.byKey(const ValueKey('calendar-form-case')));
      await frames(tester, 6);
      await tester.tap(find.text('Ajrim va aliment'));
      await frames(tester, 6);
      await tester.enterText(find.byKey(const ValueKey('calendar-form-title')), 'Majlis');
      await save(tester);
      expect(repo.createdBodies.single['case_id'], 'case-divorce');
    });

    testWidgets('defaults come from the calendar settings (type and reminder)', (tester) async {
      final repo = await pumpHost(
        tester,
        (c) => openCalendarEventForm(c, day: DateTime(2026, 11, 25)),
        fixedSettings: true,
      );
      await tester.enterText(find.byKey(const ValueKey('calendar-form-title')), 'Uchrashuv');
      await save(tester);
      expect(repo.createdBodies.single['type'], 'meeting');
      expect(repo.createdBodies.single['reminder_minutes_before'], 60);
    });

    testWidgets('422 — the error right under the field; another error — at the bottom', (tester) async {
      final repo = PreviewCalendarRepository(now: now)
        ..createError = ApiError(422, fieldErrors: const {'title': 'Nom juda uzun'});
      await pumpHost(tester, (c) => openCalendarEventForm(c), repo: repo);
      await tester.enterText(find.byKey(const ValueKey('calendar-form-title')), 'X');
      await tester.tap(find.byKey(const ValueKey('calendar-form-save')));
      await frames(tester, 8);
      expect(find.text('Nom juda uzun'), findsOneWidget);
      expect(find.byType(CalendarEventFormScreen), findsOneWidget, reason: 'the form stays open');

      repo.createError = ApiError.network();
      await tester.tap(find.byKey(const ValueKey('calendar-form-save')));
      await frames(tester, 8);
      expect(find.text(l.commonOffline, skipOffstage: false), findsOneWidget);
    });

    testWidgets('unsaved change — red confirmation; unchanged — closes at once', (tester) async {
      await pumpHost(tester, (c) => openCalendarEventForm(c));
      await tester.binding.handlePopRoute();
      await frames(tester, 8);
      expect(find.byType(CalendarEventFormScreen), findsNothing);
      expect(result(tester), 'result: null');

      await tester.tap(find.byKey(const ValueKey('host-open')));
      await frames(tester, 8);
      await tester.enterText(find.byKey(const ValueKey('calendar-form-title')), 'Yozildi');
      await frames(tester, 2);
      await tester.binding.handlePopRoute();
      await frames(tester, 8);
      expect(find.text(l.commonDiscardTitle), findsOneWidget);
      await tester.tap(find.text(l.commonBack));
      await frames(tester, 6);
      expect(find.byType(CalendarEventFormScreen), findsOneWidget, reason: 'continues');
      await tester.binding.handlePopRoute();
      await frames(tester, 8);
      await tester.tap(find.text(l.commonDiscardConfirm));
      await frames(tester, 10);
      expect(find.byType(CalendarEventFormScreen), findsNothing);
    });
  });

  group('edit form', () {
    testWidgets('filled in from the event; PATCH sends the fields, cleared ones as null', (tester) async {
      final repo = PreviewCalendarRepository(now: now);
      final event = repo.events.firstWhere((e) => e.id == 'ev-hearing');
      await pumpHost(tester, (c) => openCalendarEventForm(c, event: event), repo: repo);
      expect(find.text(l.calendarEditTitle), findsWidgets);
      expect(find.text(l.calendarEditLead), findsOneWidget);
      expect(find.text("Mehnat nizosi bo'yicha dastlabki majlis"), findsOneWidget);
      expect(find.text('10:00'), findsOneWidget);
      expect(find.text('11:30'), findsOneWidget);
      expect(find.text('Yunusobod tumanlararo fuqarolik sudi, 3-zal'), findsOneWidget);
      // Tugash vaqti va manzil olib tashlanadi, eslatma — 1 soat.
      await tester.tap(find.byTooltip(l.calendarEndClear));
      await frames(tester, 2);
      await tester.enterText(find.byKey(const ValueKey('calendar-form-location')), '');
      await tapText(tester, l.calendarReminderChipHours(1));
      await save(tester);
      final (id, body) = repo.updatedBodies.single;
      expect(id, 'ev-hearing');
      expect(body['title'], "Mehnat nizosi bo'yicha dastlabki majlis");
      expect(body['starts_at'], event.startsAt!.toUtc().toIso8601String());
      expect(body.containsKey('ends_at') && body['ends_at'] == null, isTrue);
      expect(body.containsKey('location') && body['location'] == null, isTrue);
      expect(body['reminder_minutes_before'], 60);
      expect(body['case_id'], 'case-court');
      expect(repo.createdBodies, isEmpty, reason: 'no new event');
      expect(result(tester), 'result: ev-hearing');
    });

    testWidgets('a non-standard type stays selectable; unchanged form closes without asking', (tester) async {
      final repo = PreviewCalendarRepository(now: now);
      final event = CalendarEvent(
        id: 'ev-x',
        type: 'deadline',
        title: 'Javob xati',
        startsAt: DateTime(2026, 11, 30, 9).toUtc(),
      );
      await pumpHost(tester, (c) => openCalendarEventForm(c, event: event), repo: repo);
      expect(find.text(l.calendarTypeDeadline), findsOneWidget);
      await tester.binding.handlePopRoute();
      await frames(tester, 8);
      expect(find.byType(CalendarEventFormScreen), findsNothing);
      expect(repo.updatedBodies, isEmpty);
    });
  });
}
