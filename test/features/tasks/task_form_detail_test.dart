import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_controller.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_detail_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_form_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_labels.dart';

import '../../../test_preview/fakes/tasks_fakes.dart';
import '../calendar/calendar_test_harness.dart';

/// Vazifalar ro'yxatini tirik ushlab, formani yoki tafsilotni ochadigan sahifa.
class _Host extends ConsumerStatefulWidget {
  const _Host({required this.open});

  final Future<Object?> Function(BuildContext context) open;

  @override
  ConsumerState<_Host> createState() => _HostState();
}

class _HostState extends ConsumerState<_Host> {
  Object? result = 'none';

  @override
  Widget build(BuildContext context) {
    ref.watch(tasksProvider);
    final r = result;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(
              key: const ValueKey('host-open'),
              onPressed: () async {
                final v = await widget.open(context);
                setState(() => result = v);
              },
              child: const Text('open'),
            ),
            Text('result: ${r is WorkTask ? r.id : r}', key: const ValueKey('host-result')),
          ],
        ),
      ),
    );
  }
}

void main() {
  final l = lookupAppLocalizations(const Locale('uz'));
  final now = DateTime(2026, 11, 23, 9);

  Future<PreviewTasksRepository> pumpHost(
    WidgetTester tester,
    Future<Object?> Function(BuildContext context) open, {
    PreviewTasksRepository? repo,
  }) async {
    final r = repo ?? PreviewTasksRepository(now: now);
    await pumpScreen(
      tester,
      _Host(open: open),
      overrides: sellerOverrides(tasksPreviewOverrides(repo: r, now: now)),
      height: 1600,
    );
    await tester.tap(find.byKey(const ValueKey('host-open')));
    await frames(tester, 8);
    return r;
  }

  String result(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('host-result'))).data!;

  group('vazifa formasi', () {
    // 2026-11-26: mijoz → uning ishi (bitta — o'zi; bir nechta — ro'yxat; yo'q — ismi ish nomi o'rnida).
    testWidgets('mijoz tanlanadi: bitta ish o\'zi bog\'lanadi, ishsiz — mijozning o\'zi (ism ish o\'rniga yozilmaydi), bir nechtasi — tanlanadi', (
      tester,
    ) async {
      final repo = await pumpHost(tester, (c) => openTaskForm(c));
      Future<void> pick(String name) async {
        await tester.ensureVisible(find.byKey(const ValueKey('task-form-client')));
        await tester.tap(find.byKey(const ValueKey('task-form-client')));
        await frames(tester, 6);
        await tester.tap(find.text(name).last);
        await frames(tester, 6);
      }

      await pick('Aziz Karimov');
      expect(find.byKey(const ValueKey('task-form-case-linked')), findsOneWidget);
      expect(find.text('Mehnat nizosi — ishga tiklash'), findsOneWidget);
      await tester.tap(find.byTooltip(l.tasksClientClear));
      await frames(tester, 4);
      await pick('Bobur Aliyev');
      expect(find.byKey(const ValueKey('task-form-case-linked')), findsNothing);
      expect(
        tester
            .widget<TextField>(
              find.descendant(of: find.byKey(const ValueKey('task-form-case')), matching: find.byType(TextField)),
            )
            .controller!
            .text,
        '',
        reason: 'MD 2026-11-26 §1: mijoz ismi case_title o\'rniga yozilmaydi — client_user_id yuboriladi',
      );
      await tester.tap(find.byTooltip(l.tasksClientClear));
      await frames(tester, 4);
      await pick('Malika Sobirova');
      expect(find.text(l.tasksCaseSheet), findsOneWidget, reason: 'ikkita ish — ro\'yxat ochildi');
      await tester.tap(find.text('Ijara nizosi'));
      await frames(tester, 6);
      await tester.enterText(find.byKey(const ValueKey('task-form-title')), 'Shartnomani tekshirish');
      await tester.ensureVisible(find.byKey(const ValueKey('task-form-save')));
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      await frames(tester, 10);
      expect(repo.createdBodies.single['case_id'], 'case-rent');
      expect(repo.createdBodies.single['client_user_id'], 'u-malika');
    });

    testWidgets('nomsiz saqlanmaydi', (tester) async {
      final repo = await pumpHost(tester, (c) => openTaskForm(c));
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      await frames(tester, 4);
      expect(find.text(l.tasksErrTitle), findsOneWidget);
      expect(repo.createdBodies, isEmpty);
    });

    testWidgets('yangi: muhimlik, muddat, ish ro\'yxatdan, nazorat bandlari', (tester) async {
      final repo = await pumpHost(tester, (c) => openTaskForm(c));
      await tester.enterText(find.byKey(const ValueKey('task-form-title')), 'Sudga ariza');
      await tester.enterText(find.byKey(const ValueKey('task-form-description')), 'Tafsilot');
      // Muhimlik — glifli kartalar: Yuqori.
      await tester.ensureVisible(find.text(l.tasksPriorityHigh));
      await tester.tap(find.text(l.tasksPriorityHigh));
      await frames(tester, 6);
      // Muddat — bugun ("Tayyor").
      await tester.ensureVisible(find.byKey(const ValueKey('task-form-due')));
      await tester.tap(find.byKey(const ValueKey('task-form-due')));
      await frames(tester, 6);
      await tester.tap(find.text(l.commonDone));
      await frames(tester, 6);
      // Ish — "Mening ishlarim"dan.
      await tester.ensureVisible(find.byKey(const ValueKey('task-form-pick-case')));
      await tester.tap(find.byKey(const ValueKey('task-form-pick-case')));
      await frames(tester, 6);
      await tester.tap(find.text("Firibgarlik ayblovi bo'yicha himoya"));
      await frames(tester, 6);
      expect(find.byKey(const ValueKey('task-form-case-linked')), findsOneWidget);
      // Ikki band; birinchisi belgilangan, uchinchisi bo'sh (tashlanadi).
      for (var i = 0; i < 3; i++) {
        await tester.ensureVisible(find.byKey(const ValueKey('task-form-add-item')));
        await tester.tap(find.byKey(const ValueKey('task-form-add-item')));
        await frames(tester, 3);
      }
      final items = find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == l.tasksChecklistHint);
      expect(items, findsNWidgets(3));
      await tester.enterText(items.at(0), 'Pasport');
      await tester.enterText(items.at(1), 'Ishonchnoma');
      await tester.tap(find.bySemanticsLabel(l.tasksChecklistDone).first);
      await frames(tester, 3);
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      // Tugma ✓ ga aylanadi, so'ng sahifa yopiladi.
      await frames(tester, 16);
      expect(repo.createdBodies.single, {
        'title': 'Sudga ariza',
        'priority': 'high',
        'due_date': '2026-11-23',
        'case_id': 'case-fraud',
        'case_title': "Firibgarlik ayblovi bo'yicha himoya",
        // Ish mijozi ham bog'lanadi (MD 2026-11-26 §1).
        'client_user_id': 'u-malika',
        'description': 'Tafsilot',
        'checklist': [
          {'text': 'Pasport', 'done': true},
          {'text': 'Ishonchnoma', 'done': false},
        ],
      });
      expect(result(tester), 'result: task-new-1');
    });

    testWidgets('tahrir: muddatni va ishni olib tashlash — null yuboriladi; bandni o\'chirish', (tester) async {
      final repo = PreviewTasksRepository(now: now);
      final task = repo.tasks.first;
      await pumpHost(tester, (c) => openTaskForm(c, task: task), repo: repo);
      expect(find.text(l.tasksFormEdit), findsWidgets, reason: 'bosh va (surilganda) sarlavha');
      expect(find.text(task.title), findsOneWidget);
      await tester.ensureVisible(find.byTooltip(l.tasksDueClear));
      await tester.tap(find.byTooltip(l.tasksDueClear));
      await frames(tester, 2);
      await tester.ensureVisible(find.byTooltip(l.tasksCaseUnlink));
      await tester.tap(find.byTooltip(l.tasksCaseUnlink));
      await frames(tester, 2);
      await tester.ensureVisible(find.byTooltip(l.tasksChecklistRemove).first);
      await tester.tap(find.byTooltip(l.tasksChecklistRemove).first);
      await frames(tester, 3);
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      await frames(tester, 16);
      final (id, body) = repo.updatedBodies.single;
      expect(id, task.id);
      expect(body.containsKey('due_date'), isTrue);
      expect(body['due_date'], isNull);
      expect(body['case_id'], isNull);
      expect(body['case_title'], 'Mehnat nizosi — ishga tiklash', reason: 'erkin matn sifatida qoladi');
      expect((body['checklist'] as List).length, 3);
      expect(result(tester), 'result: ${task.id}');
    });

    testWidgets('422 — maydon ostida; 403 — ruxsat yo\'q', (tester) async {
      final repo = PreviewTasksRepository(now: now)
        ..saveError = ApiError(422, fieldErrors: const {'title': 'Nom juda uzun'});
      await pumpHost(tester, (c) => openTaskForm(c), repo: repo);
      await tester.enterText(find.byKey(const ValueKey('task-form-title')), 'X');
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      await frames(tester, 8);
      expect(find.text('Nom juda uzun'), findsOneWidget);
      repo.saveError = ApiError(403);
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      await frames(tester, 8);
      expect(find.text(l.tasksForbidden), findsOneWidget);
    });

    testWidgets('2026-11-24: muddat — tezkor tanlovlar; muhimlik — glifli kartalar; ✓ dan keyin yopiladi', (
      tester,
    ) async {
      final repo = await pumpHost(tester, (c) => openTaskForm(c));
      expect(find.byType(FormHero), findsOneWidget);
      expect(find.byType(FormChoiceCards<String>), findsOneWidget);
      Finder chip(String label) =>
          find.descendant(of: find.byKey(const ValueKey('task-form-due-quick')), matching: find.text(label));
      // Yangi vazifada muddat yo'q — "Muddatsiz" tanlangan.
      expect(
        tester.widget<FormQuickChips<Object>>(find.byKey(const ValueKey('task-form-due-quick'))).value.toString(),
        contains('none'),
      );
      await tester.enterText(find.byKey(const ValueKey('task-form-title')), 'Ekspertiza');
      await tester.ensureVisible(chip(l.tasksDueTomorrow));
      await tester.tap(chip(l.tasksDueTomorrow));
      await frames(tester, 4);
      expect(find.text(TaskLabels.day(DateTime(2026, 11, 24), 'uz', today: DateTime(2026, 11, 23))), findsOneWidget);
      await tester.ensureVisible(chip(l.tasksDueInWeek));
      await tester.tap(chip(l.tasksDueInWeek));
      await frames(tester, 4);
      await tester.ensureVisible(find.text(l.tasksPriorityLow));
      await tester.tap(find.text(l.tasksPriorityLow));
      await frames(tester, 4);
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(TaskFormScreen), findsOneWidget, reason: 'avval ✓');
      await frames(tester, 16);
      expect(find.byType(TaskFormScreen), findsNothing);
      expect(repo.createdBodies.single['due_date'], '2026-11-30');
      expect(repo.createdBodies.single['priority'], 'low');
      expect(result(tester), 'result: task-new-1');
    });

    testWidgets('"Muddatsiz" — muddat olib tashlanadi (tahrirda null)', (tester) async {
      final repo = PreviewTasksRepository(now: now);
      final task = repo.tasks.firstWhere((t) => t.id == 'task-contract');
      await pumpHost(tester, (c) => openTaskForm(c, task: task), repo: repo);
      final none = find.descendant(
        of: find.byKey(const ValueKey('task-form-due-quick')),
        matching: find.text(l.tasksDueNoDate),
      );
      await tester.ensureVisible(none);
      await tester.tap(none);
      await frames(tester, 4);
      expect(find.text(l.tasksDuePick), findsOneWidget, reason: 'sana qatori bo\'sh');
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      await frames(tester, 16);
      final (_, body) = repo.updatedBodies.single;
      expect(body.containsKey('due_date'), isTrue);
      expect(body['due_date'], isNull);
    });

    testWidgets('saqlanmagan o\'zgarish — qizil tasdiq', (tester) async {
      await pumpHost(tester, (c) => openTaskForm(c));
      await tester.enterText(find.byKey(const ValueKey('task-form-title')), 'Yozildi');
      await frames(tester, 2);
      await tester.binding.handlePopRoute();
      await frames(tester, 8);
      expect(find.text(l.commonDiscardTitle), findsOneWidget);
      await tester.tap(find.text(l.commonDiscardConfirm));
      await frames(tester, 10);
      expect(find.byType(TaskFormScreen), findsNothing);
      expect(result(tester), 'result: null');
    });
  });

  group('vazifa tafsiloti', () {
    testWidgets('band bir bosishda belgilanadi; xatoda qaytadi va "Qayta urinish"', (tester) async {
      final repo = await pumpHost(tester, (c) => openTaskDetail(c, 'task-claim').then((_) => null));
      expect(find.byType(TaskDetailScreen), findsOneWidget);
      expect(find.text('${l.tasksGroupChecklist}\u00A0· 2/4'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('task-check-2')));
      await tester.tap(find.byKey(const ValueKey('task-check-2')));
      await frames(tester, 6);
      expect(repo.checklistCalls.single.$2[2].done, isTrue);
      expect(find.text('${l.tasksGroupChecklist}\u00A0· 3/4'), findsOneWidget);

      repo.failCheck = true;
      await tester.tap(find.byKey(const ValueKey('task-check-0')));
      await frames(tester, 6);
      expect(find.text(l.tasksCheckFailed), findsOneWidget);
      expect(tester.widget<TickCheckbox>(find.byKey(const ValueKey('task-check-0'))).value, isTrue, reason: 'qaytdi');
      repo.failCheck = false;
      await tester.tap(find.text(l.commonRetry));
      await frames(tester, 6);
      expect(tester.widget<TickCheckbox>(find.byKey(const ValueKey('task-check-0'))).value, isFalse);
    });

    testWidgets('keyingi bosqich pastdagi tugmada; o\'chirish — tasdiq va sahifa yopiladi', (tester) async {
      final repo = await pumpHost(tester, (c) => openTaskDetail(c, 'task-passport').then((_) => null));
      // To'rt bosqich doiralari: hozirgisi — birinchi ("Bajarilishi kerak").
      expect(tester.widget<CaseStepTrack>(find.byKey(const ValueKey('task-detail-stages'))).step, 1);
      expect(
        find.text(l.tasksOverdue(TaskLabels.day(DateTime(2026, 11, 22), 'uz', today: DateTime(2026, 11, 23)))),
        findsOneWidget,
      );
      expect(find.text(TaskLabels.nextAction(l, TaskStage.doing)), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('task-detail-next')));
      await frames(tester, 6);
      expect(repo.statusCalls.single, ('task-passport', 'doing'));
      expect(find.text(l.tasksActionToReview), findsOneWidget);
      expect(tester.widget<CaseStepTrack>(find.byKey(const ValueKey('task-detail-stages'))).step, 2);

      await tester.tap(find.byKey(const ValueKey('task-detail-menu')));
      await frames(tester, 6);
      await tester.tap(find.text(l.commonDelete));
      await frames(tester, 6);
      await tester.tap(find.text(l.commonDelete).last);
      await frames(tester, 10);
      expect(repo.deleted, ['task-passport']);
      expect(find.byType(TaskDetailScreen), findsNothing);
      expect(find.text(l.tasksDeleted), findsOneWidget);
    });

    testWidgets('faqat o\'qish: "⋮" va pastki tugma yo\'q, bandlar o\'chiq', (tester) async {
      final repo = PreviewTasksRepository(now: now, forbidMutations: true);
      await pumpHost(tester, (c) => openTaskDetail(c, 'task-claim').then((_) => null), repo: repo);
      await tester.tap(find.byKey(const ValueKey('task-check-2')));
      await frames(tester, 6);
      expect(find.text(l.tasksForbidden), findsOneWidget);
      expect(find.byKey(const ValueKey('task-detail-menu')), findsNothing);
      expect(find.byKey(const ValueKey('task-detail-next')), findsNothing);
      expect(tester.widget<TickCheckbox>(find.byKey(const ValueKey('task-check-2'))).onChanged, isNull);
    });
  });
}
