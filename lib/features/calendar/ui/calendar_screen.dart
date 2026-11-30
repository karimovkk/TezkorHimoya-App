import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calendar/calendar_settings.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/tasks/day_tasks.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_calendar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/calendar/data/calendar_repository.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_controller.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_days.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_rules.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/calendar_event_form_screen.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_event_card.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_event_sheet.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_form_rows.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_labels.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_sections.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_skeleton.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_task_row.dart';

/// Kalendar va protsessual muddatlar (advokat va yurist; tasdiqlanmagan
/// hisobga va 403 da — "Bu bo'lim hisobingiz uchun yopilgan").
///
/// 2026-11-24 qayta dizayn (egasi: "mana bunaqa template dizaynlari umuman
/// bo'lmasin, o'zgartir to'liq" — `design/references/image copy 55.png`):
///
/// - Tepada bosh sahifadagi daftar-kalendar ([NotebookCalendar], spiral
///   halqalar): oy almashganda varaq daftardek varaqlanadi; tanlangan kun —
///   oq doira, bugun — ko'k nur, voqeali kun — nuqtalar. "Oy | Ro'yxat"
///   almashtirgichi yo'q — kun tartibi oy ostida.
/// - Tanlangan kun: sarlavha va voqea kartalari ([CalendarEventCard]); kun
///   almashganda silliq almashadi ([FilterSwitcher]). Bo'sh kun — glifli
///   karta va "Voqea qo'shish" (yolg'iz kulrang gap emas).
/// - "Yaqinlashayotgan" — keyingi voqealar kunlar bo'yicha (tanlangan kun
///   takrorlanmaydi), "Yana ko'rsatish"; voqea yo'q bo'lsa bo'lim umuman
///   chizilmaydi.
/// - AppBar'da "Bugun" (boshqa kun tanlanganda) va "+" (tanlangan kunga
///   yangi voqea).
/// - Voqea bosilsa — voqea oynasi ([CalendarEventSheet]): telefon kalendariga
///   (`.ics`), tahrirlash (`PATCH`), ishni ochish ("Mening ishlarim" ochiq
///   bo'lsa), o'chirish (qizil tasdiq; ro'yxatdan darhol olinadi, xatoda
///   qaytadi). Oy almashganda va tortib yangilashda `GET /calendar-events`
///   qayta o'qiladi.
///
/// [day] — ochilganda tanlanadigan kun (`YYYY-MM-DD`), [caseId] — yangi
/// voqea shu ishga bog'lanadi, [create] — sahifa ochilgach forma ochiladi
/// (ish sahifasidagi "Sud majlisini qo'shish").
///
/// Web (faqat shartnoma): `components/portal/CalendarPanel.tsx`.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.day = '', this.caseId = '', this.create = false});

  final String day;
  final String caseId;
  final bool create;

  /// "Yaqinlashayotgan" bo'limi shuncha voqea bilan boshlanadi; "Yana ko'rsatish" — yana shuncha.
  static const upcomingStep = 6;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _selected;
  late CalendarMonth _month;
  final Set<String> _busy = {};

  /// Kalendardan o'zgartirilgan vazifa holatlari (darhol ko'rinadi; xatoda qaytadi).
  final Map<String, String> _taskStatus = {};
  final Set<String> _taskBusy = {};
  var _upcomingLimit = CalendarScreen.upcomingStep;

  @override
  void initState() {
    super.initState();
    final now = ref.read(calendarClockProvider)();
    _selected = CalendarDays.parseKey(widget.day) ?? DateTime(now.year, now.month, now.day);
    _month = CalendarMonth.of(_selected);
    if (widget.create) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && calendarOpen(ref.read(sessionProvider))) _addEvent();
      });
    }
  }

  DateTime get _today {
    final now = ref.read(calendarClockProvider)();
    return DateTime(now.year, now.month, now.day);
  }

  static bool _forbidden(AsyncValue<Object?> v) => v.error is ApiError && (v.error! as ApiError).isForbidden;

  void _select(DateTime day) => setState(() {
    _selected = day;
    if (!_month.contains(day)) _month = CalendarMonth.of(day);
  });

  /// Oy almashadi: shu oyda bugun bo'lsa — bugun, bo'lmasa 1-sana tanlanadi.
  void _shift(int delta) => setState(() {
    _month = _month.shift(delta);
    final today = _today;
    _selected = _month.contains(today) ? today : _month.first;
  });

  void _goToday() => setState(() {
    _selected = _today;
    _month = CalendarMonth.of(_selected);
  });

  Future<void> _refresh() async {
    try {
      await Future.wait([
        ref.read(calendarMonthProvider(_month).notifier).refresh(),
        ref.read(calendarAgendaProvider.notifier).refresh(),
        ref.refresh(dayTasksProvider.future),
      ]);
      if (mounted) setState(_taskStatus.clear);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  void _retryAll() {
    ref.invalidate(calendarMonthProvider(_month));
    ref.invalidate(calendarAgendaProvider);
  }

  Future<void> _quiet(Future<void> Function() f) async {
    try {
      await f();
    } catch (_) {}
  }

  /// "+" va bo'sh kun: nima qo'shiladi — voqea yoki o'zi uchun vazifa ("Vazifalarim"ga tushadi).
  Future<void> _add({DateTime? day}) async {
    final l = AppLocalizations.of(context);
    final kind = await showSelectSheet<String>(
      context,
      title: l.calendarAddChoose,
      options: [
        SelectOption(
          value: 'event',
          label: l.calendarAddEventShort,
          subtitle: l.calendarAddEventLead,
          icon: AppIcons.calendar,
        ),
        SelectOption(
          value: 'task',
          label: l.calendarAddTask,
          subtitle: l.calendarAddTaskLead,
          icon: AppIcons.checklist,
        ),
      ],
    );
    if (!mounted || kind == null) return;
    if (kind == 'task') {
      await _addTask(day ?? _selected);
    } else {
      await _addEvent(day: day);
    }
  }

  /// Vazifa formasi (muddati — tanlangan kun); saqlangach kalendar vazifalari qayta o'qiladi.
  Future<void> _addTask(DateTime day) async {
    final l = AppLocalizations.of(context);
    final saved = await context.push<Object?>(
      Routes.sellerTaskNewAt(due: CalendarDays.keyOf(day), caseId: widget.caseId),
    );
    if (!mounted || saved == null) return;
    _reloadTasks();
    _select(day);
    showSnack(context, l.calendarTaskCreated);
  }

  /// Kalendardagi doira: bajarildi / qayta ochish (`PATCH /tasks/{id}/status`).
  Future<void> _toggleTask(DayTask t) async {
    final l = AppLocalizations.of(context);
    if (_taskBusy.contains(t.id)) return;
    final before = _taskStatus[t.id] ?? t.status;
    final next = t.withStatus(before).done ? 'todo' : 'done';
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _taskStatus[t.id] = next;
      _taskBusy.add(t.id);
    });
    try {
      await setDayTaskStatus(ref.read(apiClientProvider), t.id, next);
    } catch (err) {
      if (!mounted) return;
      setState(() => _taskStatus[t.id] = before);
      _snackRetry(err is ApiError && err.isNetwork ? l.commonOffline : l.calendarTaskFailed, () => _toggleTask(t));
    } finally {
      if (mounted) setState(() => _taskBusy.remove(t.id));
    }
  }

  /// Vazifa "Vazifalarim"da ochiladi; qaytilganda (u yerda o'zgargan bo'lishi mumkin) vazifalar qayta o'qiladi.
  Future<void> _openTask(DayTask t) async {
    final location = Routes.sellerTasksAt(focus: t.id);
    if (appRedirect(session: ref.read(sessionProvider), consentRequired: false, path: Routes.sellerTasks) != null) {
      openRoute(context, location);
      return;
    }
    await context.push<Object?>(location);
    if (!mounted) return;
    _reloadTasks();
  }

  /// Vazifalar serverdan qayta o'qiladi, kalendardagi vaqtinchalik holatlar tashlanadi.
  void _reloadTasks() {
    setState(_taskStatus.clear);
    ref.invalidate(dayTasksProvider);
  }

  Future<void> _addEvent({DateTime? day}) async {
    final l = AppLocalizations.of(context);
    final created = await openCalendarEventForm(context, day: day ?? _selected, caseId: widget.caseId);
    if (created == null || !mounted) return;
    _placed(created);
    showSnack(context, l.calendarCreated);
  }

  Future<void> _edit(CalendarEvent before) async {
    final l = AppLocalizations.of(context);
    final updated = await openCalendarEventForm(context, event: before);
    if (updated == null || !mounted) return;
    ref.read(calendarMonthProvider(_month).notifier).drop(before.id);
    ref.read(calendarAgendaProvider.notifier).drop(before.id);
    _placed(updated);
    showSnack(context, l.calendarUpdated);
  }

  /// Yangi (yoki o'zgargan) voqea darhol ko'rinadi va kuni tanlanadi, keyin
  /// ro'yxatlar serverdan jimgina yangilanadi.
  void _placed(CalendarEvent event) {
    final month = ref.read(calendarMonthProvider(_month).notifier)..put(event);
    final agenda = ref.read(calendarAgendaProvider.notifier)..put(event);
    final start = event.startsAt;
    final day = start == null ? null : CalendarDays.dayOf(start);
    final sameMonth = day == null || _month.contains(day);
    if (day != null) _select(day);
    unawaited(_quiet(agenda.refresh));
    if (sameMonth) unawaited(_quiet(month.refresh));
  }

  void _snackRetry(String message, VoidCallback retry) {
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(label: l.commonRetry, onPressed: retry),
        ),
      );
  }

  Future<void> _onEvent(CalendarEvent e, String caseTitle) async {
    final casesOpen = calendarCasesOpen(ref.read(sessionProvider));
    final action = await showActionSheet<CalendarEventAction>(
      context,
      builder: (_) => CalendarEventSheet(
        event: e,
        today: _today,
        caseTitle: caseTitle,
        canOpenCase: casesOpen && e.caseId.isNotEmpty,
      ),
    );
    if (!mounted) return;
    switch (action) {
      case CalendarEventAction.ics:
        await _export(e);
      case CalendarEventAction.edit:
        await _edit(e);
      case CalendarEventAction.openCase:
        openRoute(context, Routes.caseDetail(e.caseId));
      case CalendarEventAction.delete:
        await _delete(e);
      case null:
        break;
    }
  }

  /// `.ics` (Bearer bilan) → telefon kalendari; fayl nomi sarlavhadan.
  Future<void> _export(CalendarEvent e) async {
    // "Qayta urinish" sahifa yopilgandan keyin bosilishi mumkin.
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    if (_busy.contains(e.id)) return;
    setState(() => _busy.add(e.id));
    try {
      final f = await ref.read(calendarRepositoryProvider).ical(e.id);
      final type = (f.contentType ?? '').toLowerCase().startsWith('text/calendar') ? f.contentType : 'text/calendar';
      final file = DownloadedFile(bytes: f.bytes, fileName: CalendarRules.icsFileName(e.title), contentType: type);
      final ok = await ref.read(calendarExportProvider)(file);
      if (!ok && mounted) showSnack(context, l.commonOpenFailed);
    } catch (err) {
      if (!mounted) return;
      _snackRetry(err is ApiError && err.isNetwork ? l.commonOffline : l.calendarIcsFailed, () => _export(e));
    } finally {
      if (mounted) setState(() => _busy.remove(e.id));
    }
  }

  Future<void> _delete(CalendarEvent e) async {
    final l = AppLocalizations.of(context);
    final ok =
        await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            icon: AppIcons.delete,
            title: l.calendarDeleteTitle,
            lead: l.calendarDeleteText(e.title.isEmpty ? CalendarLabels.type(l, e.type) : e.title),
            danger: true,
            confirmLabel: l.commonDelete,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.commonBack,
            onCancel: () => Navigator.of(sheet).pop(false),
          ),
        ) ??
        false;
    if (ok && mounted) await _deleteNow(e);
  }

  /// Ro'yxatlardan darhol olinadi; xatoda qaytadi va "Qayta urinish" chiqadi.
  Future<void> _deleteNow(CalendarEvent e) async {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final month = ref.read(calendarMonthProvider(_month).notifier)..drop(e.id);
    final agenda = ref.read(calendarAgendaProvider.notifier)..drop(e.id);
    try {
      await ref.read(calendarRepositoryProvider).delete(e.id);
      if (mounted) showSnack(context, l.calendarDeleted);
    } catch (err) {
      month.put(e);
      agenda.put(e);
      if (!mounted) return;
      _snackRetry(err is ApiError && err.isNetwork ? l.commonOffline : l.calendarDeleteFailed, () => _deleteNow(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final open = ref.watch(sessionProvider.select(calendarOpen));
    final month = open ? ref.watch(calendarMonthProvider(_month)) : null;
    final agenda = open ? ref.watch(calendarAgendaProvider) : null;
    final ready = month != null && agenda != null && !_forbidden(month) && !_forbidden(agenda);
    final away = !CalendarDays.sameDay(_selected, _today);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: CalendarPageTitle(l.calendarTitle),
        actions: !ready
            ? const [HelpAction()]
            : [
                // "Bugun" — faqat boshqa kun tanlanganda (silliq chiqadi va yo'qoladi).
                AnimatedSwitcher(
                  duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                  child: away
                      // `withClampedTextScaling` kalitni o'tkazmaydi — kalit tashqi qobiqda.
                      ? KeyedSubtree(
                          key: const ValueKey('calendar-today'),
                          child: MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1.3,
                            child: TextButton(
                              onPressed: _goToday,
                              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                              child: Text(l.calendarToday),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                IconButton(
                  key: const ValueKey('calendar-add'),
                  tooltip: l.calendarAddTooltip,
                  onPressed: () => _add(),
                  icon: const Icon(AppIcons.add),
                ),
                const HelpAction(),
                const SizedBox(width: 4),
              ],
      ),
      body: ready ? _body(context, month, agenda) : EmptyView(icon: AppIcons.duoLock, message: l.commonPageClosed),
    );
  }

  Widget _body(BuildContext context, AsyncValue<List<CalendarEvent>> month, AsyncValue<List<CalendarEvent>> agenda) {
    final l = AppLocalizations.of(context);
    if (month.hasError && !month.hasValue && agenda.hasError && !agenda.hasValue) {
      return ErrorView(error: month.error, onRetry: _retryAll);
    }
    final lang = CalendarLabels.langOf(context);
    final today = _today;
    final titles = _caseTitles();
    final byDay = CalendarDays.byDay(month.value ?? const []);
    final tasksByDay = ref.watch(dayTasksProvider).value ?? const <String, List<DayTask>>{};
    final marks = <DateTime, int>{for (final e in byDay.entries) ?CalendarDays.parseKey(e.key): e.value.length};
    for (final e in tasksByDay.entries) {
      final d = CalendarDays.parseKey(e.key);
      if (d != null) marks[d] = (marks[d] ?? 0) + e.value.length;
    }
    final dayKey = CalendarDays.keyOf(_selected);
    final dayTasks = [
      for (final t in tasksByDay[dayKey] ?? const <DayTask>[]) t.withStatus(_taskStatus[t.id] ?? t.status),
    ]..sort((a, b) => (a.done ? 1 : 0) - (b.done ? 1 : 0));
    final dayEvents = byDay[dayKey] ?? const <CalendarEvent>[];
    final dateOf = CalendarLabels.weekdayDateFormatter(lang, today: today);
    final bottom = MediaQuery.paddingOf(context).bottom;
    // Hafta boshi va hafta raqamlari — "Kalendar" sozlamalaridan (bosh sahifadagi daftar bilan bir xil).
    final settings = ref.watch(calendarSettingsProvider);
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 8, 16, 28 + bottom),
        children: [
          NotebookCalendar(
            key: const ValueKey('calendar-notebook'),
            month: _month.first,
            today: today,
            selected: _selected,
            marks: marks,
            weekStart: settings.weekStart,
            weekNumbers: settings.weekNumbers,
            title: (m) => CalendarLabels.month(CalendarMonth.of(m), lang),
            dayLabel: (d, n) => [dateOf(d), if (n > 0) l.calendarCellEvents(n)].join(', '),
            dayKeyPrefix: 'calendar-day',
            onSelect: _select,
            onShift: _shift,
          ),
          const SizedBox(height: 22),
          CalendarSectionTitle(CalendarLabels.dayTitle(l, _selected, lang, today: today)),
          const SizedBox(height: 12),
          FilterSwitcher(filterKey: dayKey, child: _dayContent(month, agenda, dayEvents, titles, dayTasks)),
          ..._upcoming(agenda, titles),
        ],
      ),
    );
  }

  /// Tanlangan kun: skelet, xato, bo'sh karta yoki voqea kartalari.
  Widget _dayContent(
    AsyncValue<List<CalendarEvent>> month,
    AsyncValue<List<CalendarEvent>> agenda,
    List<CalendarEvent> events,
    Map<String, String> titles,
    List<DayTask> tasks,
  ) {
    if (month.isLoading && !month.hasValue) return const CalendarEventsSkeleton();
    if (month.hasError && !month.hasValue) {
      return CalendarInlineError(error: month.error, onRetry: () => ref.invalidate(calendarMonthProvider(_month)));
    }
    if (events.isEmpty && tasks.isEmpty) {
      // Kalendar butunlay bo'sh (oldinda ham voqea yo'q) — birinchi marta kirgan advokatga izoh bilan.
      final first = agenda.hasValue && (agenda.value ?? const []).isEmpty;
      return CalendarEmptyDay(
        first: first,
        onAdd: () => _add(day: _selected),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, e) in events.indexed) ...[if (i > 0) const SizedBox(height: 10), _card(e, titles, 'day')],
        if (tasks.isNotEmpty) ...[
          if (events.isNotEmpty) const SizedBox(height: 18),
          CalendarGroupLabel('${AppLocalizations.of(context).calendarDayTasks}\u00a0·\u00a0${tasks.length}'),
          const SizedBox(height: 8),
          CalendarTaskList(
            tasks: tasks,
            busy: _taskBusy,
            onToggle: (t) => unawaited(_toggleTask(t)),
            onOpen: (t) => unawaited(_openTask(t)),
          ),
        ],
      ],
    );
  }

  /// "Yaqinlashayotgan": bugundan keyingi voqealar kunlar bo'yicha (tanlangan
  /// kunniki va bekor qilinganlar yo'q). Voqea yo'q bo'lsa — bo'lim yo'q.
  List<Widget> _upcoming(AsyncValue<List<CalendarEvent>> agenda, Map<String, String> titles) {
    final l = AppLocalizations.of(context);
    final lang = CalendarLabels.langOf(context);
    final today = _today;
    final head = [const SizedBox(height: 28), CalendarSectionTitle(l.calendarUpcoming), const SizedBox(height: 12)];
    if (agenda.isLoading && !agenda.hasValue) return [...head, const CalendarEventsSkeleton()];
    if (agenda.hasError && !agenda.hasValue) {
      return [...head, CalendarInlineError(error: agenda.error, onRetry: () => ref.invalidate(calendarAgendaProvider))];
    }
    final selectedKey = CalendarDays.keyOf(_selected);
    final pool = (agenda.value ?? const <CalendarEvent>[]).where(
      (e) => e.startsAt == null || CalendarDays.keyOf(CalendarDays.dayOf(e.startsAt!)) != selectedKey,
    );
    final found = CalendarDays.upcoming(pool, ref.read(calendarClockProvider)(), limit: _upcomingLimit + 1);
    if (found.isEmpty) return const [];
    final more = found.length > _upcomingLimit;
    final groups = CalendarDays.byDay(more ? found.sublist(0, _upcomingLimit) : found);
    return [
      ...head,
      MotionSize(
        duration: const Duration(milliseconds: 260),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (gi, g) in groups.entries.indexed) ...[
              if (gi > 0) const SizedBox(height: 18),
              CalendarGroupLabel(CalendarLabels.dayTitle(l, CalendarDays.parseKey(g.key) ?? today, lang, today: today)),
              const SizedBox(height: 8),
              for (final (i, e) in g.value.indexed) ...[if (i > 0) const SizedBox(height: 10), _card(e, titles, 'up')],
            ],
            if (more) ...[
              const SizedBox(height: 14),
              InlineAction(
                key: const ValueKey('calendar-upcoming-more'),
                label: l.calendarUpcomingMore,
                icon: AppIcons.expand,
                chevron: false,
                expand: true,
                onPressed: () => setState(() => _upcomingLimit += CalendarScreen.upcomingStep),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  Widget _card(CalendarEvent e, Map<String, String> titles, String where) => CalendarEventCard(
    key: ValueKey('calendar-event-$where-${e.id}'),
    event: e,
    caseTitle: titles[e.caseId] ?? '',
    busy: _busy.contains(e.id),
    onTap: () => _onEvent(e, titles[e.caseId] ?? ''),
  );

  /// Ish id → nomi (faqat "Mening ishlarim" ochiq bo'lsa so'raladi).
  Map<String, String> _caseTitles() {
    if (!ref.watch(sessionProvider.select(calendarCasesOpen))) return const {};
    final cases = ref.watch(calendarCasesProvider).value ?? const [];
    return {for (final c in cases) c.id: c.label};
  }
}
