import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';

import 'package:tezkor_himoya_app/features/tasks/data/models/task_case.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/task_input.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_controller.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_form_rows.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_labels.dart';

/// Vazifa formasini alohida sahifada ochadi (ildiz navigatorida). [task] —
/// tahrirlanadigan vazifa (null — yangi); [caseId]/[caseTitle] — yangi
/// vazifa shu ishga bog'lanadi. Natija — saqlangan vazifa.
Future<WorkTask?> openTaskForm(
  BuildContext context, {
  WorkTask? task,
  String caseId = '',
  String caseTitle = '',
  String clientId = '',
  String clientName = '',
}) => Navigator.of(context, rootNavigator: true).push<WorkTask>(
  MaterialPageRoute<WorkTask>(
    settings: const RouteSettings(name: TaskFormScreen.routeName),
    builder: (_) =>
        TaskFormScreen(task: task, caseId: caseId, caseTitle: caseTitle, clientId: clientId, clientName: clientName),
  ),
);

/// Muddatning tezkor tanlovlari.
enum _Due {
  today(0),
  tomorrow(1),
  days3(3),
  week(7),
  none(null);

  const _Due(this.days);

  /// Bugundan necha kun keyin (null — muddatsiz).
  final int? days;
}

/// Vazifa yaratish (`POST /tasks`) va tahrirlash (`PATCH /tasks/{id}`) —
/// forma to'plamida (2026-11-24, egasi: "shablon ko'rinish bo'lmasin"):
/// tepada glifli bosh, keyin bo'limlar — nom va tavsif; muhimlik — glifli
/// kartalar (Yuqori · O'rta · Past, ustunlar soni — muhimlik); muddat —
/// tezkor tanlovlar (Bugun · Ertaga · 3 kundan keyin · Bir haftadan keyin ·
/// Muddatsiz) va sana qatori (g'ildirakli oyna, "×" — olib tashlash); ish —
/// "Mening ishlarim"dan tanlash (`case_id` + `case_title`) yoki erkin matn;
/// nazorat ro'yxati — alohida bandlar (qo'shish, o'chirish, belgilash).
/// Pastda bitta asosiy tugma: saqlanayotganda aylana, saqlangach ✓ va
/// sahifa yopiladi. Saqlanmagan ma'lumot bilan chiqishda qizil tasdiq oynasi.
///
/// Cheklovlar: nom majburiy, ≤ 200; tavsif ≤ 2000; muddat `YYYY-MM-DD`.
///
/// Web: `components/portal/TaskBoard.tsx` (`TaskModal`), `desk/apps/TasksApp.tsx`.
class TaskFormScreen extends ConsumerStatefulWidget {
  const TaskFormScreen({
    super.key,
    this.task,
    this.caseId = '',
    this.caseTitle = '',
    this.dueDate = '',
    this.clientId = '',
    this.clientName = '',
  });

  static const routeName = 'task-form';

  final WorkTask? task;
  final String caseId;
  final String caseTitle;

  /// Yangi vazifa muddati (`YYYY-MM-DD`; kalendardan — tanlangan kun).
  final String dueDate;

  /// Yangi vazifa shu mijozga (mijoz kartasidagi "Vazifalar"dan).
  final String clientId;
  final String clientName;

  @override
  ConsumerState<TaskFormScreen> createState() => _TaskFormScreenState();
}

/// Nazorat bandi (formada): kalit, matn maydoni va belgisi.
class _Item {
  _Item({required this.key, required String text, this.done = false, this.fresh = false})
    : controller = TextEditingController(text: text);

  final int key;
  final TextEditingController controller;
  bool done;

  /// Yangi qo'shilgan — maydon fokus oladi.
  final bool fresh;
}

class _TaskFormScreenState extends ConsumerState<TaskFormScreen> {
  WorkTask? get _old => widget.task;
  bool get _editing => widget.task != null;

  late final _title = TextEditingController(text: _old?.title ?? '');
  late final _description = TextEditingController(text: _old?.description ?? '');
  late final _caseText = TextEditingController(text: _old?.caseTitle ?? widget.caseTitle);
  late String _priority = TaskRules.priorityOf(_old?.priority ?? 'medium');
  late String _due = _old?.dueDate ?? (TaskRules.parseDay(widget.dueDate) == null ? '' : widget.dueDate.trim());
  late String _caseId = _old?.caseId ?? widget.caseId.trim();

  /// Tanlangan mijoz (`client_user_id`, MD 2026-11-26 §1 — ishsiz ham bog'lanadi). '' — tanlanmagan
  /// (bog'langan ishning mijozi ko'rsatiladi).
  late String _clientId = _old?.clientUserId ?? widget.clientId.trim();
  late String _clientName = _old?.clientName ?? widget.clientName.trim();
  late final List<_Item> _items = [
    for (final c in _old?.checklist ?? const <TaskCheckItem>[]) _Item(key: _nextKey(), text: c.text, done: c.done),
  ];

  bool _tried = false;
  bool _sending = false;
  bool _leaving = false;
  bool _wasDirty = false;

  /// Saqlangan vazifa: tugma ✓ ga aylangach sahifa shu natija bilan yopiladi.
  WorkTask? _saved;
  late final String _initial;
  Map<String, String> _fieldErrors = const {};
  String _formError = '';

  static int _seq = 0;
  static int _nextKey() => ++_seq;

  static const _knownFields = {
    'title',
    'priority',
    'due_date',
    'case_id',
    'case_title',
    'description',
    'checklist',
    'client_user_id',
  };

  @override
  void initState() {
    super.initState();
    _initial = _snapshot();
    _title.addListener(_onText);
    _description.addListener(_onText);
    _caseText.addListener(_onText);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _caseText.dispose();
    for (final i in _items) {
      i.controller.dispose();
    }
    super.dispose();
  }

  String _snapshot() => [
    _title.text.trim(),
    _description.text.trim(),
    _priority,
    _due,
    _caseId,
    _caseText.text.trim(),
    for (final i in _items) '${i.done ? 'x' : ' '}${i.controller.text.trim()}',
  ].join('|');

  void _onText() {
    final dirty = _snapshot() != _initial;
    if (dirty != _wasDirty && mounted) setState(() => _wasDirty = dirty);
  }

  void _set(VoidCallback change) => setState(() {
    change();
    _wasDirty = _snapshot() != _initial;
  });

  DateTime get _today {
    final now = ref.read(tasksClockProvider)();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _locked => _sending || _saved != null;

  /// Hozirgi muddatga mos tezkor tanlov (qo'lda tanlangan boshqa sana — null).
  _Due? get _quick {
    if (_due.isEmpty) return _Due.none;
    final d = TaskRules.parseDay(_due);
    if (d == null) return null;
    final days = (DateTime.utc(d.year, d.month, d.day).difference(_utcDay(_today)).inHours / 24).round();
    for (final q in _Due.values) {
      if (q.days == days) return q;
    }
    return null;
  }

  static DateTime _utcDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  void _pickQuick(_Due q) {
    final days = q.days;
    final t = _today;
    _set(() => _due = days == null ? '' : TaskRules.dayKey(DateTime(t.year, t.month, t.day + days)));
  }

  Future<void> _pickDue() async {
    final l = AppLocalizations.of(context);
    final today = _today;
    final picked = await showDateSheet(
      context,
      title: l.tasksFieldDue,
      initial: TaskRules.parseDay(_due) ?? today,
      min: DateTime(today.year - 5),
      max: DateTime(today.year + 10, 12, 31),
    );
    if (picked != null && mounted) _set(() => _due = TaskRules.dayKey(picked));
  }

  Future<void> _pickCase(List<TaskCase> cases) async {
    final l = AppLocalizations.of(context);
    final picked = await showSelectSheet<String>(
      context,
      title: l.tasksCaseSheet,
      selected: _caseId,
      options: [
        for (final c in cases)
          SelectOption(
            value: c.id,
            label: c.label,
            subtitle: c.title.isNotEmpty && c.number.isNotEmpty ? c.number : null,
            icon: AppIcons.folder,
          ),
      ],
    );
    if (picked == null || !mounted) return;
    final c = cases.where((x) => x.id == picked).firstOrNull;
    _set(() {
      _caseId = picked;
      if (c != null) _caseText.text = c.label;
    });
  }

  /// Mijoz tanlash (2026-11-26, egasi: "mijoz tanlanadi, keyin uning ishi; bitta bo'lsa — o'zi"): ishi bitta —
  /// o'zi bog'lanadi, bir nechta — ishlari ro'yxati ochiladi, yo'q — mijoz ismi ish nomi o'rnida.
  Future<void> _pickClient(List<TaskClient> clients) async {
    final l = AppLocalizations.of(context);
    final picked = await showSelectSheet<String>(
      context,
      title: l.tasksClientSheet,
      selected: _clientId,
      options: [
        for (final c in clients)
          SelectOption(value: c.id, label: c.name.isNotEmpty ? c.name : l.tasksClientUnnamed, icon: AppIcons.person),
      ],
    );
    if (picked == null || !mounted) return;
    final client = clients.where((c) => c.id == picked).firstOrNull;
    if (client == null) return;
    final cases = (ref.read(taskCasesProvider).value ?? const <TaskCase>[])
        .where((c) => c.clientUserId == client.id)
        .toList();
    _set(() {
      _clientId = client.id;
      _clientName = client.name;
      _caseId = '';
      // Mijoz ismi ish nomi o'rniga yozilmaydi — mijoz o'zi bog'lanadi (MD §1).
      _caseText.text = '';
      if (cases.length == 1) {
        _caseId = cases.single.id;
        _caseText.text = cases.single.label;
      }
    });
    if (cases.length > 1 && mounted) await _pickCase(cases);
  }

  /// Yuboriladigan mijoz: tanlangani, bo'lmasa bog'langan ishning mijozi.
  String get _effectiveClient {
    if (_clientId.isNotEmpty) return _clientId;
    if (_caseId.isEmpty) return '';
    final linked = (ref.read(taskCasesProvider).value ?? const <TaskCase>[]).where((c) => c.id == _caseId);
    return linked.firstOrNull?.clientUserId ?? '';
  }

  /// "Mijoz" qatori: tanlangani (yoki bog'langan ishning mijozi) va "×"; bo'lmasa — "Mijozni tanlang".
  Widget _clientRow(AppLocalizations l) {
    final cs = Theme.of(context).colorScheme;
    final clients = ref.watch(taskClientsProvider).value ?? const <TaskClient>[];
    var id = _clientId;
    if (id.isEmpty && _caseId.isNotEmpty) {
      final linked = (ref.watch(taskCasesProvider).value ?? const <TaskCase>[]).where((c) => c.id == _caseId);
      id = linked.firstOrNull?.clientUserId ?? '';
    }
    final name = _clientName.isNotEmpty ? _clientName : (clients.where((c) => c.id == id).firstOrNull?.name ?? '');
    return FormFieldRow(
      key: const ValueKey('task-form-client'),
      icon: AppIcons.person,
      label: l.tasksFieldClient,
      value: name.isEmpty ? null : name,
      placeholder: l.tasksClientPick,
      enabled: !_locked && clients.isNotEmpty,
      chevron: name.isEmpty,
      onTap: _locked || clients.isEmpty ? null : () => _pickClient(clients),
      trailing: name.isEmpty
          ? null
          : IconButton(
              tooltip: l.tasksClientClear,
              onPressed: _locked
                  ? null
                  : () => _set(() {
                      _clientId = '';
                      _clientName = '';
                      _caseId = '';
                      _caseText.text = '';
                    }),
              icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
            ),
    );
  }

  void _addItem() => _set(() => _items.add(_Item(key: _nextKey(), text: '', fresh: true)));

  void _removeItem(_Item item) {
    _set(() => _items.remove(item));
    // Maydon kadr tugagach yo'q qilinadi (fokusdagi maydon bo'lishi mumkin).
    WidgetsBinding.instance.addPostFrameCallback((_) => item.controller.dispose());
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final lang = TaskLabels.langOf(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _formError = '';
      _fieldErrors = const {};
    });
    if (_title.text.trim().isEmpty) return;
    setState(() => _sending = true);
    final old = _old;
    // Ish ro'yxatdan bog'langan, nomi hali yozilmagan bo'lsa — ro'yxatdagi nomi.
    final linked = _caseId.isEmpty || _caseText.text.trim().isNotEmpty
        ? null
        : (ref.read(taskCasesProvider).value ?? const <TaskCase>[]).where((c) => c.id == _caseId).firstOrNull;
    final input = TaskInput(
      title: _title.text,
      priority: _priority,
      dueDate: _due,
      caseId: _caseId,
      caseTitle: linked?.label ?? _caseText.text,
      description: _description.text,
      checklist: [for (final i in _items) TaskCheckItem(text: i.controller.text, done: i.done)],
      clearDue: old != null && old.dueDate.isNotEmpty && _due.isEmpty,
      clearCase: old != null && old.caseId.isNotEmpty && _caseId.isEmpty,
      clientUserId: _effectiveClient,
      clearClient: old != null && old.clientUserId.isNotEmpty && _effectiveClient.isEmpty,
    );
    try {
      final ctl = ref.read(tasksProvider.notifier);
      final saved = old != null ? await ctl.save(old.id, input) : await ctl.create(input);
      if (!mounted) return;
      // Tugma ✓ ga aylanadi, so'ng sahifa yopiladi ([_finish]).
      setState(() {
        _saved = saved ?? _fallback(input);
        _leaving = true;
      });
    } catch (e) {
      if (!mounted) return;
      final fields = fieldErrorsOf(e, lang);
      final shown = fields.keys.any(_knownFields.contains);
      setState(() {
        _fieldErrors = fields;
        _formError = e is ApiError && e.isForbidden ? l.tasksForbidden : (shown ? '' : errorText(context, e));
        if (_formError.isEmpty && !shown) _formError = l.commonServerError;
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// ✓ ko'rsatilgach: sahifa saqlangan vazifa bilan yopiladi (foydalanuvchi
  /// o'zi "orqaga" bosgan bo'lsa — hech narsa).
  void _finish() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    Navigator.of(context).pop(_saved);
  }

  /// Javobda vazifa bo'lmasa — kiritilganlardan (ro'yxat baribir yangilanadi).
  WorkTask _fallback(TaskInput input) => WorkTask(
    id: _old?.id ?? '',
    title: input.title.trim(),
    status: _old?.status ?? TaskStage.todo.code,
    priority: input.priority,
    dueDate: input.dueDate,
    caseId: input.caseId,
    caseTitle: input.caseTitle.trim(),
    description: input.description.trim(),
    checklist: [
      for (final c in input.checklist)
        if (c.text.trim().isNotEmpty) TaskCheckItem(text: c.text.trim(), done: c.done),
    ],
  );

  Future<void> _confirmLeave() async {
    final l = AppLocalizations.of(context);
    final ok =
        await showActionSheet<bool>(
          context,
          builder: (sheet) => ActionSheet(
            icon: AppIcons.duoWarning,
            title: l.commonDiscardTitle,
            lead: l.commonDiscardText,
            danger: true,
            confirmLabel: l.commonDiscardConfirm,
            onConfirm: () => Navigator.of(sheet).pop(true),
            cancelLabel: l.commonBack,
            onCancel: () => Navigator.of(sheet).pop(false),
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Kalendardan (sahifasiz) ochilganda ham ro'yxat tirik turadi — saqlash uni yangilaydi.
    ref.listen(tasksProvider, (_, _) {});
    final l = AppLocalizations.of(context);
    final lang = TaskLabels.langOf(context);
    final cs = Theme.of(context).colorScheme;
    final casesOpen = ref.watch(sessionProvider.select(taskCasesOpen));
    final titleError = _fieldErrors['title'] ?? (_tried && _title.text.trim().isEmpty ? l.tasksErrTitle : null);
    final due = TaskRules.parseDay(_due);
    final checklistError = _fieldErrors['checklist'];
    final priorityError = _fieldErrors['priority'];
    final title = _editing ? l.tasksFormEdit : l.tasksFormNew;
    return PopScope(
      canPop: !_sending && (_leaving || !_wasDirty),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_sending) _confirmLeave();
      },
      child: FormScaffold(
        title: title,
        hero: FormHero(
          image: 'assets/images/glyphs/checklist.png',
          title: title,
          lead: _editing ? null : l.tasksFormNewLead,
        ),
        saveBar: FormSaveBar(
          key: const ValueKey('task-form-save'),
          label: _editing ? l.commonSave : l.commonAdd,
          state: _saved != null ? FormSaveState.done : (_sending ? FormSaveState.busy : FormSaveState.idle),
          onPressed: _locked ? null : _save,
          doneHold: const Duration(milliseconds: 380),
          onDone: _finish,
        ),
        children: [
          // Nima qilish kerak: nom va tavsif.
          FormSection(
            children: [
              FormTextRow(
                key: const ValueKey('task-form-title'),
                icon: AppIcons.edit,
                label: l.tasksFieldTitle,
                hint: l.tasksFieldTitleHint,
                controller: _title,
                maxLength: TaskInput.titleMax,
                maxLines: null,
                textInputAction: TextInputAction.next,
                enabled: !_locked,
                error: titleError,
                onChanged: (_) {
                  if (_tried || _fieldErrors.isNotEmpty) setState(() {});
                },
              ),
              FormTextRow(
                key: const ValueKey('task-form-description'),
                icon: AppIcons.editNote,
                label: l.tasksGroupDetails,
                hint: l.tasksFieldDescriptionHint,
                controller: _description,
                maxLength: TaskInput.descriptionMax,
                maxLines: null,
                minLines: 2,
                enabled: !_locked,
                error: _fieldErrors['description'],
              ),
            ],
          ),
          // Muhimlik: glifli kartalar (ustunlar — muhimlik darajasi).
          FormSection(
            title: l.tasksFieldPriority,
            framed: false,
            footer: priorityError == null ? null : FormRowError(priorityError),
            children: [
              FormChoiceCards<String>(
                key: const ValueKey('task-form-priority'),
                choices: [
                  for (final p in const ['high', 'medium', 'low'])
                    FormChoice(value: p, label: TaskLabels.priority(l, p), icon: TaskLabels.priorityIcon(p)),
                ],
                value: _priority,
                error: priorityError != null,
                onChanged: _locked ? null : (p) => _set(() => _priority = p),
              ),
            ],
          ),
          // Muddat: tezkor tanlovlar va sana qatori.
          FormSection(
            title: l.tasksFieldDue,
            header: FormQuickChips<_Due>(
              key: const ValueKey('task-form-due-quick'),
              semanticLabel: l.tasksFieldDue,
              items: [
                (_Due.today, l.tasksFilterToday),
                (_Due.tomorrow, l.tasksDueTomorrow),
                (_Due.days3, l.tasksDueIn3Days),
                (_Due.week, l.tasksDueInWeek),
                (_Due.none, l.tasksDueNoDate),
              ],
              value: _quick,
              onChanged: (q) {
                if (!_locked) _pickQuick(q);
              },
            ),
            children: [
              FormFieldRow(
                key: const ValueKey('task-form-due'),
                icon: AppIcons.calendar,
                label: l.tasksFieldDue,
                value: due == null ? null : TaskLabels.day(due, lang, today: _today),
                placeholder: l.tasksDuePick,
                error: _fieldErrors['due_date'],
                enabled: !_locked,
                onTap: _pickDue,
                trailing: due == null
                    ? null
                    : IconButton(
                        tooltip: l.tasksDueClear,
                        onPressed: _locked ? null : () => _set(() => _due = ''),
                        icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
                      ),
              ),
            ],
          ),
          // Ish: ro'yxatdan bog'langan yoki erkin matn.
          FormSection(title: l.tasksGroupCase, children: [_clientRow(l), ..._caseRows(l, casesOpen)]),
          // Nazorat ro'yxati.
          FormSection(
            title: l.tasksGroupChecklist,
            caption: l.tasksChecklistCaption,
            dividerIndent: 52,
            footer: checklistError == null ? null : FormRowError(checklistError),
            children: [
              for (final i in _items)
                _ChecklistEditRow(
                  key: ValueKey('task-item-${i.key}'),
                  item: i,
                  enabled: !_locked,
                  onToggle: () => _set(() => i.done = !i.done),
                  onRemove: () => _removeItem(i),
                  onChanged: (_) => _onText(),
                ),
              TaskActionRow(
                key: const ValueKey('task-form-add-item'),
                icon: AppIcons.add,
                label: l.tasksChecklistAdd,
                onTap: _locked ? null : _addItem,
              ),
            ],
          ),
          if (_formError.isNotEmpty)
            StateBar(icon: AppIcons.warning, title: '', text: _formError, tone: StateBarTone.danger),
        ],
      ),
    );
  }

  /// Ish: "Mening ishlarim"dan bog'langan bo'lsa — nomi va "×"; bo'lmasa —
  /// erkin matn va "Ishlarim ro'yxatidan tanlash".
  List<Widget> _caseRows(AppLocalizations l, bool casesOpen) {
    final cs = Theme.of(context).colorScheme;
    final cases = casesOpen ? ref.watch(taskCasesProvider) : null;
    final list = cases?.value ?? const <TaskCase>[];
    if (_caseId.isNotEmpty) {
      final linked = list.where((c) => c.id == _caseId).firstOrNull;
      final name = _caseText.text.trim().isNotEmpty ? _caseText.text.trim() : (linked?.label ?? l.tasksCaseSelected);
      return [
        FormFieldRow(
          key: const ValueKey('task-form-case-linked'),
          icon: AppIcons.folder,
          label: [l.tasksCaseLinked, if (linked != null && linked.number.isNotEmpty) linked.number].join(' · '),
          value: name,
          error: _fieldErrors['case_id'],
          enabled: !_locked,
          trailing: IconButton(
            tooltip: l.tasksCaseUnlink,
            onPressed: _locked ? null : () => _set(() => _caseId = ''),
            icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
          ),
        ),
      ];
    }
    return [
      FormTextRow(
        key: const ValueKey('task-form-case'),
        icon: AppIcons.folder,
        label: l.tasksFieldCase,
        hint: l.tasksFieldCaseHint,
        controller: _caseText,
        maxLength: TaskInput.titleMax,
        maxLines: null,
        enabled: !_locked,
        error: _fieldErrors['case_title'],
      ),
      if (cases != null && !(cases.hasValue && list.isEmpty))
        if (cases.hasError && !cases.hasValue)
          TaskActionRow(
            icon: AppIcons.refresh,
            label: l.tasksCasesFailed,
            onTap: () => ref.invalidate(taskCasesProvider),
          )
        else
          TaskActionRow(
            key: const ValueKey('task-form-pick-case'),
            image: 'assets/images/glyphs/briefcase.png',
            label: l.tasksCasePick,
            chevron: true,
            busy: cases.isLoading && !cases.hasValue,
            onTap: _locked || !cases.hasValue ? null : () => _pickCase(list),
          ),
    ];
  }
}

/// Nazorat bandi formada: belgi (48 pt), ramkasiz matn maydoni va "×".
class _ChecklistEditRow extends StatelessWidget {
  const _ChecklistEditRow({
    super.key,
    required this.item,
    required this.enabled,
    required this.onToggle,
    required this.onRemove,
    required this.onChanged,
  });

  final _Item item;
  final bool enabled;
  final VoidCallback onToggle;
  final VoidCallback onRemove;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
        child: Row(
          children: [
            _CheckButton(value: item.done, label: l.tasksChecklistDone, onTap: enabled ? onToggle : null),
            Expanded(
              child: TextField(
                controller: item.controller,
                autofocus: item.fresh,
                enabled: enabled,
                maxLines: null,
                maxLength: TaskInput.titleMax,
                textCapitalization: TextCapitalization.sentences,
                onChanged: onChanged,
                style: theme.textTheme.bodyLarge?.copyWith(
                  decoration: item.done ? TextDecoration.lineThrough : null,
                  color: item.done ? cs.onSurfaceVariant : cs.onSurface,
                ),
                decoration: taskBareDecoration(hint: l.tasksChecklistHint),
              ),
            ),
            IconButton(
              tooltip: l.tasksChecklistRemove,
              onPressed: enabled ? onRemove : null,
              icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// 22 pt katakcha 48 pt bosiladigan joyda: bo'sh — kulrang chegara,
/// belgilangan — ko'k va "✓" (silliq; "Harakatni kamaytirish"da darhol).
class _CheckButton extends StatelessWidget {
  const _CheckButton({required this.value, required this.label, required this.onTap});

  final bool value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      checked: value,
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: motionDurationOf(context, const Duration(milliseconds: 160)),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: value ? cs.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: value ? cs.primary : cs.onSurfaceVariant.withValues(alpha: 0.75), width: 2),
              ),
              child: value ? Icon(AppIcons.check, size: 15, color: cs.onPrimary) : null,
            ),
          ),
        ),
      ),
    );
  }
}
