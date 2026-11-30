import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_intro.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_detail_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_form_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/tasks_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_card.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_row.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_empty_card.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/tasks_intro_sheet.dart';

import '../../../test_preview/fakes/tasks_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../calendar/calendar_test_harness.dart';

// Vazifalar haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl / ru / en ×
// tizim matni ×1 / ×1,3 / ×2 (va qorong'i tema) — ro'yxat («Hammasi»,
// filtrlar — bitta qator, bo'sh filtr kartasi va qidiruv), "⋮" oynasi,
// tanishtiruv (robotli oyna va to'rt ko'rsatkich), bo'sh sahifa kartasi,
// tafsilot va forma (nazorat ro'yxati bilan): hech narsa "…" bilan
// kesilmaydi (tavsifning 2 qatori — xiralashib tugaydi), so'z bo'linmaydi,
// toshmaydi; bosiladigan joylar ≥ 48 pt.

/// Tanishtiruvni kim ko'rgani — yozilmaydi (sozlamalarga tegilmaydi).
class _NoStore implements TasksIntroSeen {
  @override
  bool seen(String userId) => true;

  @override
  Future<void> markSeen(String userId) async {}
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    // Kartadagi tavsif ataylab 2 qatorda xiralashib tugaydi ("…" siz).
    clampedTextKeys.add(TaskCard.descriptionKey);
  });
  final now = DateTime(2026, 11, 23, 9);

  for (final width in layoutWidths) {
    for (final lang in layoutLangs) {
      for (final scale in layoutScales) {
        final dark = (lang == 'uz_Cyrl' && scale == 1.3) || (lang == 'en' && scale == 2);
        testWidgets('tasks: nothing cut ($width pt, $lang, text ×$scale${dark ? ', dark' : ''})', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          // Ro'yxat — kirishda «Hammasi».
          await pumpScreen(
            tester,
            const TasksScreen(),
            overrides: sellerOverrides([
              ...tasksPreviewOverrides(
                repo: PreviewTasksRepository(now: now),
                now: now,
              ),
              tasksIntroSeenProvider.overrideWithValue(_NoStore()),
            ]),
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            height: 2600 * scale + 600,
          );
          expectWhole(tester, 'all');
          expectTargets(tester, 'all');
          // Filtr kapsulalari doim bitta qatorda (ikkinchi qatorga tushmaydi).
          final pills = find.descendant(
            of: find.byType(CapsuleFilterBar<TaskFilter>),
            matching: find.byType(AnimatedContainer),
          );
          final rows = {for (final e in pills.evaluate()) tester.getTopLeft(find.byWidget(e.widget)).dy.round()};
          expect(rows.length, 1, reason: 'filters on one row');

          // Bosib turish — amallar oynasi.
          await tester.longPress(find.byType(TaskRow).first);
          await frames(tester, 6);
          expect(find.byType(BottomSheet), findsOneWidget);
          expectWhole(tester, 'menu sheet');
          await tester.tapAt(const Offset(10, 10));
          await frames(tester, 6);

          // "Bajarilishi kerak" (bloklangan bilan) va bo'sh filtr ("Tekshiruvda" — shu ishda yo'q).
          Future<void> pick(String label) async {
            final pill = find.descendant(of: find.byType(CapsuleFilterBar<TaskFilter>), matching: find.text(label));
            await tester.ensureVisible(pill);
            await frames(tester, 3);
            await tester.tap(pill);
            await frames(tester, 4);
          }

          await pick(l.tasksFilterOverdue);
          expectWhole(tester, 'overdue');
          await pick(l.tasksStageDone);
          expectWhole(tester, 'done');
          await pick(l.tasksFilterAll);

          // Tanishtiruv: robotli oyna ("?") va ko'rsatkichlar.
          await tester.tap(find.byKey(HelpAction.buttonKey));
          await frames(tester, 12);
          expectWhole(tester, 'help sheet');
          await tester.tap(find.byKey(HelpAction.guideKey));
          await frames(tester, 12);
          expect(find.byType(TasksIntroSheet), findsOneWidget);
          expectWhole(tester, 'intro sheet');
          expectTargets(tester, 'intro sheet');
          await tester.tap(find.text(l.tasksIntroStart));
          await frames(tester, 12);
          expect(find.byType(CoachMarkView), findsOneWidget, reason: 'the robot points at the page');
          var steps = 0;
          for (var step = 0; step < 6 && find.byType(CoachMarkView).evaluate().isNotEmpty; step++) {
            expectWhole(tester, 'coach step $step');
            final next = find.descendant(of: find.byType(CoachMarkView), matching: find.text(l.tasksIntroNext));
            final done = find.descendant(of: find.byType(CoachMarkView), matching: find.text(l.tasksIntroDone));
            await tester.tap(next.evaluate().isNotEmpty ? next : done);
            await frames(tester, 12);
            steps++;
          }
          expect(steps, 4, reason: '"+", stages, the card action and "?"');
          expect(find.byType(CoachMarkView), findsNothing);

          // Qidiruv natijalari.
          await tester.enterText(find.byKey(const ValueKey('tasks-search')), 'a');
          await frames(tester, 4);
          expectWhole(tester, 'search');
          expectTargets(tester, 'search');
          await closeScreen(tester);

          // Bitta ish: ish kartasi va bo'sh filtr kartasi ("Tekshiruvda" — shu ishda yo'q).
          await pumpScreen(
            tester,
            const TasksScreen(caseId: 'case-fraud'),
            overrides: sellerOverrides(
              tasksPreviewOverrides(
                repo: PreviewTasksRepository(now: now),
                now: now,
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            height: 1800 * scale + 600,
          );
          final review = find.descendant(
            of: find.byType(CapsuleFilterBar<TaskFilter>),
            matching: find.text(l.tasksFilterOverdue),
          );
          await tester.ensureVisible(review);
          await frames(tester, 3);
          await tester.tap(review);
          await frames(tester, 4);
          expect(find.byType(TaskFilterEmptyCard), findsOneWidget);
          expectWhole(tester, 'case, empty filter');
          expectTargets(tester, 'case, empty filter');
          await closeScreen(tester);

          // Bo'sh sahifa — glifli karta.
          await pumpScreen(
            tester,
            const TasksScreen(),
            overrides: sellerOverrides(
              tasksPreviewOverrides(
                repo: PreviewTasksRepository(now: now, empty: true),
                now: now,
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            height: 1400 * scale + 600,
          );
          expect(find.byType(TaskEmptyCard), findsOneWidget);
          expectWhole(tester, 'empty');
          expectTargets(tester, 'empty');
          await closeScreen(tester);

          // Tafsilot.
          await pumpScreen(
            tester,
            const TaskDetailScreen(taskId: 'task-claim'),
            overrides: sellerOverrides(
              tasksPreviewOverrides(
                repo: PreviewTasksRepository(now: now),
                now: now,
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            height: 2000 * scale + 600,
          );
          expectWhole(tester, 'detail');
          expectTargets(tester, 'detail');
          await closeScreen(tester);

          // Forma (tahrir: ish bog'langan, nazorat ro'yxati) — xato holati bilan.
          final task = PreviewTasksRepository(now: now).tasks.first;
          await pumpScreen(
            tester,
            TaskFormScreen(task: task),
            overrides: sellerOverrides(
              tasksPreviewOverrides(
                repo: PreviewTasksRepository(now: now),
                now: now,
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            height: 2400 * scale + 600,
          );
          expectWhole(tester, 'form');
          expectFieldsWhole(tester, 'form');
          expectTargets(tester, 'form');
          await tester.enterText(find.byKey(const ValueKey('task-form-title')), '');
          await tester.tap(find.byKey(const ValueKey('task-form-save')));
          await frames(tester, 4);
          expectWhole(tester, 'form errors');
          await closeScreen(tester);

          // Yangi vazifa (ish tanlash havolasi bilan).
          await pumpScreen(
            tester,
            const TaskFormScreen(),
            overrides: sellerOverrides(
              tasksPreviewOverrides(
                repo: PreviewTasksRepository(now: now),
                now: now,
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            dark: dark,
            height: 1800 * scale + 600,
          );
          expectWhole(tester, 'new form');
          expectFieldsWhole(tester, 'new form');
          await closeScreen(tester);
        });
      }
    }
  }
}
