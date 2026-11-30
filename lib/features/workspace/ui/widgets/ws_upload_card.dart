import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_policy.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/upload_queue.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_button_pair.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_labels.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_name_text.dart';

/// Yuklash navbati kartasi (ro'yxat tepasida):
/// - yuklanayotganda: "Yuklanmoqda · 2 / 5", fayl nomi, foiz chizig'i va "To'xtatish";
/// - tugab, xato bo'lsa: "2 ta fayl yuklanmadi", har birining nomi va sababi
///   (413 — xotira to'ldi, turi, hajmi, internet), "Qayta urinish" (qayta
///   yuborsa bo'ladiganlar bo'lsa) va "Yopish".
/// Hammasi yuklansa karta yo'qoladi (sahifa qisqa xabar ko'rsatadi).
class WsUploadCard extends StatelessWidget {
  const WsUploadCard({
    super.key,
    required this.state,
    required this.policy,
    required this.onStop,
    required this.onRetry,
    required this.onDismiss,
  });

  final UploadQueueState state;
  final WorkspacePolicy policy;
  final VoidCallback onStop;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    if (state.running) return _running(context);
    final failed = state.failedTasks;
    if (failed.isEmpty) return const SizedBox.shrink();
    return _failed(context, failed);
  }

  Widget _running(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sendable = state.tasks.where((t) => t.problem == null).toList();
    final finished = sendable.where((t) => t.status == UploadStatus.done || t.failed).length;
    final current = state.current;
    final progress = current?.progress ?? 0;
    return AppCard(
      key: const ValueKey('ws-upload-running'),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: AppIcons.upload, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.workspaceUploading(
                        (finished + 1).clamp(1, sendable.isEmpty ? 1 : sendable.length),
                        sendable.isEmpty ? 1 : sendable.length,
                      ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (current != null) ...[
                      const SizedBox(height: 2),
                      WsNameText(
                        current.file.name,
                        style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            value: '${(progress * 100).round()}%',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.14)),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: progress.clamp(0.0, 1.0),
                      heightFactor: 1,
                      child: DecoratedBox(decoration: BoxDecoration(color: cs.primary)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              key: const ValueKey('ws-upload-stop'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onStop,
              child: Text(l.workspaceUploadStop),
            ),
          ),
        ],
      ),
    );
  }

  Widget _failed(BuildContext context, List<UploadTask> failed) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    String err(Object? e) => errorText(context, e);
    return AppCard(
      key: const ValueKey('ws-upload-failed'),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(icon: AppIcons.warning, size: 36, color: cs.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l.workspaceUploadFailed(failed.length),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final t in failed)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WsNameText(t.file.name, style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600)),
                  Text(
                    WsLabels.uploadProblem(l, t, policy, err),
                    style: theme.textTheme.bodySmall?.copyWith(color: t.stopped ? cs.onSurfaceVariant : cs.error),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          if (state.anyRetryable)
            WsButtonPair(
              first: WideButton(
                key: const ValueKey('ws-upload-dismiss'),
                label: l.commonClose,
                kind: WideButtonKind.secondary,
                onPressed: onDismiss,
              ),
              second: WideButton(
                key: const ValueKey('ws-upload-retry'),
                label: l.commonRetry,
                icon: AppIcons.refresh,
                onPressed: onRetry,
              ),
            )
          else
            InlineAction(
              key: const ValueKey('ws-upload-dismiss'),
              label: l.commonClose,
              chevron: false,
              expand: true,
              onPressed: onDismiss,
            ),
        ],
      ),
    );
  }
}
