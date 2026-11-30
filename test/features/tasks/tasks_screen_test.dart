import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_intro.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_detail_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_form_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/tasks_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_empty_card.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/tasks_intro_sheet.dart';

import '../../../test_preview/fakes/tasks_fakes.dart';
import '../calendar/calendar_test_harness.dart';

/// Tanishtiruvni ko'rganlar — xotirada.
class _Seen implements TasksIntroSeen {
  final ids = <String>{};

  @override
  bool seen(String userId) => ids.contains(userId);

  @override
  Future<void> markSeen(String userId) async => ids.add(userId);
}

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));
  final now = DateTime(2026, 11, 23, 9);

  Future<PreviewTasksRepository> pump(
    WidgetTester tester, {
    Widget screen = const TasksScreen(),
    PreviewTasksRepository? repo,
    SessionController Function()? session,
    _Seen? intro,
    double width = 393,
  }) async {
    final r = repo ?? PreviewTasksRepository(now: now);
    await pumpScreen(
      tester,
      screen,
      overrides: sellerOverrides([
        ...tasksPreviewOverrides(repo: r, now: now),
        if (intro != null) ...[
          tasksIntroEnabledProvider.overrideWithValue(true),
          tasksIntroSeenProvider.overrideWithValue(intro),
        ],
      ], session: session),
      height: 1800,
      width: width,
    );
    return r;
  }

  Finder card(String id) => find.byKey(ValueKey('task-$id'));
  CapsuleFilterBar<TaskFilter> bar(WidgetTester tester) =>
      tester.widget<CapsuleFilterBar<TaskFilter>>(find.byType(CapsuleFilterBar<TaskFilter>));

  /// Kapsulani bosadi (qator surilgan bo'lsa — avval ko'rinadigan joyga).
  Future<void> pick(WidgetTester tester, String label) async {
    final pill = find.descendant(of: find.byType(CapsuleFilterBar<TaskFilter>), matching: find.text(label));
    await tester.ensureVisible(pill);
    await frames(tester, 3);
    await tester.tap(pill);
    await frames(tester, 4);
  }

  testWidgets('2026-11-24: kirishda «Hammasi» tanlangan — hamma vazifa bosqichlar bo\'yicha, sonlar bilan', (
    tester,
  ) async {
    await pump(tester);
    final b = bar(tester);
    expect(b.value, TaskFilter.all, reason: 'avtomatik filtr yo\'q');
    expect(b.items.first.label, l.tasksFilterAll);
    // Qisqa qator: Hammasi · Bugun · Muddati o'tgan · Bajarildi (2026-11-26).
    expect(b.items.map((i) => i.value), [TaskFilter.all, TaskFilter.today, TaskFilter.overdue, TaskFilter.done]);
    expect(b.items.map((i) => i.count), [7, 2, 1, 1]);
    // Hammasi ko'rinadi — "Bajarildi" ham ochiq (hech narsa yig'ilmaydi).
    for (final id in ['task-claim', 'task-passport', 'task-witness', 'task-contract', 'task-appeal', 'task-expert']) {
      expect(card(id), findsOneWidget, reason: id);
    }
    // Guruhlar muddat bo'yicha: Muddati o'tgan → Bugun → Shu hafta → Muddatsiz → Bajarildi (yig'ilgan).
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final heads = [
      '${l.tasksTimeOverdue}\u00A0·\u00A01',
      '${l.tasksTimeToday}\u00A0·\u00A01',
      '${l.tasksTimeWeek}\u00A0·\u00A03',
      '${l.tasksTimeNoDue}\u00A0·\u00A01',
      '${l.tasksStageDone}\u00A0·\u00A01',
    ];
    for (var i = 1; i < heads.length; i++) {
      expect(top(heads[i - 1]), lessThan(top(heads[i])), reason: heads[i]);
    }
    expect(tester.getTopLeft(card('task-passport')).dy, lessThan(tester.getTopLeft(card('task-appeal')).dy));
    expect(find.byType(FilterSwitcher), findsOneWidget);
  });

  testWidgets('"Bugun" — muddati bugun yoki o\'tganlar; o\'tganlari birinchi', (tester) async {
    await pump(tester);
    await pick(tester, l.tasksFilterToday);
    expect(bar(tester).value, TaskFilter.today);
    expect(card('task-passport'), findsOneWidget);
    expect(card('task-claim'), findsOneWidget);
    expect(card('task-appeal'), findsNothing, reason: 'muddatsiz — "Bugun"da emas');
    final top = tester.getTopLeft(card('task-passport')).dy;
    expect(top, lessThan(tester.getTopLeft(card('task-claim')).dy), reason: 'muddati o\'tgani tepada');
    expect(find.textContaining(l.tasksChecklistCount(2, 4)), findsOneWidget);
  });

  testWidgets('filtrlar: muddati o\'tgan, bloklangan belgisi; filtr silliq almashadi', (tester) async {
    await pump(tester);
    expect(find.descendant(of: card('task-witness'), matching: find.textContaining(l.tasksBlocked)), findsOneWidget);
    await pick(tester, l.tasksFilterOverdue);
    expect(card('task-passport'), findsOneWidget);
    expect(card('task-appeal'), findsNothing);
    expect(card('task-claim'), findsNothing);
    // Almashish paytida eski va yangi ro'yxat birga (so'nadi va ko'tariladi), keyin faqat yangisi.
    final pill = find.descendant(of: find.byType(CapsuleFilterBar<TaskFilter>), matching: find.text(l.tasksStageDone));
    await tester.ensureVisible(pill);
    await frames(tester, 3);
    await tester.tap(pill);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(card('task-expert'), findsOneWidget);
    expect(card('task-passport'), findsOneWidget, reason: 'eski ro\'yxat hali so\'nmoqda');
    await frames(tester, 4);
    expect(card('task-passport'), findsNothing);
    expect(
      find.byKey(const ValueKey('task-ring-task-expert')),
      findsOneWidget,
      reason: 'bajarilganini doira qayta ochadi',
    );
  });

  testWidgets('bo\'sh filtr — glifli karta va "Vazifa qo\'shish" (yolg\'iz matn emas)', (tester) async {
    await pump(tester, screen: const TasksScreen(caseId: 'case-fraud'));
    await pick(tester, l.tasksFilterOverdue);
    expect(find.byType(TaskFilterEmptyCard), findsOneWidget);
    expect(find.text(l.tasksEmptyOverdue), findsOneWidget);
    expect(find.byKey(const ValueKey('tasks-filter-add')), findsOneWidget);
  });

  testWidgets('keyingi bosqich: darhol ko\'chadi va xabar; xatoda qaytadi, "Qayta urinish"', (tester) async {
    final repo = await pump(tester);
    await tester.tap(find.byKey(const ValueKey('task-ring-task-passport')));
    await frames(tester, 4);
    expect(repo.statusCalls.single, ('task-passport', 'doing'));
    expect(find.text(l.tasksMovedTo(l.tasksStageDoing)), findsOneWidget);
    expect(card('task-passport'), findsOneWidget, reason: '«Hammasi»da — endi "Jarayonda" guruhida');
    expect(
      find.descendant(of: card('task-passport'), matching: find.textContaining(l.tasksStageDoing)),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('task-ring-task-passport')), findsOneWidget);

    repo.failStatus = true;
    await tester.tap(find.byKey(const ValueKey('task-ring-task-claim')));
    await frames(tester, 4);
    expect(find.text(l.tasksMoveFailed), findsOneWidget);
    expect(card('task-claim'), findsOneWidget, reason: 'qaytdi');
    repo.failStatus = false;
    await tester.tap(find.text(l.commonRetry));
    await frames(tester, 4);
    expect(repo.statusCalls.last, ('task-claim', 'review'));
  });

  testWidgets('qidiruv: bosqichlar bo\'yicha natija va "Faqat bajarilmaganlar"', (tester) async {
    await pump(tester);
    await tester.enterText(find.byKey(const ValueKey('tasks-search')), 'ekspert');
    await frames(tester, 4);
    expect(find.text('${l.tasksStageDone}\u00A0·\u00A01'), findsOneWidget, reason: 'katta-kichik harf farqsiz');
    expect(card('task-expert'), findsOneWidget);
    expect(find.byType(CapsuleFilterBar<TaskFilter>), findsNothing, reason: 'qidiruvda — filtr o\'rnida almashtirgich');
    await tester.tap(find.byKey(const ValueKey('tasks-only-open')));
    await frames(tester, 4);
    expect(card('task-expert'), findsNothing);
    // Ish nomi bo'yicha ham qidiriladi.
    await tester.enterText(find.byKey(const ValueKey('tasks-search')), 'firibgarlik');
    await frames(tester, 4);
    expect(find.text(l.commonEmpty), findsOneWidget, reason: 'yagona natija bajarilgan — yashirin');
    expect(find.byType(TaskFilterEmptyCard), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tasks-only-open')));
    await frames(tester, 4);
    expect(card('task-expert'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('tasks-search')), 'qwerty');
    await frames(tester, 4);
    expect(find.text(l.commonEmpty), findsOneWidget);
    // Qidiruv tozalansa — yana filtr, avvalgi tanlov bilan («Hammasi»).
    await tester.enterText(find.byKey(const ValueKey('tasks-search')), '');
    await frames(tester, 4);
    expect(bar(tester).value, TaskFilter.all);
  });

  testWidgets('"⋮": bloklash, davom ettirish, orqaga qaytarish va o\'chirish', (tester) async {
    final repo = await pump(tester);
    Future<void> menu(String id) async {
      await tester.longPress(card(id));
      await frames(tester, 6);
    }

    await menu('task-claim');
    expect(find.text(l.tasksActionBack(l.tasksStageTodo)), findsOneWidget);
    await tester.tap(find.text(l.tasksActionBlock));
    await frames(tester, 6);
    expect(repo.statusCalls.last, ('task-claim', 'blocked'));
    expect(find.descendant(of: card('task-claim'), matching: find.textContaining(l.tasksBlocked)), findsOneWidget);

    await menu('task-claim');
    await tester.tap(find.text(l.tasksActionUnblock));
    await frames(tester, 6);
    expect(repo.statusCalls.last, ('task-claim', 'todo'));

    await menu('task-appeal');
    await tester.tap(find.text(l.commonDelete));
    await frames(tester, 6);
    expect(find.text(l.tasksDeleteTitle), findsOneWidget);
    await tester.tap(find.text(l.commonDelete).last);
    await frames(tester, 6);
    expect(repo.deleted, ['task-appeal']);
    expect(card('task-appeal'), findsNothing);
    expect(find.text(l.tasksDeleted), findsOneWidget);
  });

  testWidgets('403 — faqat o\'qish: "⋮", keyingi amal va "+" yo\'q', (tester) async {
    await pump(tester, repo: PreviewTasksRepository(now: now, forbidMutations: true));
    await tester.tap(find.byKey(const ValueKey('task-ring-task-claim')));
    await frames(tester, 4);
    expect(find.text(l.tasksForbidden), findsWidgets);
    expect(find.text(l.tasksReadOnlyTitle), findsOneWidget);
    final ring = tester.widget<InkResponse>(find.byKey(const ValueKey('task-ring-task-claim')));
    expect(ring.onTap, isNull, reason: 'faqat o\'qish — doira bosilmaydi');
    expect(find.byKey(const ValueKey('tasks-add')), findsNothing);
    expect(find.text(l.commonRetry), findsNothing, reason: '403 da qayta urinish yo\'q');
  });

  testWidgets('bo\'sh — glifli karta ("Vazifa qo\'shish", "Qanday ishlaydi?"); yopiq va 403', (tester) async {
    await pump(tester, repo: PreviewTasksRepository(now: now, empty: true));
    expect(find.byType(TaskEmptyCard), findsOneWidget);
    expect(find.byKey(const ValueKey('tasks-empty-add')), findsOneWidget);
    expect(find.byKey(const ValueKey('tasks-empty-how')), findsOneWidget);
    expect(find.byType(CapsuleFilterBar<TaskFilter>), findsNothing, reason: 'nollik filtr qatori chizilmaydi');
    await closeScreen(tester);

    final repo = await pump(tester, session: PendingSellerSession.new);
    expect(find.text(l.commonPageClosed), findsOneWidget);
    expect(repo.listCalls, 0);
    expect(find.byKey(HelpAction.guideKey), findsNothing, reason: 'yopiq sahifada tanishtiruv taklif qilinmaydi');
    await closeScreen(tester);

    await pump(tester, repo: PreviewTasksRepository(now: now, forbidden: true));
    expect(find.text(l.commonPageClosed), findsOneWidget);
  });

  testWidgets('focus: filtr nomi yoki vazifa id si (tafsilot ochiladi)', (tester) async {
    await pump(tester, screen: const TasksScreen(focus: 'review'));
    expect(bar(tester).value, TaskFilter.review, reason: 'havola oldindan tanlaydi');
    expect(card('task-contract'), findsOneWidget);
    expect(card('task-claim'), findsNothing);
    await closeScreen(tester);

    await pump(tester, screen: const TasksScreen(focus: 'task-expert'));
    await frames(tester, 8);
    expect(find.byType(TaskDetailScreen), findsOneWidget);
    expect(find.text("Ekspert xulosasini o'qib chiqish"), findsWidgets);
  });

  testWidgets('bitta ish: faqat shu ish vazifalari; "×" — barcha vazifalar', (tester) async {
    await pump(tester, screen: const TasksScreen(caseId: 'case-court'));
    expect(find.text(l.tasksCaseScope), findsOneWidget);
    expect(find.text('Mehnat nizosi — ishga tiklash'), findsWidgets);
    expect(bar(tester).value, TaskFilter.all);
    expect(card('task-claim'), findsOneWidget);
    expect(card('task-appeal'), findsNothing, reason: 'boshqa ishniki emas');
    await tester.tap(find.byKey(const ValueKey('tasks-case-clear')));
    await frames(tester, 4);
    expect(card('task-appeal'), findsOneWidget);
  });

  testWidgets('create=true: forma ochiladi (ish bilan); qo\'shilgach ro\'yxatda ko\'rinadi', (tester) async {
    final repo = await pump(tester, screen: const TasksScreen(create: true, caseId: 'case-court'));
    await frames(tester, 8);
    expect(find.byType(TaskFormScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('task-form-case-linked')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('task-form-title')), 'Guvohnoma nusxasi');
    await tester.tap(find.byKey(const ValueKey('task-form-save')));
    await frames(tester, 18);
    expect(find.byType(TaskFormScreen), findsNothing);
    expect(repo.createdBodies.single['case_id'], 'case-court');
    expect(repo.createdBodies.single['case_title'], 'Mehnat nizosi — ishga tiklash');
    expect(find.text(l.tasksCreated), findsOneWidget);
    expect(card('task-new-1'), findsOneWidget, reason: '«Hammasi»da ko\'rinadi');
  });

  testWidgets('karta bosilsa — tafsilot', (tester) async {
    await pump(tester);
    await tester.tap(card('task-claim'));
    await frames(tester, 8);
    expect(find.byType(TaskDetailScreen), findsOneWidget);
  });

  testWidgets('tinch turganda kadr so\'ralmaydi', (tester) async {
    await pump(tester);
    await frames(tester, 30);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  group('tanishtiruv (robot)', () {
    Finder coach(String text) => find.descendant(of: find.byType(CoachMarkView), matching: find.text(text));

    /// Robotli oynaning "×" tugmasi (ilova tilidagi "Yopish").
    Future<void> closeSheet(WidgetTester tester) async {
      final tip = MaterialLocalizations.of(tester.element(find.byType(TasksIntroSheet))).closeButtonTooltip;
      await tester.tap(find.byTooltip(tip));
    }

    testWidgets('birinchi kirishda o\'zi ochiladi; × — ko\'rildi, keyingi kirishda chiqmaydi; "?" qayta ochadi', (
      tester,
    ) async {
      final seen = _Seen();
      await pump(tester, intro: seen);
      await frames(tester, 12);
      expect(find.byType(TasksIntroSheet), findsOneWidget);
      expect(find.text(l.tasksIntroTitle), findsOneWidget);
      expect(find.text(l.tasksIntroMemoryTitle), findsOneWidget);
      expect(find.text(l.tasksIntroStagesTitle), findsNothing, reason: 'bosqichlarni ko\'rsatkich tushuntiradi');
      await closeSheet(tester);
      await frames(tester, 8);
      expect(find.byType(TasksIntroSheet), findsNothing);
      expect(seen.ids, {'u-seller'});
      await closeScreen(tester);

      await pump(tester, intro: seen);
      await frames(tester, 30);
      expect(find.byType(TasksIntroSheet), findsNothing, reason: 'har hisobga bir marta');
      await tester.tap(find.byKey(HelpAction.buttonKey));
      await frames(tester, 8);
      await tester.tap(find.byKey(HelpAction.guideKey));
      await frames(tester, 8);
      expect(find.byType(TasksIntroSheet), findsOneWidget);
      await closeSheet(tester);
      await frames(tester, 8);
    });

    testWidgets('"Qani, ko\'rsating": robot "+", bosqichlar, kartadagi amal va "?" ni ko\'rsatadi', (tester) async {
      final seen = _Seen();
      await pump(tester, intro: seen);
      await frames(tester, 12);
      await tester.tap(find.text(l.tasksIntroStart));
      await frames(tester, 12);
      for (final text in [l.tasksIntroStepAdd, l.tasksIntroStepStages, l.tasksIntroStepMove]) {
        expect(coach(text), findsOneWidget, reason: text);
        await tester.tap(find.descendant(of: find.byType(CoachMarkView), matching: find.text(l.tasksIntroNext)));
        await frames(tester, 12);
      }
      expect(coach(l.tasksIntroStepHelp), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(CoachMarkView), matching: find.text(l.tasksIntroDone)));
      await frames(tester, 12);
      expect(find.byType(CoachMarkView), findsNothing);
      expect(seen.ids, {'u-seller'});
      // Sahifa yana bosiladi.
      await tester.tap(find.byKey(const ValueKey('task-ring-task-passport')));
      await frames(tester, 4);
      expect(find.text(l.tasksMovedTo(l.tasksStageDoing)), findsOneWidget);
    });

    testWidgets('vazifa yo\'q: oynada to\'rt bosqich ham; ko\'rsatkich — faqat "+" va "?"', (tester) async {
      await pump(
        tester,
        intro: _Seen(),
        repo: PreviewTasksRepository(now: now, empty: true),
      );
      await frames(tester, 12);
      expect(find.text(l.tasksIntroStagesTitle), findsOneWidget);
      await tester.tap(find.text(l.tasksIntroStart));
      await frames(tester, 12);
      expect(coach(l.tasksIntroStepAdd), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(CoachMarkView), matching: find.text(l.tasksIntroNext)));
      await frames(tester, 12);
      expect(coach(l.tasksIntroStepHelp), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(CoachMarkView), matching: find.text(l.tasksIntroDone)));
      await frames(tester, 12);
      // Bo'sh kartadagi "Qanday ishlaydi?" ham ochadi.
      await tester.tap(find.byKey(const ValueKey('tasks-empty-how')));
      await frames(tester, 8);
      expect(find.byType(TasksIntroSheet), findsOneWidget);
      await closeSheet(tester);
      await frames(tester, 8);
    });

    testWidgets('havola formani ochsa (`?new=1`) — tanishtiruv bu safar chiqmaydi', (tester) async {
      final seen = _Seen();
      await pump(tester, intro: seen, screen: const TasksScreen(create: true));
      await frames(tester, 30);
      expect(find.byType(TaskFormScreen), findsOneWidget);
      expect(find.byType(TasksIntroSheet), findsNothing);
      expect(seen.ids, isEmpty, reason: 'keyingi kirishda ko\'rsatiladi');
    });
  });
}
