import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/robot_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/core/widgets/app_switch.dart';

import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_controller.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_intro.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_detail_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_form_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_actions.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_empty_card.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_form_rows.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_labels.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_row.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_skeleton.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/tasks_coach.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/tasks_intro_sheet.dart';

/// Vazifalar (advokat va yurist; tasdiqlanmagan hisobga va 403 da — "Bu
/// bo'lim hisobingiz uchun yopilgan").
///
/// - Qidiruv (nom, tavsif, ish). Qidiruv bo'sh bo'lsa — BITTA qator kapsula
///   filtr ([CapsuleFilterBar]; sig'masa so'nuvchi chet bilan suriladi):
///   «Hammasi» · Bugun · Bajarilishi kerak · Jarayonda · Tekshiruvda ·
///   Bajarildi (sonlari bilan). Kirishda doim «Hammasi» (2026-11-24, egasi:
///   "avtomatik filtr yonishi kerak emas — hammasini ko'rsatsin"):
///   vazifalar bosqichlar bo'yicha guruhlangan ("Jarayonda · 2"). Filtr
///   almashganda ro'yxat silliq almashadi ([FilterSwitcher]). Qidiruvda —
///   natijalar bosqichlar bo'yicha va "Faqat bajarilmaganlar".
/// - Tartib: muddati o'tganlar, keyin muhimlik, keyin muddat.
/// - Kartada bitta asosiy amal — keyingi bosqich (darhol ko'rinadi; xatoda
///   qaytadi va "Qayta urinish"); "⋮" — orqaga qaytarish, bloklash, tahrir,
///   o'chirish. 403 — faqat o'qish.
/// - Bo'sh holatlar — glifli kartalar (yolg'iz matn yoki tugma yo'q).
/// - Tanishtiruv (2026-11-24, egasi: "xuddi mijoz rolidagi AI instruktori
///   kabi"): har hisobga bir marta o'zi ochiladi — robotli oyna (vazifalar
///   advokatga nima beradi) va "Qani, ko'rsating"dan keyin robot sahifadagi
///   joylarni ko'rsatib chiqadi ("+", bosqichlar, kartadagi asosiy amal, "?").
///   Sarlavhadagi "?" uni istalgan payt qayta ochadi.
///
/// [caseId] — faqat shu ishning vazifalari (yangi vazifa shu ishga
/// bog'lanadi), [create] — sahifa ochilgach forma ochiladi, [focus] — filtr
/// nomi (`all`, `today`, `todo`, `doing`, `review`, `done`) yoki vazifa id si
/// (tafsiloti ochiladi). Faqat havola filtrni oldindan tanlaydi.
///
/// Web: `components/portal/TaskBoard.tsx`, `desk/apps/TasksApp.tsx`.
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key, this.caseId = '', this.create = false, this.focus = '', this.clientId = ''});

  final String caseId;

  /// Faqat shu mijoz vazifalari (`client_user_id`, MD 2026-11-26 §1); yangi vazifa shu mijozga.
  final String clientId;
  final bool create;
  final String focus;

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  late TaskFilter _filter = TaskRules.filterNamed(widget.focus) ?? TaskFilter.all;
  final _query = TextEditingController();
  bool _onlyOpen = false;

  late String _caseId = widget.caseId.trim();
  late String _clientId = widget.clientId.trim();
  late bool _focusHandled = widget.focus.trim().isEmpty || TaskRules.filterNamed(widget.focus) != null;

  // Tanishtiruv nishonlari. Ro'yxat ichidagilari — oddiy kalit (filtr
  // almashayotganda eski va yangi ro'yxat birga turadi — GlobalKey takrorlanardi),
  // ular [_bodyKey] ostidan qidirib topiladi ([_find]).
  final _addKey = GlobalKey(debugLabel: 'tasks-add');
  final _helpKey = GlobalKey(debugLabel: 'tasks-help');
  final _bodyKey = GlobalKey(debugLabel: 'tasks-body');
  static const _filtersTarget = ValueKey('tasks-tour-filters');
  static const _moveTarget = ValueKey('tasks-tour-move');
  final _scroll = ScrollController();
  bool _introPlanned = false;
  bool _touring = false;
  Timer? _introTimer;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
    if (widget.create) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && tasksOpen(ref.read(sessionProvider))) _add();
      });
    }
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  DateTime get _today {
    final now = ref.read(tasksClockProvider)();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _refresh() async {
    try {
      await ref.read(tasksProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  /// Ish nomi: vazifalardan, bo'lmasa "Mening ishlarim"dan.
  String _caseTitle(TasksState? s) {
    if (_caseId.isEmpty) return '';
    for (final t in s?.tasks ?? const <WorkTask>[]) {
      if (t.caseId == _caseId && t.caseTitle.isNotEmpty) return t.caseTitle;
    }
    if (ref.read(sessionProvider.select(taskCasesOpen))) {
      for (final c in ref.read(taskCasesProvider).value ?? const []) {
        if (c.id == _caseId) return c.label;
      }
    }
    return '';
  }

  /// Mijoz ismi: vazifalardan, bo'lmasa mijozlar ro'yxatidan.
  String _clientName(TasksState? s) {
    if (_clientId.isEmpty) return '';
    for (final t in s?.tasks ?? const <WorkTask>[]) {
      if (t.clientUserId == _clientId && t.clientName.isNotEmpty) return t.clientName;
    }
    for (final c in ref.read(taskClientsProvider).value ?? const []) {
      if (c.id == _clientId) return c.name;
    }
    return '';
  }

  Future<void> _add() async {
    final l = AppLocalizations.of(context);
    final saved = await openTaskForm(
      context,
      caseId: _caseId,
      caseTitle: _caseTitle(ref.read(tasksProvider).value),
      clientId: _clientId,
      clientName: _clientName(ref.read(tasksProvider).value),
    );
    if (saved == null || !mounted) return;
    final key = TaskRules.dayKey(_today);
    _query.clear();
    setState(() {
      // Yangi vazifa joriy filtrda ko'rinmasa — «Hammasi» (u yerda doim bor).
      if (!TaskRules.inFilter(saved, _filter, key)) _filter = TaskFilter.all;
    });
    showSnack(context, l.tasksCreated);
  }

  /// `focus` — vazifa id si: ma'lumot kelgach tafsiloti bir marta ochiladi.
  void _handleFocus(TasksState s) {
    if (_focusHandled) return;
    _focusHandled = true;
    final t = s.byId(widget.focus.trim());
    if (t == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) openTaskDetail(context, t.id);
    });
  }

  // ── Tanishtiruv ────────────────────────────────────────────────────────

  String get _userId => ref.read(sessionProvider).user?.id ?? '';

  /// Ma'lumot birinchi kelganda: tanishtiruvni ko'rmagan hisobga — biroz
  /// keyin o'zi ochiladi. Havola forma yoki vazifa tafsilotini ochsa — bu
  /// safar emas (keyingi kirishda).
  void _planIntro() {
    if (_introPlanned) return;
    _introPlanned = true;
    if (!ref.read(tasksIntroEnabledProvider)) return;
    final focusTask = widget.focus.trim().isNotEmpty && TaskRules.filterNamed(widget.focus) == null;
    if (widget.create || focusTask) return;
    final user = _userId;
    if (user.isEmpty || ref.read(tasksIntroSeenProvider).seen(user)) return;
    _introTimer = Timer(const Duration(milliseconds: 700), () => _autoIntro(tries: 6));
  }

  Future<void> _autoIntro({required int tries}) async {
    if (!mounted || _touring) return;
    // Ekran o'quvchida xira qatlam va strelkalar foyda bermaydi — ko'rilgan hisoblanadi.
    if (MediaQuery.of(context).accessibleNavigation) {
      await _markSeen(_userId);
      return;
    }
    // Ustida boshqa sahifa yoki oyna — biroz keyin yana urinadi.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      if (tries > 0) _introTimer = Timer(const Duration(seconds: 2), () => _autoIntro(tries: tries - 1));
      return;
    }
    await _intro();
  }

  /// Ko'rildi deb belgilaydi (sozlamaga yozib bo'lmasa — tanishtiruv baribir davom etadi).
  Future<void> _markSeen(String user) async {
    try {
      await ref.read(tasksIntroSeenProvider).markSeen(user);
    } catch (_) {}
  }

  /// Robotli oyna, "Qani, ko'rsating" — ko'rsatkichlar. Oynaga javob berilsa
  /// (asosiy tugma, ×, tashqarisi) — ko'rilgan.
  Future<void> _intro() async {
    if (_touring || !mounted) return;
    setState(() => _touring = true);
    try {
      final user = _userId;
      final go = await showRobotSheet(context, sheet: TasksIntroSheet(stages: _find(_filtersTarget) == null));
      if (go != null && user.isNotEmpty) await _markSeen(user);
      if (go != true || !mounted) return;
      final l = AppLocalizations.of(context);
      await runTasksCoach(context, [
        TasksCoachStep(() => _addKey.currentContext, l.tasksIntroStepAdd),
        TasksCoachStep(() => _find(_filtersTarget), l.tasksIntroStepStages),
        TasksCoachStep(() => _find(_moveTarget), l.tasksIntroStepMove),
        TasksCoachStep(() => _helpKey.currentContext, l.tasksIntroStepHelp),
      ]);
      if (mounted && _scroll.hasClients && _scroll.offset > 0) {
        await _scroll.animateTo(
          0,
          duration: motionDurationOf(context, const Duration(milliseconds: 420)),
          curve: Curves.easeInOutCubic,
        );
      }
    } finally {
      if (mounted) setState(() => _touring = false);
    }
  }

  /// Sahifa tanasidagi [key] li birinchi vidjet (tanishtiruv nishoni).
  BuildContext? _find(Key key) {
    final root = _bodyKey.currentContext;
    if (root == null) return null;
    Element? found;
    void visit(Element e) {
      if (found != null) return;
      if (e.widget.key == key) {
        found = e;
        return;
      }
      e.visitChildElements(visit);
    }

    (root as Element).visitChildElements(visit);
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final open = ref.watch(sessionProvider.select(tasksOpen));
    final value = open ? ref.watch(tasksProvider) : null;
    final s = value?.value;
    final forbidden =
        value != null && !value.hasValue && value.error is ApiError && (value.error! as ApiError).isForbidden;
    final canEdit = s != null && !s.readOnly;
    if (s != null && !_introPlanned) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _planIntro();
      });
    }
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: TaskPageTitle(l.tasksTitle),
        // Bitta «?» (2026-11-28 UI/UX audit): operator, «Vazifalar qanday ishlaydi» (tanishtiruv) va xato/taklif —
        // bitta oynada; tanishtiruv shu tugmani ko'rsatadi ([_helpKey]).
        actions: [
          KeyedSubtree(
            key: _helpKey,
            child: HelpAction(
              guide: s == null ? null : HelpGuide(label: l.tasksIntroHelp, onTap: _touring ? null : _intro),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      // Yangi vazifa — pastda o'ngda bitta aniq tugma (sarlavhadagi "+" o'rniga).
      floatingActionButton: canEdit
          ? KeyedSubtree(
              key: _addKey,
              child: FloatingActionButton.extended(
                key: const ValueKey('tasks-add'),
                tooltip: l.tasksAdd,
                onPressed: _touring ? null : _add,
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                icon: const Icon(AppIcons.add),
                label: Text(l.tasksNewTask),
              ),
            )
          : null,
      body: IgnorePointer(
        key: _bodyKey,
        // Tanishtiruv davomida (ko'rsatkichlar orasidagi lahzada ham) sahifa bosilmaydi.
        ignoring: _touring,
        child: switch (value) {
          null => EmptyView(icon: AppIcons.duoLock, message: l.commonPageClosed),
          _ when forbidden => EmptyView(icon: AppIcons.duoLock, message: l.commonPageClosed),
          AsyncValue(hasValue: true) => _content(context, s!),
          AsyncValue(hasError: true) => ErrorView(error: value.error, onRetry: () => ref.invalidate(tasksProvider)),
          _ => const TaskListSkeleton(),
        },
      ),
    );
  }

  Widget _content(BuildContext context, TasksState s) {
    final l = AppLocalizations.of(context);
    _handleFocus(s);
    final today = _today;
    final key = TaskRules.dayKey(today);
    final scoped = [
      for (final t in s.tasks)
        if ((_caseId.isEmpty || t.caseId == _caseId) && (_clientId.isEmpty || t.clientUserId == _clientId)) t,
    ];
    final query = _query.text.trim();
    final bottom = MediaQuery.paddingOf(context).bottom;
    final header = <Widget>[
      if (_caseId.isNotEmpty) ...[
        _pad(_CaseScope(title: _caseTitle(s), onClear: () => setState(() => _caseId = ''))),
        const SizedBox(height: 12),
      ],
      if (_clientId.isNotEmpty) ...[
        _pad(
          _CaseScope(
            key: const ValueKey('tasks-client-scope'),
            title: _clientName(s),
            client: true,
            onClear: () => setState(() => _clientId = ''),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (s.readOnly) ...[
        _pad(
          StateBar(
            icon: AppIcons.lock,
            title: l.tasksReadOnlyTitle,
            text: l.tasksForbidden,
            tone: StateBarTone.neutral,
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
    if (scoped.isEmpty) {
      return RefreshIndicator.adaptive(
        onRefresh: _refresh,
        child: ListView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(0, 8, 0, 24 + bottom),
          children: [
            ...header,
            _pad(TaskEmptyCard(onAdd: s.readOnly ? null : _add, onHow: _touring ? null : _intro)),
          ],
        ),
      );
    }
    final searching = query.isNotEmpty;
    // Qidiruvda — natijalar (bosqichlar bo'yicha), aks holda tanlangan filtr.
    final Widget controls = searching
        ? _pad(_OnlyOpenRow(value: _onlyOpen, onChanged: (v) => setState(() => _onlyOpen = v)))
        : KeyedSubtree(key: _filtersTarget, child: _filterRow(context, scoped, key));
    final List<Widget> body = searching
        ? _results(context, s, scoped, query, today)
        : (_filter == TaskFilter.all ? _grouped(context, s, scoped, today) : _filtered(context, s, scoped, today));
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        // Pastdagi "Yangi vazifa" tugmasi oxirgi qatorni yopmasin.
        padding: EdgeInsets.fromLTRB(0, 8, 0, 96 + bottom),
        children: [
          ...header,
          _pad(_SearchField(controller: _query)),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: motionDurationOf(context, const Duration(milliseconds: 200)),
            child: KeyedSubtree(key: ValueKey(searching), child: controls),
          ),
          SizedBox(height: searching ? 8 : 14),
          FilterSwitcher(
            filterKey: searching ? '#search' : _filter,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body),
          ),
        ],
      ),
    );
  }

  static Widget _pad(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);

  Widget _filterRow(BuildContext context, List<WorkTask> scoped, String key) {
    final l = AppLocalizations.of(context);
    // Qisqa qator: Hammasi · Bugun · Muddati o'tgan · Bajarildi (bosqich filtri faqat havoladan — tanlangan bo'lsa qatorda qoladi).
    const shown = [TaskFilter.all, TaskFilter.today, TaskFilter.overdue, TaskFilter.done];
    final items = [
      for (final f in TaskFilter.values)
        if (shown.contains(f) || f == _filter)
          CapsuleFilter(
            value: f,
            label: TaskLabels.filter(l, f),
            count: scoped.where((t) => TaskRules.inFilter(t, f, key)).length,
          ),
    ];
    // Doim bitta qator: sig'sa kapsulalar ixchamlashadi, sig'masa qator ekran
    // chetigacha suriladi (chetlari so'nadi) — ikkinchi qatorga tushmaydi.
    return CapsuleFilterBar<TaskFilter>(
      key: const ValueKey('tasks-filters'),
      items: items,
      value: _filter,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      semanticLabel: l.tasksTitle,
      onChanged: (f) => setState(() => _filter = f),
    );
  }

  /// «Hammasi»: muddat bo'yicha guruhlar (2026-11-26, A variant) — Muddati o'tgan (qizil), Bugun
  /// (ko'k), Shu hafta, Keyinroq, Muddatsiz; bajarilganlar oxirida — doim ochiq (egasi, 2026-11-26:
  /// kirishda hech narsa yig'ilmasin/yashirilmasin).
  List<Widget> _grouped(BuildContext context, TasksState s, List<WorkTask> scoped, DateTime today) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final key = TaskRules.dayKey(today);
    final week = TaskRules.dayKey(today.add(const Duration(days: 7)));
    final out = <Widget>[];
    var first = true;
    for (final time in TaskTime.values) {
      final list = TaskRules.sorted(scoped.where((t) => TaskRules.timeOf(t, key, week) == time), key);
      if (list.isEmpty) continue;
      final color = switch (time) {
        TaskTime.overdue => cs.error,
        TaskTime.today => cs.primary,
        TaskTime.done => cs.onSurfaceVariant,
        _ => null,
      };
      out
        ..add(_pad(_GroupTitle(TaskLabels.time(l, time), list.length, color: color)))
        ..add(_rows(context, s, list, today, guide: first));
      first = false;
    }
    return out;
  }

  List<Widget> _filtered(BuildContext context, TasksState s, List<WorkTask> scoped, DateTime today) {
    final l = AppLocalizations.of(context);
    final key = TaskRules.dayKey(today);
    final list = TaskRules.sorted(scoped.where((t) => TaskRules.inFilter(t, _filter, key)), key);
    if (list.isEmpty) {
      return [
        _pad(
          TaskFilterEmptyCard(
            image: TaskLabels.filterImage(_filter),
            text: TaskLabels.emptyFilter(l, _filter),
            onAdd: s.readOnly || _filter == TaskFilter.done ? null : _add,
          ),
        ),
      ];
    }
    return [_rows(context, s, list, today, guide: true)];
  }

  List<Widget> _results(BuildContext context, TasksState s, List<WorkTask> scoped, String query, DateTime today) {
    final l = AppLocalizations.of(context);
    final key = TaskRules.dayKey(today);
    final out = <Widget>[];
    for (final stage in TaskStage.values) {
      if (_onlyOpen && stage == TaskStage.done) continue;
      final hits = TaskRules.sorted(
        scoped.where((t) => TaskRules.stageOf(t.status) == stage && TaskRules.matches(t, query)),
        key,
      );
      if (hits.isEmpty) continue;
      out
        ..add(_pad(_GroupTitle(TaskLabels.stage(l, stage), hits.length)))
        ..add(_rows(context, s, hits, today));
    }
    if (out.isEmpty) {
      return [_pad(TaskFilterEmptyCard(image: 'assets/images/glyphs/checklist.png', text: l.commonEmpty))];
    }
    return out;
  }

  /// Guruh kartasi: oq yumaloq karta ichida qatorlar ([TaskRow]). [guide] — birinchi o'tkazsa
  /// bo'ladigan doira tanishtiruvda ko'rsatiladi (faqat o'zgartirish mumkin bo'lsa).
  Widget _rows(BuildContext context, TasksState s, List<WorkTask> list, DateTime today, {bool guide = false}) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    var keyed = !guide || s.readOnly;
    final rows = <Widget>[];
    for (final (i, t) in list.indexed) {
      final mark = !keyed && TaskRules.next(TaskRules.stageOf(t.status)) != null;
      if (mark) keyed = true;
      rows.add(
        TaskRow(
          key: ValueKey('task-${t.id}'),
          task: t,
          today: today,
          readOnly: s.readOnly,
          busy: s.busy.contains(t.id),
          divider: i < list.length - 1,
          ringKey: mark ? _moveTarget : null,
          onOpen: () => openTaskDetail(context, t.id),
          onStage: (next) => runTaskStatus(context, ref, t, next.code, moved: true),
          onMenu: () => showTaskMenu(context, ref, t),
        ),
      );
    }
    // Tor ekran yoki katta matn — karta chetlari ixchamroq (nomga joy).
    final tight = MediaQuery.sizeOf(context).width < 360 || MediaQuery.textScalerOf(context).scale(1) > 1.25;
    return Padding(
      padding: EdgeInsets.fromLTRB(tight ? 8 : 16, 0, tight ? 8 : 16, 14),
      child: Material(
        color: dark ? cs.surfaceContainer : cs.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Column(children: rows),
      ),
    );
  }
}

/// Qidiruv maydoni (nom, tavsif, ish): yozilganda o'ngda "×".
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(14);
    return TextField(
      key: const ValueKey('tasks-search'),
      controller: controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: l.tasksSearchHint,
        hintMaxLines: 2,
        prefixIcon: const Icon(AppIcons.search, size: 20),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: l.commonReset,
                onPressed: controller.clear,
                icon: Icon(AppIcons.close, size: 18, color: cs.onSurfaceVariant),
              ),
        filled: true,
        fillColor: dark ? cs.surfaceContainerHigh : cs.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: cs.primary, width: 1.4),
        ),
      ),
    );
  }
}

/// "Faqat bajarilmaganlar" (qidiruv natijalarida).
class _OnlyOpenRow extends StatelessWidget {
  const _OnlyOpenRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return MergeSemantics(
      child: InkWell(
        key: const ValueKey('tasks-only-open'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                // Uzun so'z (tor ekran, katta matn) sig'masa — shrift biroz kichrayadi.
                Expanded(child: FitText(l.tasksOnlyOpen, minScale: 0.6, style: theme.textTheme.bodyLarge!)),
                const SizedBox(width: 8),
                AppSwitch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Guruh sarlavhasi: "Bugun · 2" (rangli — muddati o'tgan qizil, bugun ko'k; son nomga bo'linmas
/// bo'shliq bilan yopishadi).
class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title, this.count, {this.color});

  final String title;
  final int count;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 4, 8),
        child: FitText(
          '$title\u00A0·\u00A0$count',
          minScale: 0.6,
          style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700, color: color ?? cs.onSurface),
        ),
      ),
    );
  }
}

/// Bitta ish bo'yicha ko'rinish: oq karta — papka glifi, "Shu ish
/// vazifalari", ish nomi va "×" ("Barcha vazifalar").
class _CaseScope extends StatelessWidget {
  const _CaseScope({super.key, required this.title, required this.onClear, this.client = false});

  final String title;
  final VoidCallback onClear;

  /// Mijoz bo'yicha ko'rinish ("Shu mijoz vazifalari").
  final bool client;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 4, 10),
      child: Row(
        children: [
          TintedGlyph(icon: client ? AppIcons.person : AppIcons.folder, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FitText(
                  client ? l.tasksClientScope : l.tasksCaseScope,
                  minScale: 0.7,
                  style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                FitText(
                  title.isEmpty ? (client ? l.tasksClientUnnamed : l.tasksCaseSelected) : title,
                  minScale: 0.7,
                  style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('tasks-case-clear'),
            tooltip: l.tasksCaseFilterOff,
            onPressed: onClear,
            icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
