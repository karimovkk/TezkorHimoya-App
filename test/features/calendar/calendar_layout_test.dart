import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/calendar_event_form_screen.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/calendar_screen.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_event_sheet.dart';

import '../../../test_preview/fakes/calendar_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'calendar_test_harness.dart';

// Kalendar haqiqiy shriftlar bilan (2026-11-24 qayta dizayn): 320–430 pt ×
// uz / uz_Cyrl / ru / en × tizim matni ×1 / ×1,3 / ×2 (va qorong'i tema) —
// daftar va kun kartalari, "Yaqinlashayotgan", vosita kartasi, voqea oynasi,
// yangi voqea (xatolar bilan) va tahrirlash formasi, muddat kalkulyatori
// (natija bilan): hech narsa "…" bilan kesilmaydi, so'z o'rtasidan
// bo'linmaydi, toshmaydi; bosiladigan joylar ≥ 48 pt.

void main() {
  setUpAll(loadPreviewFonts);
  final now = DateTime(2026, 11, 23, 8);

  for (final width in layoutWidths) {
    for (final lang in layoutLangs) {
      for (final scale in layoutScales) {
        final dark = (lang == 'ru' && scale == 1.3) || (lang == 'en' && scale == 2);
        testWidgets('calendar: nothing cut ($width pt, $lang, text ×$scale${dark ? ', dark' : ''})', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          // Sahifa: daftar, kun kartalari, "Yaqinlashayotgan", vosita.
          final repo = PreviewCalendarRepository(now: now);
          await pumpScreen(
            tester,
            const CalendarScreen(),
            overrides: sellerOverrides(calendarPreviewOverrides(repo: repo, now: now)),
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            height: 3000 * scale + 600,
          );
          expect(find.text(l.calendarUpcoming), findsOneWidget);
          expectWhole(tester, 'page');
          expectTargets(tester, 'page');

          // Voqea oynasi.
          final card = find.byKey(const ValueKey('calendar-event-day-ev-hearing'), skipOffstage: false);
          await tester.ensureVisible(card);
          await tester.pump();
          await tester.tap(find.byKey(const ValueKey('calendar-event-day-ev-hearing')));
          await frames(tester, 6);
          expect(find.byType(CalendarEventSheet), findsOneWidget);
          expectWhole(tester, 'event sheet');
          expectTargets(tester, 'event sheet');
          await tester.tapAt(const Offset(10, 10));
          await frames(tester, 6);

          // Bo'sh kun.
          await tester.tap(find.byKey(const ValueKey('calendar-day-2026-11-25'), skipOffstage: false));
          await frames(tester, 8);
          expect(find.byKey(const ValueKey('calendar-add-for-day')), findsOneWidget);
          expectWhole(tester, 'empty day');
          await closeScreen(tester);

          // Yangi voqea formasi (ish tanlangan) — xato holati bilan.
          await pumpScreen(
            tester,
            const CalendarEventFormScreen(caseId: 'case-court'),
            overrides: sellerOverrides(
              calendarPreviewOverrides(
                repo: PreviewCalendarRepository(now: now),
                now: now,
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            height: 2200 * scale + 400,
          );
          await tester.tap(find.byKey(const ValueKey('calendar-form-save')));
          await frames(tester, 4);
          expect(find.text(l.calendarErrTitle), findsOneWidget);
          expectWhole(tester, 'form');
          expectFieldsWhole(tester, 'form');
          expectTargets(tester, 'form');
          await closeScreen(tester);

          // Tahrirlash formasi.
          final editRepo = PreviewCalendarRepository(now: now);
          await pumpScreen(
            tester,
            CalendarEventFormScreen(event: editRepo.events.firstWhere((e) => e.id == 'ev-hearing')),
            overrides: sellerOverrides(calendarPreviewOverrides(repo: editRepo, now: now)),
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            height: 2200 * scale + 400,
          );
          expectWhole(tester, 'edit form');
          expectFieldsWhole(tester, 'edit form');
          await closeScreen(tester);
        });
      }
    }
  }
}
