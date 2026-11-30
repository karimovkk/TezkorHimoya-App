import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_labels.dart';

/// Vazifa kartasi (2026-11-25, egasi: "Vazifalarim pageni o'zini ham to'g'irlab chiq" — kartalar katta, har
/// birida keng tugma takrorlanardi, tavsif qator o'rtasida kesilardi): ixcham qator — chapda dumaloq belgi
/// (bir bosishda "Bajarildi", bajarilganda — qayta ochish; ichida bosqich: bo'sh, yarim, ko'z, ✓), o'ngda
/// nom (bajarilgani — ustidan chizilgan), tavsif (bitta qator, oxiri xiralashadi), ixcham yorliqlar — muddat
/// (o'tgani qizil), ish, "2/4", "Yuqori", "Bloklangan" — va keyingi bosqichga kichik tugma ("Boshlash",
/// "Tekshiruvga"; "Bajarildi" — doira o'zi). Karta bosilsa — tafsilot, "⋮" — boshqa amallar.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.today,
    this.readOnly = false,
    this.busy = false,
    this.onOpen,
    this.onNext,
    this.onDone,
    this.onMenu,
    this.actionKey,
  });

  final WorkTask task;
  final DateTime today;
  final bool readOnly;

  /// So'rov ketmoqda (doirada aylana).
  final bool busy;
  final VoidCallback? onOpen;

  /// Keyingi bosqich ([TaskRules.next]).
  final ValueChanged<TaskStage>? onNext;

  /// Doira: true — bajarildi, false — qayta ochildi.
  final ValueChanged<bool>? onDone;
  final VoidCallback? onMenu;

  /// Doira atrofidagi kalit — tanishtiruv ko'rsatkichi shu yerni ko'rsatadi.
  final Key? actionKey;

  /// Tavsif qatori (testlar uchun: bitta qatorda xiralashadi, "…" siz).
  static const descriptionKey = ValueKey('task-card-description');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lang = TaskLabels.langOf(context);
    final t = task;
    final todayKey = TaskRules.dayKey(today);
    final stage = TaskRules.stageOf(t.status);
    final next = TaskRules.next(stage);
    final overdue = TaskRules.overdue(t, todayKey);
    final blocked = TaskRules.blocked(t);
    final high = TaskRules.priorityOf(t.priority) == 'high';
    final due = TaskLabels.due(l, t, lang, today: today);
    final done = stage == TaskStage.done;
    final canEdit = !readOnly && onDone != null;
    final chips = <Widget>[
      if (due.isNotEmpty)
        _Chip(
          icon: overdue ? AppIcons.warning : AppIcons.calendar,
          text: due,
          color: overdue && !done ? cs.error : null,
        ),
      if (high && !done) _Chip(icon: AppIcons.flag, text: TaskLabels.priorityTag(l, t.priority), color: cs.primary),
      if (t.checklist.isNotEmpty)
        _Chip(icon: AppIcons.checkSquare, text: l.tasksChecklistCount(t.checkedCount, t.checklist.length)),
      if (t.caseTitle.isNotEmpty) _Chip(icon: AppIcons.folder, text: t.caseTitle),
      if (blocked) _Chip(icon: AppIcons.pauseCircle, text: l.tasksBlocked, strong: true),
    ];
    final showNext = !readOnly && next != null && next != TaskStage.done && onNext != null;
    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KeyedSubtree(
            key: actionKey,
            child: _StageCircle(
              key: ValueKey('task-done-${t.id}'),
              stage: stage,
              busy: busy,
              label: done ? l.tasksStageTodo : l.tasksActionDone,
              onTap: canEdit && !busy ? () => onDone!(!done) : null,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(
                    t.title,
                    minScale: 0.7,
                    style: theme.textTheme.titleSmall!.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      color: done ? cs.onSurfaceVariant : cs.onSurface,
                      decoration: done ? TextDecoration.lineThrough : null,
                      decorationColor: cs.onSurfaceVariant,
                    ),
                  ),
                  if (t.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      t.description,
                      key: descriptionKey,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                    ),
                  ],
                  if (chips.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: chips),
                  ],
                  if (showNext) ...[
                    const SizedBox(height: 8),
                    _NextButton(
                      key: ValueKey('task-next-${t.id}'),
                      label: TaskLabels.nextAction(l, next),
                      icon: TaskLabels.nextIcon(next),
                      onTap: busy ? null : () => onNext!(next),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (!readOnly && onMenu != null)
            IconButton(
              tooltip: l.tasksMore,
              onPressed: busy ? null : onMenu,
              icon: Icon(AppIcons.moreVertical, color: cs.onSurfaceVariant),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}

/// Dumaloq bosqich belgisi (48 pt): bo'sh halqa — bajarilishi kerak, yarim to'la — jarayonda, ko'z —
/// tekshiruvda, ko'k doira va ✓ — bajarildi. Bosilsa — bajarildi / qayta ochish (yengil "sakrash").
class _StageCircle extends StatelessWidget {
  const _StageCircle({super.key, required this.stage, required this.busy, required this.label, this.onTap});

  final TaskStage stage;
  final bool busy;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final done = stage == TaskStage.done;
    final Widget inner = busy
        ? const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2))
        : switch (stage) {
            TaskStage.done => Icon(AppIcons.check, size: 15, color: cs.onPrimary),
            TaskStage.review => Icon(AppIcons.visibility, size: 13, color: cs.primary),
            TaskStage.doing => CustomPaint(size: const Size.square(12), painter: _HalfPainter(cs.primary)),
            TaskStage.todo => const SizedBox.shrink(),
          };
    return Semantics(
      button: onTap != null,
      checked: done,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: AnimatedContainer(
              duration: motionDurationOf(context, const Duration(milliseconds: 200)),
              curve: Curves.easeOutBack,
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? cs.primary : Colors.transparent,
                border: Border.all(color: done || stage != TaskStage.todo ? cs.primary : cs.outline, width: 2),
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: motionDurationOf(context, const Duration(milliseconds: 180)),
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: KeyedSubtree(key: ValueKey((stage, busy)), child: inner),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HalfPainter extends CustomPainter {
  _HalfPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(Offset.zero & size, -1.5708, 3.14159, true, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HalfPainter old) => old.color != color;
}

/// Keyingi bosqich — ixcham och ko'k tugma (48 pt bosish joyi).
class _NextButton extends StatelessWidget {
  const _NextButton({super.key, required this.label, required this.icon, this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: onTap == null ? 0.05 : 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: cs.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: FitText(
                    label,
                    minScale: 0.7,
                    style: theme.textTheme.labelLarge!.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ixcham yorliq: belgi va matn (kulrang; muddati o'tgani — qizil, muhimi — ko'k).
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, this.color, this.strong = false});

  final IconData icon;
  final String text;
  final Color? color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final fg = color ?? (strong ? cs.onSurface : cs.onSurfaceVariant);
    final size = MediaQuery.textScalerOf(context).scale(14).clamp(14.0, 22.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (color ?? cs.onSurfaceVariant).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: size, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: FitText(
              text,
              minScale: 0.7,
              style: theme.textTheme.labelMedium!.copyWith(
                color: fg,
                fontWeight: color != null || strong ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
