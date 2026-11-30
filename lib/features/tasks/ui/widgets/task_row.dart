import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_labels.dart';

/// Vazifa qatori — iPhone "Eslatmalar"idek (2026-11-26, egasi tanlagan A variant: "qulayroq,
/// tushunarliroq"): chapda bosqich doirasi (bo'sh — bajarilishi kerak, yarim — jarayonda,
/// ko'z — tekshiruvda, ✓ — bajarildi; bosilsa — keyingi bosqich, bajarilganda — qayta ochiladi),
/// nom (muhimida oldida ko'k bayroqcha), ostida bitta izoh qatori ("Jarayonda · ish · 2/4"),
/// o'ngda qisqa muddat ("Bugun", "Ertaga", "28-noy"; o'tgani qizil). Bosish — tafsilot, bosib
/// turish — amallar oynasi. Qatorlar guruh kartasi ichida, orasida ingichka chiziq.
class TaskRow extends StatelessWidget {
  const TaskRow({
    super.key,
    required this.task,
    required this.today,
    this.readOnly = false,
    this.busy = false,
    this.divider = true,
    this.onOpen,
    this.onStage,
    this.onMenu,
    this.ringKey,
  });

  final WorkTask task;
  final DateTime today;
  final bool readOnly;
  final bool busy;
  final bool divider;
  final VoidCallback? onOpen;

  /// Doira bosildi: yangi bosqich (keyingisi yoki bajarilgandan — "bajarilishi kerak").
  final ValueChanged<TaskStage>? onStage;
  final VoidCallback? onMenu;

  /// Tanishtiruv ko'rsatkichi uchun doira kaliti.
  final Key? ringKey;

  /// Qisqa muddat: "Bugun", "Ertaga", "28-noy".
  static String shortDue(AppLocalizations l, String key, DateTime today, String lang) {
    final d = TaskRules.parseDay(key);
    if (d == null) return '';
    if (key == TaskRules.dayKey(today)) return l.tasksDueTodayShort;
    if (key == TaskRules.dayKey(today.add(const Duration(days: 1)))) return l.tasksDueTomorrowShort;
    return TaskLabels.dayShort(d, lang, today: today);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lang = TaskLabels.langOf(context);
    final t = task;
    final todayKey = TaskRules.dayKey(today);
    final stage = TaskRules.stageOf(t.status);
    final done = stage == TaskStage.done;
    final blocked = TaskRules.blocked(t);
    final overdue = TaskRules.overdue(t, todayKey);
    final high = TaskRules.priorityOf(t.priority) == 'high' && !done;
    final target = done ? TaskStage.todo : TaskRules.next(stage);
    final canMove = !readOnly && !busy && onStage != null && target != null;
    final due = shortDue(l, t.dueDate, today, lang);
    final metaParts = [
      blocked ? l.tasksBlocked : TaskLabels.stage(l, stage),
      if (t.clientName.isNotEmpty) t.clientName,
      if (t.caseTitle.isNotEmpty && t.caseTitle != t.clientName) t.caseTitle,
      if (t.checklist.isNotEmpty) l.tasksChecklistCount(t.checkedCount, t.checklist.length),
    ];
    final meta = metaParts.join(' · ');
    // Tor ekran yoki katta matn: muddat o'ng ustunda emas, izoh qatorida (nom so'z o'rtasidan bo'linmasin).
    final stacked = MediaQuery.sizeOf(context).width < 360 || MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final dueColor = done
        ? cs.onSurfaceVariant
        : (overdue ? cs.error : (t.dueDate == todayKey ? cs.primary : cs.onSurfaceVariant));
    final ringLabel = done ? l.tasksStageTodo : (target == null ? '' : TaskLabels.nextAction(l, target));
    return Semantics(
      customSemanticsActions: {CustomSemanticsAction(label: l.tasksMore): ?onMenu},
      child: InkWell(
        key: ValueKey('task-row-${t.id}'),
        onTap: onOpen,
        onLongPress: onMenu == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onMenu!();
              },
        child: Padding(
          padding: EdgeInsetsDirectional.only(start: stacked ? 2 : 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KeyedSubtree(
                key: ringKey,
                child: Semantics(
                  button: true,
                  label: ringLabel,
                  child: InkResponse(
                    key: ValueKey('task-ring-${t.id}'),
                    radius: 24,
                    onTap: canMove
                        ? () {
                            HapticFeedback.selectionClick();
                            onStage!(target);
                          }
                        : null,
                    child: SizedBox(
                      width: stacked ? 40 : 48,
                      height: 52,
                      child: Center(
                        child: busy
                            ? SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
                              )
                            : TaskStageRing(stage: stage, blocked: blocked),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  padding: EdgeInsetsDirectional.fromSTEB(stacked ? 2 : 4, 13, stacked ? 8 : 14, 13),
                  decoration: BoxDecoration(
                    border: divider
                        ? Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7), width: 0.6))
                        : null,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Uzun so'z sig'masa shrift biroz kichrayadi — so'z o'rtasidan bo'linmaydi.
                            FitText(
                              t.title,
                              minScale: 0.5,
                              style: theme.textTheme.titleSmall!.copyWith(
                                fontWeight: FontWeight.w600,
                                height: 1.3,
                                color: done ? cs.onSurfaceVariant : cs.onSurface,
                                decoration: done ? TextDecoration.lineThrough : null,
                                decorationColor: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 3),
                            if (stacked)
                            // Tor ekran / katta matn: har bo'lak alohida qatorda (so'z bo'linmaydi).
                            ...[
                              if (due.isNotEmpty)
                                FitText(
                                  due,
                                  minScale: 0.6,
                                  style: theme.textTheme.bodySmall!.copyWith(
                                    color: dueColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              for (final part in metaParts)
                                FitText(
                                  part,
                                  minScale: 0.6,
                                  style: theme.textTheme.bodySmall!.copyWith(
                                    color: blocked && !done ? cs.error : cs.onSurfaceVariant,
                                    height: 1.35,
                                  ),
                                ),
                            ] else
                              Text.rich(
                                TextSpan(
                                  children: [
                                    if (high)
                                      WidgetSpan(
                                        alignment: PlaceholderAlignment.middle,
                                        child: Padding(
                                          padding: const EdgeInsetsDirectional.only(end: 4),
                                          child: Icon(
                                            AppIcons.flag,
                                            key: const ValueKey('task-row-high'),
                                            size: 14,
                                            color: cs.primary,
                                            semanticLabel: TaskLabels.priorityTag(l, t.priority),
                                          ),
                                        ),
                                      ),
                                    if (stacked && due.isNotEmpty)
                                      TextSpan(
                                        text: '$due · ',
                                        style: TextStyle(color: dueColor, fontWeight: FontWeight.w600),
                                      ),
                                    TextSpan(text: meta),
                                  ],
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: blocked && !done ? cs.error : cs.onSurfaceVariant,
                                  height: 1.35,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (due.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Text(
                          due,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: done
                                ? cs.onSurfaceVariant
                                : (overdue ? cs.error : (t.dueDate == todayKey ? cs.primary : cs.onSurfaceVariant)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bosqich doirasi. Bosqich almashganda yangisi yengil "otilib" chiqadi ("Harakatni kamaytirish"da
/// darhol).
class TaskStageRing extends StatelessWidget {
  const TaskStageRing({super.key, required this.stage, this.blocked = false, this.size = 24});

  final TaskStage stage;
  final bool blocked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ring = switch (stage) {
      TaskStage.done => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary),
        child: Icon(AppIcons.check, size: size * 0.62, color: cs.onPrimary),
      ),
      TaskStage.todo => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: blocked ? cs.error : cs.outline, width: 2),
        ),
        child: blocked ? Icon(AppIcons.pause, size: size * 0.55, color: cs.error) : null,
      ),
      TaskStage.doing => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _HalfRingPainter(cs.primary)),
      ),
      TaskStage.review => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: cs.primary, width: 2),
        ),
        child: Icon(AppIcons.visibility, size: size * 0.58, color: cs.primary),
      ),
    };
    return AnimatedSwitcher(
      duration: motionDurationOf(context, const Duration(milliseconds: 260)),
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
      child: KeyedSubtree(key: ValueKey('${stage.name}-$blocked'), child: ring),
    );
  }
}

/// "Jarayonda": yarim to'lgan doira (o'ng yarmi to'q ko'k) va ingichka to'liq chegara.
class _HalfRingPainter extends CustomPainter {
  _HalfRingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 1;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawArc(Rect.fromCircle(center: c, radius: r - 3.5), -1.5708, 3.14159, true, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HalfRingPainter old) => old.color != color;
}
