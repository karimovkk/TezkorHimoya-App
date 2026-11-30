import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/tick_checkbox.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_controller.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_actions.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_form_rows.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_labels.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_skeleton.dart';

/// Vazifa tafsilotini alohida sahifada ochadi (ildiz navigatorida).
Future<void> openTaskDetail(BuildContext context, String taskId) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: TaskDetailScreen.routeName),
        builder: (_) => TaskDetailScreen(taskId: taskId),
      ),
    );

/// Vazifa tafsiloti (2026-11-24, forma to'plami uslubida): katta nom, to'rt
/// bosqich doiralari ichida glif (Bajarilishi kerak → Jarayonda →
/// Tekshiruvda → Bajarildi; hozirgisi ko'k), muddati o'tgan — qizil holat
/// qatori, bloklangan — kulrang; "Vazifa" kartasi (muddat, muhimlik, ish —
/// bosilsa ish sahifasi), tavsif va nazorat ro'yxati — bandni bir bosishda
/// belgilash (`PATCH /tasks/{id} {checklist}`, xatoda qaytadi). Pastda
/// bitta asosiy amal — keyingi bosqich; "⋮" — orqaga qaytarish, bloklash,
/// tahrirlash, o'chirish (qizil tasdiq). 403 — faqat o'qish.
///
/// Web: `desk/apps/TasksApp.tsx` (tafsilotlar paneli), `TaskBoard.tsx`.
class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  static const routeName = 'task-detail';

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(tasksProvider);
    final s = value.value;
    final task = s?.byId(taskId);
    final readOnly = s?.readOnly ?? true;
    final busy = s?.busy.contains(taskId) ?? false;
    final next = task == null ? null : TaskRules.next(TaskRules.stageOf(task.status));
    return Scaffold(
      appBar: AppBar(
        title: TaskPageTitle(l.tasksDetailTitle),
        actions: [
          if (task != null && !readOnly)
            IconButton(
              key: const ValueKey('task-detail-menu'),
              tooltip: l.tasksMore,
              onPressed: busy
                  ? null
                  : () => showTaskMenu(context, ref, task, onDeleted: () => Navigator.of(context).maybePop()),
              icon: const Icon(AppIcons.moreVertical),
            ),
          const HelpAction(),
        ],
      ),
      bottomNavigationBar: task != null && !readOnly && next != null
          ? FormSaveBar(
              key: const ValueKey('task-detail-next'),
              label: TaskLabels.nextAction(l, next),
              icon: TaskLabels.nextIcon(next),
              state: busy ? FormSaveState.busy : FormSaveState.idle,
              onPressed: busy ? null : () => runTaskStatus(context, ref, task, next.code, moved: true),
            )
          : null,
      body: switch ((s, task)) {
        (null, _) when value.hasError => ErrorView(error: value.error, onRetry: () => ref.invalidate(tasksProvider)),
        (null, _) => const TaskListSkeleton(),
        (_, null) => EmptyView(icon: AppIcons.duoSearch, message: l.commonNotFound),
        (final state?, final t?) => _Body(task: t, readOnly: state.readOnly, busy: busy),
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.task, required this.readOnly, required this.busy});

  final WorkTask task;
  final bool readOnly;
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lang = TaskLabels.langOf(context);
    final now = ref.read(tasksClockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = TaskRules.dayKey(today);
    final t = task;
    final stage = TaskRules.stageOf(t.status);
    final overdue = TaskRules.overdue(t, todayKey);
    final blocked = TaskRules.blocked(t);
    final due = TaskRules.parseDay(t.dueDate);
    final dueText = due == null ? '' : TaskLabels.day(due, lang, today: today);
    final casesOpen = ref.watch(sessionProvider.select(taskCasesOpen));
    final canOpenCase = casesOpen && t.caseId.isNotEmpty;
    final meta = [
      if (t.createdAt != null) l.tasksCreatedAt(formatDateTime(t.createdAt)),
      if (t.updatedAt != null && t.updatedAt != t.createdAt) l.tasksUpdatedAt(formatDateTime(t.updatedAt)),
    ];
    var order = 0;
    // Ochilganda bo'limlar navbat bilan chiqadi (kalit — bo'lim qo'shilsa/olinsa qolganlari qayta chiqmasin).
    Widget enter(String id, Widget child) =>
        FadeSlideIn(key: ValueKey('enter-$id'), delay: FormScaffold.stagger * (order++).clamp(0, 6), child: child);
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + MediaQuery.paddingOf(context).bottom),
      children: [
        enter(
          'title',
          FitText(
            t.title,
            minScale: 0.6,
            style: theme.textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.w700, height: 1.2),
          ),
        ),
        const SizedBox(height: 14),
        // To'rt bosqich: o'tilganlari to'q, hozirgisi ko'k, keyingilari kulrang.
        enter(
          'stages',
          AppCard(
            padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
            // Bosqich nomlari uzun ("К выполнению", "На проверке"): to'rt ustunda
            // katta matnda so'z bo'linmasin — yozuvlar ×1,3 dan oshmaydi (ekran
            // o'quvchi to'liq nomni o'qiydi).
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: CaseStepTrack(
                key: const ValueKey('task-detail-stages'),
                step: stage.index + 1,
                allPassed: stage == TaskStage.done,
                labels: [for (final s in TaskStage.values) TaskLabels.stage(l, s)],
                images: [for (final s in TaskStage.values) TaskLabels.stageImage(s)],
                semanticsLabel: l.tasksStageTrack(TaskLabels.stage(l, stage)),
              ),
            ),
          ),
        ),
        if (overdue || blocked) ...[
          const SizedBox(height: 12),
          enter(
            'state',
            overdue
                ? StateBar(icon: AppIcons.warning, title: '', text: l.tasksOverdue(dueText), tone: StateBarTone.danger)
                : StateBar(
                    icon: AppIcons.pauseCircle,
                    title: l.tasksBlocked,
                    text: l.tasksBlockedHint,
                    tone: StateBarTone.neutral,
                  ),
          ),
        ],
        const SizedBox(height: 22),
        enter(
          'task',
          FormSection(
            title: l.tasksGroupTask,
            children: [
              FormFieldRow(
                icon: AppIcons.calendar,
                label: l.tasksFieldDue,
                value: dueText,
                placeholder: l.tasksDueNone,
                chevron: false,
              ),
              FormFieldRow(
                icon: TaskLabels.priorityIcon(t.priority),
                label: l.tasksFieldPriority,
                value: TaskLabels.priority(l, t.priority),
                chevron: false,
              ),
              if (t.caseTitle.isNotEmpty || canOpenCase)
                FormFieldRow(
                  key: const ValueKey('task-detail-case'),
                  icon: AppIcons.folder,
                  label: canOpenCase ? l.tasksOpenCase : l.tasksGroupCase,
                  value: t.caseTitle.isNotEmpty ? t.caseTitle : l.tasksCaseSelected,
                  onTap: canOpenCase ? () => openRoute(context, Routes.caseDetail(t.caseId)) : null,
                ),
            ],
          ),
        ),
        if (t.description.isNotEmpty) ...[
          const SizedBox(height: 22),
          enter(
            'details',
            FormSection(
              title: l.tasksGroupDetails,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: SelectableText(t.description, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
                ),
              ],
            ),
          ),
        ],
        if (t.checklist.isNotEmpty) ...[
          const SizedBox(height: 22),
          enter(
            'checklist',
            FormSection(
              title: '${l.tasksGroupChecklist} · ${t.checkedCount}/${t.checklist.length}',
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < t.checklist.length; i++)
                        TickCheckbox(
                          key: ValueKey('task-check-$i'),
                          value: t.checklist[i].done,
                          onChanged: readOnly || busy ? null : (_) => runTaskCheck(context, ref, t, i),
                          label: Text(
                            t.checklist[i].text,
                            style: TextStyle(
                              decoration: t.checklist[i].done ? TextDecoration.lineThrough : null,
                              color: t.checklist[i].done ? cs.onSurfaceVariant : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              meta.join('\n'),
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.5),
            ),
          ),
        ],
      ],
    );
  }
}
