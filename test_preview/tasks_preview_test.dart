// "Vazifalarim" (advokat/yurist) dizayn ko'rinishi — iPhone 11 Pro o'lchamida
// (375 × 812 pt, xavfsiz hudud 44 / 34), haqiqiy shriftlar bilan:
//
//   flutter test test_preview/tasks_preview_test.dart
//   → build/previews/tasks_*.png
//
// 2026-11-24 (egasi, `design/references/image copy 54.png`: "avtomatik filtr
// yonishi kerak emas", "yetim elementlar bo'lmasin"; "vazifalarga kirganda
// tushuntirish — xuddi mijozdagi AI instruktori kabi"): kirishda «Hammasi»
// (bosqichlar bo'yicha guruhlar), bir qatorli filtr, glifli bo'sh kartalar,
// robotli tanishtiruv va ko'rsatkichlar, forma to'plamidagi forma va
// tafsilot. OLDIN / KEYIN taxtalari — `tasks_*_before_after.png` (OLDINGI
// rasmlar `build/previews/before_tasks_*.png` — o'zgarishdan oldin olingan).
// Tarmoq yo'q.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_intro.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_detail_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_form_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/tasks_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/tasks_fakes.dart';
import 'preview_harness.dart';

/// Telefon: o'lcham va xavfsiz hudud (tepada / pastda).
typedef _Phone = ({Size size, double top, double bottom});

const _Phone _iphone11Pro = (size: Size(375, 812), top: 44, bottom: 34);
const _Phone _se = (size: Size(320, 568), top: 20, bottom: 0);

final _now = DateTime(2026, 11, 23, 9);

void _insets(WidgetTester tester, _Phone phone) {
  final insets = FakeViewPadding(top: phone.top * 3, bottom: phone.bottom * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// Joriy kadr (vaqtni surmasdan) — `build/previews/<name>.png`.
Future<void> _grab(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Kadrlar (robot va ko'rsatkich harakatlari tinch turguncha emas — ko'rinadigan holatgacha).
Future<void> _frames(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Tasdiqlanmagan advokat (vazifalar yopiq).
class _PendingSession extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-p', 'role': 'advokat', 'name': 'Dilnoza Rahimova', 'account_status': 'pending'}),
  );
}

/// Tanishtiruvni hali ko'rmagan hisob (xotirada).
class _Unseen implements TasksIntroSeen {
  @override
  bool seen(String userId) => false;

  @override
  Future<void> markSeen(String userId) async {}
}

List<Override> _overrides({PreviewTasksRepository? repo, SessionController Function()? session, bool intro = false}) =>
    [
      if (session != null) sessionProvider.overrideWith(session),
      ...sellerBasePreviewOverrides().skip(session == null ? 0 : 1),
      ...tasksPreviewOverrides(
        repo: repo ?? PreviewTasksRepository(now: _now),
        now: _now,
      ),
      if (intro) ...[
        tasksIntroEnabledProvider.overrideWithValue(true),
        tasksIntroSeenProvider.overrideWithValue(_Unseen()),
      ],
    ];

/// Sahifa boshqa sahifa ustida ochiladi ("orqaga" ko'rinadi), ilovadagidek.
class _Pushed extends StatefulWidget {
  const _Pushed(this.child);

  final Widget child;

  @override
  State<_Pushed> createState() => _PushedState();
}

class _PushedState extends State<_Pushed> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => widget.child));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

/// Bitta sahifa: toza ilovadan, telefon o'lchamida.
Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget page, {
  List<Override>? overrides,
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  _Phone phone = _iphone11Pro,
  Size? size,
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  _insets(tester, phone);
  await savePreview(
    tester,
    name,
    _Pushed(page),
    overrides: overrides ?? _overrides(),
    lang: lang,
    textScale: scale,
    dark: dark,
    size: size ?? phone.size,
  );
}

/// OLDIN (o'zgarishdan oldingi rasm) va KEYIN — yonma-yon.
Widget _board(String before, String after) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    Widget pane(String label, String path) => Expanded(
      child: Column(
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Expanded(child: Image.memory(File(path).readAsBytesSync(), fit: BoxFit.contain)),
        ],
      ),
    );
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [pane('Oldin', before), const SizedBox(width: 16), pane('Keyin', after)]),
      ),
    );
  },
);

Future<void> _beforeAfter(WidgetTester tester, String name, String before, String after) async {
  if (!File(before).existsSync() || !File(after).existsSync()) return;
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await savePreview(tester, name, _board(before, after), size: const Size(800, 900));
}

void main() {
  setUpAll(loadPreviewFonts);
  final l = lookupAppLocalizations(const Locale('uz'));

  group('list', () {
    testWidgets('entry: «Hammasi» (light, full, dark, ru 320, ×1.3, ×2)', (tester) async {
      await _shot(tester, 'tasks_all', const TasksScreen());
      await _shot(tester, 'tasks_all_full', const TasksScreen(), size: const Size(375, 1900));
      await _shot(tester, 'tasks_all_dark', const TasksScreen(), dark: true);
      await _shot(tester, 'tasks_all_ru_320', const TasksScreen(), lang: 'ru', phone: _se);
      await _shot(tester, 'tasks_all_cyrl_x13', const TasksScreen(), lang: 'uz_Cyrl', scale: 1.3);
      await _shot(tester, 'tasks_all_en_x2', const TasksScreen(), lang: 'en', scale: 2);
      await _beforeAfter(
        tester,
        'tasks_list_before_after',
        'build/previews/before_tasks_list.png',
        'build/previews/tasks_all.png',
      );
    });

    testWidgets('filters: today, a stage, an empty stage (glyph card), search', (tester) async {
      Future<void> pick(String label) async {
        final pill = find.descendant(of: find.byType(CapsuleFilterBar<TaskFilter>), matching: find.text(label));
        await tester.ensureVisible(pill);
        await _frames(tester, 3);
        await tester.tap(pill);
        await _frames(tester, 6);
      }

      await _shot(tester, 'tasks_tmp', const TasksScreen());
      await pick(l.tasksFilterToday);
      await _grab(tester, 'tasks_today');
      await pick(l.tasksFilterOverdue);
      await _grab(tester, 'tasks_overdue');
      await _shot(tester, 'tasks_tmp', const TasksScreen(caseId: 'case-fraud'));
      await _grab(tester, 'tasks_case');
      await pick(l.tasksFilterOverdue);
      await _grab(tester, 'tasks_filter_empty');
      await _shot(tester, 'tasks_tmp', const TasksScreen());
      await tester.enterText(find.byKey(const ValueKey('tasks-search')), 'ish');
      await _frames(tester, 6);
      await _grab(tester, 'tasks_search');
    });

    testWidgets('filter switch frames: «Hammasi» → «Muddati o\'tgan»', (tester) async {
      await _shot(tester, 'tasks_switch_0', const TasksScreen());
      final pill = find.descendant(
        of: find.byType(CapsuleFilterBar<TaskFilter>),
        matching: find.text(l.tasksFilterOverdue),
      );
      await tester.ensureVisible(pill);
      await _frames(tester, 3);
      await tester.tap(pill);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await _grab(tester, 'tasks_switch_1');
      await tester.pump(const Duration(milliseconds: 90));
      await _grab(tester, 'tasks_switch_2');
      await _frames(tester, 4);
      await _grab(tester, 'tasks_switch_3');
    });

    testWidgets('empty, read-only, loading, closed', (tester) async {
      await _shot(
        tester,
        'tasks_empty',
        const TasksScreen(),
        overrides: _overrides(repo: PreviewTasksRepository(now: _now, empty: true)),
      );
      await _shot(
        tester,
        'tasks_empty_ru_320_x13',
        const TasksScreen(),
        overrides: _overrides(repo: PreviewTasksRepository(now: _now, empty: true)),
        lang: 'ru',
        scale: 1.3,
        phone: _se,
      );
      await _shot(
        tester,
        'tasks_tmp',
        const TasksScreen(),
        overrides: _overrides(repo: PreviewTasksRepository(now: _now, forbidMutations: true)),
      );
      await tester.tap(find.byKey(const ValueKey('task-ring-task-passport')));
      await _frames(tester, 6);
      await _grab(tester, 'tasks_readonly');
      await _shot(tester, 'tasks_closed', const TasksScreen(), overrides: _overrides(session: _PendingSession.new));
    });
  });

  // 2026-11-28 UI/UX audit: bitta «?» — oynada operator, «Vazifalar qanday ishlaydi» va xato/taklif.
  testWidgets('help sheet: one «?» with the page guide inside', (tester) async {
    await _shot(tester, 'tasks_tmp', const TasksScreen());
    await tester.tap(find.byKey(HelpAction.buttonKey));
    await _frames(tester, 12);
    await _grab(tester, 'tasks_help_sheet');
  });

  group('intro (robot)', () {
    testWidgets('robot sheet and the four pointers (uz); ru ×1.3; empty list', (tester) async {
      Future<void> tour(String prefix, {String lang = 'uz', double scale = 1, bool empty = false}) async {
        final ll = lookupAppLocalizations(previewLocale(lang));
        await _shot(
          tester,
          'tasks_tmp',
          const TasksScreen(),
          overrides: _overrides(
            intro: true,
            repo: PreviewTasksRepository(now: _now, empty: empty),
          ),
          lang: lang,
          scale: scale,
        );
        await _frames(tester, 18);
        await _grab(tester, '${prefix}_sheet');
        await tester.tap(find.text(ll.tasksIntroStart));
        await _frames(tester, 16);
        var step = 1;
        while (find.byType(CoachMarkView).evaluate().isNotEmpty) {
          await _grab(tester, '${prefix}_step$step');
          final next = find.descendant(of: find.byType(CoachMarkView), matching: find.text(ll.tasksIntroNext));
          final done = find.descendant(of: find.byType(CoachMarkView), matching: find.text(ll.tasksIntroDone));
          await tester.tap(next.evaluate().isNotEmpty ? next : done);
          await _frames(tester, 16);
          step++;
          if (step > 6) break;
        }
      }

      await tour('tasks_intro');
      await tour('tasks_intro_ru_x13', lang: 'ru', scale: 1.3);
      await tour('tasks_intro_empty', empty: true);
    });
  });

  group('form', () {
    testWidgets('new, edit, errors, saving and saved; ru, ×1.3, 320, dark', (tester) async {
      final task = PreviewTasksRepository(now: _now).tasks.first;
      await _shot(tester, 'tasks_form_new', const TaskFormScreen());
      await _shot(tester, 'tasks_form_new_full', const TaskFormScreen(), size: const Size(375, 1500));
      await _shot(tester, 'tasks_form_edit', TaskFormScreen(task: task));
      await _shot(tester, 'tasks_form_edit_full', TaskFormScreen(task: task), size: const Size(375, 1800));
      await _shot(tester, 'tasks_form_edit_dark', TaskFormScreen(task: task), dark: true, size: const Size(375, 1800));
      await _shot(
        tester,
        'tasks_form_ru_320',
        TaskFormScreen(task: task),
        lang: 'ru',
        phone: _se,
      );
      await _shot(tester, 'tasks_form_cyrl_x13', const TaskFormScreen(), lang: 'uz_Cyrl', scale: 1.3);
      await _shot(tester, 'tasks_form_tmp', const TaskFormScreen());
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      await _frames(tester, 4);
      await _grab(tester, 'tasks_form_errors');
      await tester.enterText(find.byKey(const ValueKey('task-form-title')), 'Sudga ariza');
      await tester.tap(find.byKey(const ValueKey('task-form-save')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 360));
      await _grab(tester, 'tasks_form_saved');
      await _beforeAfter(
        tester,
        'tasks_form_before_after',
        'build/previews/before_tasks_form.png',
        'build/previews/tasks_form_edit.png',
      );
    });
  });

  group('detail', () {
    testWidgets('in progress, overdue, blocked, done; dark; ru 320 ×2', (tester) async {
      await _shot(tester, 'tasks_detail', const TaskDetailScreen(taskId: 'task-claim'));
      await _shot(
        tester,
        'tasks_detail_full',
        const TaskDetailScreen(taskId: 'task-claim'),
        size: const Size(375, 1300),
      );
      await _shot(tester, 'tasks_detail_overdue', const TaskDetailScreen(taskId: 'task-passport'));
      await _shot(tester, 'tasks_detail_blocked', const TaskDetailScreen(taskId: 'task-witness'));
      await _shot(tester, 'tasks_detail_done', const TaskDetailScreen(taskId: 'task-expert'));
      await _shot(tester, 'tasks_detail_dark', const TaskDetailScreen(taskId: 'task-claim'), dark: true);
      await _shot(
        tester,
        'tasks_detail_ru_320_x2',
        const TaskDetailScreen(taskId: 'task-claim'),
        lang: 'ru',
        scale: 2,
        phone: _se,
        size: const Size(320, 1800),
      );
      await _beforeAfter(
        tester,
        'tasks_detail_before_after',
        'build/previews/before_tasks_detail.png',
        'build/previews/tasks_detail.png',
      );
    });
  });
}
