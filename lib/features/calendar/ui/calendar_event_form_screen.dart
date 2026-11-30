import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calendar/calendar_settings.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';

import 'package:tezkor_himoya_app/features/calendar/data/calendar_repository.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_case.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event_input.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_controller.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_days.dart';
import 'package:tezkor_himoya_app/features/calendar/logic/calendar_rules.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_form_rows.dart';
import 'package:tezkor_himoya_app/features/calendar/ui/widgets/calendar_labels.dart';

/// Voqea formasini alohida sahifada ochadi (ildiz navigatorida, sotuvchi
/// formalari kabi). [event] berilsa — tahrirlash. Natija — saqlangan voqea
/// (chiqib ketilsa null).
Future<CalendarEvent?> openCalendarEventForm(
  BuildContext context, {
  DateTime? day,
  String caseId = '',
  String type = '',
  CalendarEvent? event,
}) => Navigator.of(context, rootNavigator: true).push<CalendarEvent>(
  MaterialPageRoute<CalendarEvent>(
    settings: const RouteSettings(name: CalendarEventFormScreen.routeName),
    builder: (_) => CalendarEventFormScreen(day: day, caseId: caseId, type: type, event: event),
  ),
);

/// Tezkor sana tanlovi.
enum _QuickDay { today, tomorrow, week }

/// Yangi voqea (`POST /calendar-events`) yoki tahrirlash (`PATCH
/// /calendar-events/{id}`) — forma to'plami bilan (2026-11-24, egasi: "oddiy,
/// shablon ko'rinish" — `design/references/image copy 56.png`):
///
/// - bosh: kalendar glifi, "Yangi voqea" / "Voqeani tahrirlash", bir gap;
/// - "Voqea turi" — glifli kartalar (5 ta; tahrirlanayotgan voqeaning boshqa
///   turi bo'lsa — u ham);
/// - nom (majburiy, xato maydon ostida);
/// - "Vaqti": "Bugun / Ertaga / Bir haftadan keyin" kapsulalari, sana,
///   boshlanish (bo'sh bo'lsa — 09:00) va ixtiyoriy tugash vaqti ("×");
/// - "Eslatma" — kapsulalar (15 / 30 daqiqa, 1 soat, 1 kun, eslatmasiz;
///   standart — 30 daqiqa);
/// - "Qo'shimcha": manzil va ish ("Mening ishlarim" ochiq bo'lsa; [caseId] —
///   oldindan tanlangan);
/// - pastda bitta "Saqlash" (kutish → ✓, so'ng sahifa yopiladi).
///
/// 422 — xato aynan maydon ostida, boshqa xato — pastda. Saqlanmagan
/// ma'lumot bilan chiqishda qizil tasdiq oynasi.
///
/// Web (faqat shartnoma): `CalendarPanel.tsx` (qo'shish oynasi).
class CalendarEventFormScreen extends ConsumerStatefulWidget {
  const CalendarEventFormScreen({super.key, this.day, this.caseId = '', this.type = '', this.event});

  static const routeName = 'calendar-event-form';

  /// Boshlang'ich sana (null — bugun).
  final DateTime? day;
  final String caseId;

  /// Boshlang'ich tur ('' — sud majlisi).
  final String type;

  /// Tahrirlanadigan voqea (null — yangi).
  final CalendarEvent? event;

  @override
  ConsumerState<CalendarEventFormScreen> createState() => _CalendarEventFormScreenState();
}

class _CalendarEventFormScreenState extends ConsumerState<CalendarEventFormScreen> {
  final _title = TextEditingController();
  final _location = TextEditingController();
  late String _type;
  late DateTime _date;
  late TimeOfDay _start;
  TimeOfDay? _end;
  int? _reminder;
  late String _caseId;

  /// Tahrirlanayotgan voqeaning tugashi boshqa kunda — formada ko'rsatilmaydi va o'zgartirilmaydi.
  var _keepEnd = false;

  bool _tried = false;
  FormSaveState _state = FormSaveState.idle;
  bool _leaving = false;
  bool _wasDirty = false;
  late final String _initial;
  Map<String, String> _fieldErrors = const {};
  String _formError = '';
  CalendarEvent? _saved;

  /// Server xato beradigan maydonlar (ostida ko'rsatiladi).
  static const _knownFields = {
    'type',
    'title',
    'starts_at',
    'ends_at',
    'location',
    'reminder_minutes_before',
    'case_id',
  };

  bool get _editing => widget.event != null;
  bool get _sending => _state != FormSaveState.idle;

  @override
  void initState() {
    super.initState();
    final now = ref.read(calendarClockProvider)();
    final e = widget.event;
    if (e != null) {
      final s = (e.startsAt ?? now).toLocal();
      _type = e.type.isEmpty ? CalendarRules.creatableTypes.first : e.type;
      _title.text = e.title;
      _location.text = e.location;
      _date = DateTime(s.year, s.month, s.day);
      _start = TimeOfDay(hour: s.hour, minute: s.minute);
      final end = e.endsAt?.toLocal();
      if (end != null && e.startsAt != null && end.isAfter(s)) {
        if (CalendarDays.sameDay(end, s)) {
          _end = TimeOfDay(hour: end.hour, minute: end.minute);
        } else {
          _keepEnd = true;
        }
      }
      _reminder = e.reminderMinutes;
      _caseId = e.caseId;
    } else {
      // Standart tur va eslatma — "Kalendar" sozlamalaridan (o'zgartirilmagan bo'lsa: sud majlisi, 30 daqiqa).
      final settings = ref.read(calendarSettingsProvider);
      const types = CalendarRules.creatableTypes;
      _type = types.contains(widget.type)
          ? widget.type
          : (types.contains(settings.defaultType) ? settings.defaultType : types.first);
      final d = widget.day ?? now;
      _date = DateTime(d.year, d.month, d.day);
      _start = const TimeOfDay(hour: CalendarRules.defaultStartHour, minute: 0);
      _reminder = settings.timedAlert;
      _caseId = widget.caseId.trim();
    }
    _initial = _snapshot();
    _title.addListener(_onText);
    _location.addListener(_onText);
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    super.dispose();
  }

  String _snapshot() => [
    _type,
    _title.text.trim(),
    CalendarDays.keyOf(_date),
    _minutes(_start),
    _end == null ? '' : _minutes(_end!),
    _location.text.trim(),
    _reminder ?? '',
    _caseId,
  ].join('|');

  bool get _dirty => _snapshot() != _initial;

  void _onText() {
    final dirty = _dirty;
    if (dirty != _wasDirty && mounted) setState(() => _wasDirty = dirty);
  }

  void _set(VoidCallback change) => setState(() {
    change();
    _wasDirty = _dirty;
  });

  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  static TimeOfDay _ofMinutes(int m) => TimeOfDay(hour: m ~/ 60, minute: m % 60);

  bool get _endInvalid => _end != null && _minutes(_end!) <= _minutes(_start);

  /// Kun ichida tugash vaqti qo'yish mumkinmi (boshlanishdan kamida 5 daqiqa keyin).
  bool get _endPossible => _minutes(_start) <= 23 * 60 + 50;

  DateTime get _todayDate {
    final now = ref.read(calendarClockProvider)();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _quickDate(_QuickDay q) => switch (q) {
    _QuickDay.today => _todayDate,
    _QuickDay.tomorrow => CalendarDays.addDays(_todayDate, 1),
    _QuickDay.week => CalendarDays.addDays(_todayDate, 7),
  };

  _QuickDay? get _quick {
    for (final q in _QuickDay.values) {
      if (CalendarDays.sameDay(_quickDate(q), _date)) return q;
    }
    return null;
  }

  DateTime _at(TimeOfDay t) => DateTime(_date.year, _date.month, _date.day, t.hour, t.minute);

  Future<void> _pickDate() async {
    final l = AppLocalizations.of(context);
    final now = ref.read(calendarClockProvider)();
    final picked = await showDateSheet(
      context,
      title: l.calendarFieldDate,
      initial: _date,
      min: DateTime(now.year - 5),
      max: DateTime(now.year + 10, 12, 31),
    );
    if (picked != null && mounted) _set(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _pickStart() async {
    final l = AppLocalizations.of(context);
    final picked = await showTimeSheet(context, title: l.calendarFieldStart, initial: _start, minuteStep: 5);
    if (picked == null || !mounted) return;
    _set(() {
      // Tugash vaqti bo'lsa — davomiylik saqlanadi (kun ichida qolsa).
      final end = _end;
      if (end != null) {
        final next = _minutes(picked) + (_minutes(end) - _minutes(_start));
        _end = _minutes(end) > _minutes(_start) && next < 24 * 60 ? _ofMinutes(next) : null;
      }
      _start = picked;
    });
  }

  Future<void> _pickEnd() async {
    final l = AppLocalizations.of(context);
    final min = _minutes(_start) + 5;
    final suggested = _end ?? _ofMinutes((_minutes(_start) + 60).clamp(min, 23 * 60 + 55));
    final picked = await showTimeSheet(
      context,
      title: l.calendarFieldEnd,
      initial: suggested,
      min: _ofMinutes(min),
      minuteStep: 5,
    );
    if (picked != null && mounted) _set(() => _end = picked);
  }

  Future<void> _pickCase(List<CalendarCase> cases) async {
    final l = AppLocalizations.of(context);
    final picked = await showSelectSheet<String>(
      context,
      title: l.calendarCaseSheet,
      selected: _caseId,
      options: [
        SelectOption(value: '', label: l.calendarCaseNone),
        for (final c in cases)
          SelectOption(
            value: c.id,
            label: c.label,
            subtitle: c.title.isNotEmpty && c.number.isNotEmpty ? c.number : null,
            icon: AppIcons.folder,
          ),
      ],
    );
    if (picked != null && mounted) _set(() => _caseId = picked);
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final lang = CalendarLabels.langOf(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _formError = '';
      _fieldErrors = const {};
    });
    if (_title.text.trim().isEmpty || _endInvalid || _sending) return;
    setState(() => _state = FormSaveState.busy);
    final start = _at(_start);
    final end = _end == null ? null : _at(_end!);
    final input = CalendarEventInput(
      type: _type,
      title: _title.text,
      startsAt: start,
      endsAt: end,
      location: _location.text,
      reminderMinutes: _reminder,
      caseId: _caseId,
    );
    try {
      final repo = ref.read(calendarRepositoryProvider);
      final before = widget.event;
      final saved = before == null ? await repo.create(input) : await repo.update(before, input, keepEnd: _keepEnd);
      if (!mounted) return;
      // Javob qisqa bo'lsa — kiritilgan qiymatlar bilan (kalendar shu kunni ko'rsatadi).
      final event = saved.startsAt != null
          ? saved
          : CalendarEvent(
              id: saved.id.isNotEmpty ? saved.id : (before?.id ?? ''),
              type: _type,
              title: input.title.trim(),
              caseId: _caseId,
              startsAt: start.toUtc(),
              endsAt: _keepEnd ? before?.endsAt : end?.toUtc(),
              location: input.location.trim(),
              status: before?.status ?? '',
              reminderMinutes: _reminder,
              reminderScheduled: _reminder != null,
            );
      setState(() {
        _saved = event;
        _leaving = true;
        _state = FormSaveState.done;
      });
    } catch (e) {
      if (!mounted) return;
      final fields = fieldErrorsOf(e, lang);
      final shown = fields.keys.any(_knownFields.contains);
      setState(() {
        _state = FormSaveState.idle;
        _fieldErrors = fields;
        _formError = shown ? '' : errorText(context, e);
        if (_formError.isEmpty && !shown) _formError = l.commonServerError;
      });
    }
  }

  void _finish() {
    if (mounted) Navigator.of(context).pop(_saved);
  }

  Future<void> _confirmLeave() async {
    if (!await showDiscardSheet(context) || !mounted) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = CalendarLabels.langOf(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final now = ref.read(calendarClockProvider)();
    final casesOpen = ref.watch(sessionProvider.select(calendarCasesOpen));
    final titleError = _fieldErrors['title'] ?? (_tried && _title.text.trim().isEmpty ? l.calendarErrTitle : null);
    final endError = _fieldErrors['ends_at'] ?? (_tried && _endInvalid ? l.calendarErrEnd : null);
    final end = _end;
    final busy = _sending;
    final types = [...CalendarRules.creatableTypes, if (!CalendarRules.creatableTypes.contains(_type)) _type];
    final reminders = <int>[15, 30, 60, 1440];
    final r = _reminder;
    if (r != null && !reminders.contains(r)) {
      reminders
        ..add(r)
        ..sort();
    }
    final heading = _editing ? l.calendarEditTitle : l.calendarFormTitle;
    return PopScope(
      canPop: !busy && (_leaving || !_wasDirty),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) _confirmLeave();
      },
      child: FormScaffold(
        title: heading,
        hero: FormHero(
          image: CalendarLabels.calendarGlyph,
          title: heading,
          lead: _editing ? l.calendarEditLead : l.calendarFormLead,
        ),
        saveBar: FormSaveBar(
          key: const ValueKey('calendar-form-save'),
          label: l.commonSave,
          state: _state,
          onPressed: busy ? null : _submit,
          doneHold: const Duration(milliseconds: 360),
          onDone: _finish,
        ),
        children: [
          FormSection(
            title: l.calendarSectionType,
            framed: false,
            footer: _fieldErrors['type'] == null ? null : FormRowError(_fieldErrors['type']),
            children: [
              FormChoiceCards<String>(
                choices: [
                  for (final t in types)
                    FormChoice(value: t, label: CalendarLabels.type(l, t), image: CalendarLabels.typeGlyph(t)),
                ],
                value: _type,
                error: _fieldErrors['type'] != null,
                onChanged: busy ? null : (t) => _set(() => _type = t),
              ),
            ],
          ),
          FormSection(
            children: [
              FormTextRow(
                key: const ValueKey('calendar-form-title'),
                icon: AppIcons.edit,
                label: l.calendarFieldTitle,
                hint: l.calendarFieldTitleHint,
                controller: _title,
                maxLength: 200,
                maxLines: null,
                textInputAction: TextInputAction.next,
                enabled: !busy,
                error: titleError,
                onChanged: (_) {
                  if (_tried || _fieldErrors.isNotEmpty) setState(() {});
                },
              ),
            ],
          ),
          FormSection(
            title: l.calendarGroupTime,
            header: FormQuickChips<_QuickDay>(
              semanticLabel: l.calendarFieldDate,
              items: [
                (_QuickDay.today, l.calendarToday),
                (_QuickDay.tomorrow, l.calendarQuickTomorrow),
                (_QuickDay.week, l.calendarQuickWeek),
              ],
              value: _quick,
              onChanged: (q) {
                if (!busy) _set(() => _date = _quickDate(q));
              },
            ),
            children: [
              FormFieldRow(
                key: const ValueKey('calendar-form-date'),
                icon: AppIcons.calendar,
                label: l.calendarFieldDate,
                value: CalendarLabels.weekdayDate(_date, lang, today: now),
                error: _fieldErrors['starts_at'],
                onTap: busy ? null : _pickDate,
              ),
              FormFieldRow(
                key: const ValueKey('calendar-form-start'),
                icon: AppIcons.schedule,
                label: l.calendarFieldStart,
                value: CalendarLabels.clock(_start.hour, _start.minute),
                onTap: busy ? null : _pickStart,
              ),
              if (!_keepEnd)
                FormFieldRow(
                  key: const ValueKey('calendar-form-end'),
                  icon: AppIcons.hourglass,
                  label: l.calendarFieldEnd,
                  value: end == null ? null : CalendarLabels.clock(end.hour, end.minute),
                  placeholder: l.calendarFieldEndNone,
                  error: endError,
                  onTap: busy || !_endPossible ? null : _pickEnd,
                  trailing: end == null
                      ? null
                      : IconButton(
                          tooltip: l.calendarEndClear,
                          onPressed: busy ? null : () => _set(() => _end = null),
                          icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
                        ),
                ),
            ],
          ),
          FormSection(
            title: l.calendarFieldReminder,
            caption: l.calendarReminderCaption,
            framed: false,
            footer: _fieldErrors['reminder_minutes_before'] == null
                ? null
                : FormRowError(_fieldErrors['reminder_minutes_before']),
            children: [
              FormQuickChips<int>(
                semanticLabel: l.calendarFieldReminder,
                items: [
                  for (final m in reminders) (m, CalendarLabels.reminderChip(l, m)),
                  (-1, l.calendarReminderNone),
                ],
                value: _reminder ?? -1,
                onChanged: (m) {
                  if (!busy) _set(() => _reminder = m < 0 ? null : m);
                },
              ),
            ],
          ),
          FormSection(
            title: l.calendarGroupMore,
            children: [
              FormTextRow(
                key: const ValueKey('calendar-form-location'),
                icon: AppIcons.place,
                label: l.calendarFieldLocation,
                hint: l.calendarFieldLocationHint,
                controller: _location,
                maxLength: 200,
                maxLines: null,
                enabled: !busy,
                error: _fieldErrors['location'],
              ),
              if (casesOpen) _caseRow(l, busy),
            ],
          ),
          if (_formError.isNotEmpty)
            StateBar(icon: AppIcons.warning, title: '', text: _formError, tone: StateBarTone.danger),
        ],
      ),
    );
  }

  /// "Ish" qatori: ro'yxat yuklanmoqda, xato ("Qayta urinish") yoki tanlov.
  Widget _caseRow(AppLocalizations l, bool busy) {
    final cases = ref.watch(calendarCasesProvider);
    final list = cases.value ?? const <CalendarCase>[];
    final picked = list.where((c) => c.id == _caseId).firstOrNull;
    final value = _caseId.isEmpty ? l.calendarCaseNone : (picked?.label ?? l.calendarCaseSelected);
    if (cases.hasError && !cases.hasValue) {
      return CalendarCaseRow(
        label: l.calendarFieldCase,
        value: value,
        error: l.calendarCasesFailed,
        trailing: IconButton(
          tooltip: l.commonRetry,
          onPressed: () => ref.invalidate(calendarCasesProvider),
          icon: const Icon(AppIcons.refresh, size: 20),
        ),
      );
    }
    return CalendarCaseRow(
      key: const ValueKey('calendar-form-case'),
      label: l.calendarFieldCase,
      value: cases.isLoading && !cases.hasValue ? l.commonLoading : value,
      note: picked != null && picked.title.isNotEmpty ? picked.number : '',
      error: _fieldErrors['case_id'],
      onTap: busy || !cases.hasValue ? null : () => _pickCase(list),
    );
  }
}
