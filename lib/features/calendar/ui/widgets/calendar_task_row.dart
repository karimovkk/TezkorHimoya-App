import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/tasks/day_tasks.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Tanlangan kunning vazifalari (2026-11-25): bitta oq karta, har qatorda chapda doira (bir bosishda
/// "Bajarildi" / qayta ochish), nom (bajarilgani — ustidan chizilgan), ostida "Muhim" va ish nomi, o'ngda "›"
/// — "Vazifalarim"da shu vazifa ochiladi.
class CalendarTaskList extends StatelessWidget {
  const CalendarTaskList({
    super.key,
    required this.tasks,
    required this.busy,
    required this.onToggle,
    required this.onOpen,
  });

  final List<DayTask> tasks;
  final Set<String> busy;
  final ValueChanged<DayTask> onToggle;
  final ValueChanged<DayTask> onOpen;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, t) in tasks.indexed) ...[
            if (i > 0) Divider(height: 1, indent: 52, color: cs.outlineVariant.withValues(alpha: 0.6)),
            _Row(
              key: ValueKey('calendar-task-${t.id}'),
              task: t,
              busy: busy.contains(t.id),
              onToggle: () => onToggle(t),
              onOpen: () => onOpen(t),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.task, required this.busy, required this.onToggle, required this.onOpen});

  final DayTask task;
  final bool busy;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = task;
    final sub = [if (t.high && !t.done) l.tasksPriorityHigh, if (t.caseTitle.isNotEmpty) t.caseTitle];
    return InkWell(
      onTap: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Semantics(
              button: true,
              checked: t.done,
              label: t.done ? l.calendarTaskReopen : l.calendarTaskDone,
              excludeSemantics: true,
              child: InkResponse(
                key: ValueKey('calendar-task-toggle-${t.id}'),
                onTap: busy ? null : onToggle,
                radius: 24,
                child: SizedBox.square(
                  dimension: 52,
                  child: Center(
                    child: AnimatedContainer(
                      duration: motionDurationOf(context, const Duration(milliseconds: 200)),
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.done ? cs.primary : Colors.transparent,
                        border: Border.all(color: t.done ? cs.primary : cs.outline, width: 2),
                      ),
                      child: busy
                          ? const Padding(padding: EdgeInsets.all(4), child: CircularProgressIndicator(strokeWidth: 2))
                          : (t.done ? Icon(AppIcons.check, size: 15, color: cs.onPrimary) : null),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(
                      t.title,
                      minScale: 0.7,
                      style: theme.textTheme.titleSmall!.copyWith(
                        fontWeight: FontWeight.w600,
                        color: t.done ? cs.onSurfaceVariant : cs.onSurface,
                        decoration: t.done ? TextDecoration.lineThrough : null,
                        decorationColor: cs.onSurfaceVariant,
                      ),
                    ),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub.join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: t.high && !t.done ? cs.primary : cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
