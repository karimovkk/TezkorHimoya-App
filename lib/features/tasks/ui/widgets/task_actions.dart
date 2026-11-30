import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_controller.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/task_form_screen.dart';
import 'package:tezkor_himoya_app/features/tasks/ui/widgets/task_labels.dart';

/// Qisqa xabar; [retry] bo'lsa — "Qayta urinish" tugmasi bilan.
void showTaskSnack(BuildContext context, String message, {VoidCallback? retry}) {
  final l = AppLocalizations.of(context);
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: retry == null ? null : SnackBarAction(label: l.commonRetry, onPressed: retry),
      ),
    );
}

/// Xato matni: 403 — "ruxsat yo'q" (faqat o'qish rejimi yoqiladi), internet
/// yo'q — telefon interneti haqida, qolgani — [fallback].
String _failText(AppLocalizations l, Object e, String fallback) {
  if (e is ApiError && e.isForbidden) return l.tasksForbidden;
  if (e is ApiError && e.isNetwork) return l.commonOffline;
  return fallback;
}

/// Holatni o'zgartiradi (darhol ko'rinadi). Xatoda vazifa avvalgi holatiga
/// qaytadi va "Qayta urinish" chiqadi; 403 — faqat o'qish (qayta urinishsiz).
/// [moved] — muvaffaqiyatda "«…» bosqichiga o'tkazildi" xabari.
Future<void> runTaskStatus(BuildContext context, WidgetRef ref, WorkTask t, String status, {bool moved = false}) async {
  // "Qayta urinish" sahifa yopilgandan keyin bosilishi mumkin.
  if (!context.mounted) return;
  final l = AppLocalizations.of(context);
  try {
    await ref.read(tasksProvider.notifier).setStatus(t.id, status);
    if (moved && context.mounted) {
      showTaskSnack(context, l.tasksMovedTo(TaskLabels.stage(l, TaskRules.stageOf(status))));
    }
  } catch (e) {
    if (!context.mounted) return;
    final forbidden = e is ApiError && e.isForbidden;
    showTaskSnack(
      context,
      _failText(l, e, l.tasksMoveFailed),
      retry: forbidden ? null : () => runTaskStatus(context, ref, t, status, moved: moved),
    );
  }
}

/// Nazorat bandini bir bosishda belgilaydi (xatoda qaytadi, "Qayta urinish").
Future<void> runTaskCheck(BuildContext context, WidgetRef ref, WorkTask t, int index) async {
  if (!context.mounted) return;
  final l = AppLocalizations.of(context);
  try {
    await ref.read(tasksProvider.notifier).toggleCheck(t.id, index);
  } catch (e) {
    if (!context.mounted) return;
    final forbidden = e is ApiError && e.isForbidden;
    showTaskSnack(
      context,
      _failText(l, e, l.tasksCheckFailed),
      retry: forbidden ? null : () => runTaskCheck(context, ref, t, index),
    );
  }
}

/// Qizil tasdiq oynasi; true — o'chirilsin.
Future<bool> confirmTaskDelete(BuildContext context, WorkTask t) async {
  final l = AppLocalizations.of(context);
  return await showActionSheet<bool>(
        context,
        builder: (sheet) => ActionSheet(
          icon: AppIcons.delete,
          title: l.tasksDeleteTitle,
          lead: l.tasksDeleteText(t.title),
          danger: true,
          confirmLabel: l.commonDelete,
          onConfirm: () => Navigator.of(sheet).pop(true),
          cancelLabel: l.commonBack,
          onCancel: () => Navigator.of(sheet).pop(false),
        ),
      ) ??
      false;
}

/// O'chiradi (ro'yxatdan darhol olinadi, xatoda qaytadi). Natija — o'chirildi.
Future<bool> runTaskDelete(BuildContext context, WidgetRef ref, WorkTask t) async {
  if (!context.mounted) return false;
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    await ref.read(tasksProvider.notifier).delete(t.id);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.tasksDeleted)));
    return true;
  } catch (e) {
    if (context.mounted) {
      final forbidden = e is ApiError && e.isForbidden;
      showTaskSnack(
        context,
        _failText(l, e, l.tasksDeleteFailed),
        retry: forbidden ? null : () => runTaskDelete(context, ref, t),
      );
    }
    return false;
  }
}

/// "⋮" amallari: oldingi bosqichga qaytarish, bloklash yoki davom ettirish,
/// tahrirlash, o'chirish (qizil). [onDeleted] — o'chirilgach (tafsilot
/// sahifasi yopiladi).
Future<void> showTaskMenu(BuildContext context, WidgetRef ref, WorkTask t, {VoidCallback? onDeleted}) async {
  final l = AppLocalizations.of(context);
  final stage = TaskRules.stageOf(t.status);
  final back = TaskRules.previous(stage);
  final blocked = TaskRules.blocked(t);
  final action = await showSelectSheet<String>(
    context,
    title: t.title,
    options: [
      if (back != null)
        SelectOption(value: 'back', label: l.tasksActionBack(TaskLabels.stage(l, back)), icon: AppIcons.back),
      if (stage != TaskStage.done)
        blocked
            ? SelectOption(value: 'unblock', label: l.tasksActionUnblock, icon: AppIcons.play)
            : SelectOption(
                value: 'block',
                label: l.tasksActionBlock,
                subtitle: l.tasksBlockedHint,
                icon: AppIcons.pauseCircle,
              ),
      SelectOption(value: 'edit', label: l.commonEdit, icon: AppIcons.edit),
      SelectOption(value: 'delete', label: l.commonDelete, icon: AppIcons.delete, destructive: true),
    ],
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case 'back':
      await runTaskStatus(context, ref, t, back!.code, moved: true);
    case 'block':
      await runTaskStatus(context, ref, t, 'blocked');
    case 'unblock':
      await runTaskStatus(context, ref, t, TaskStage.todo.code);
    case 'edit':
      final saved = await openTaskForm(context, task: t);
      if (saved != null && context.mounted) showSnack(context, l.tasksSaved);
    case 'delete':
      if (!await confirmTaskDelete(context, t) || !context.mounted) return;
      if (await runTaskDelete(context, ref, t)) onDeleted?.call();
  }
}
