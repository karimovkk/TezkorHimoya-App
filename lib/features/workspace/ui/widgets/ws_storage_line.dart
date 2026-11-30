import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_quota.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_labels.dart';

/// Xotira — bitta oddiy qator "Xotira: 245.3 MB / 1 GB" va ostida ingichka
/// chiziq (plitka emas). 90 % dan oshsa — ko'k "deyarli to'ldi", to'lsa —
/// qizil "to'ldi". Harakatsiz (kadr so'ralmaydi).
class WsStorageLine extends StatelessWidget {
  const WsStorageLine({super.key, required this.quota});

  final WorkspaceQuota quota;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final used = WsLabels.size(l, quota.usedBytes);
    final total = WsLabels.size(l, quota.totalBytes);
    final text = quota.full
        ? l.workspaceStorageFull(used, total)
        : (quota.almostFull ? l.workspaceStorageAlmost(used, total) : l.workspaceStorage(used, total));
    final color = quota.full ? cs.error : (quota.almostFull ? cs.primary : cs.onSurfaceVariant);
    final fill = quota.full ? cs.error : cs.primary;
    return Semantics(
      container: true,
      label: text,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: quota.full || quota.almostFull ? FontWeight.w600 : FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(color: cs.outlineVariant.withValues(alpha: 0.55)),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: quota.usedBytes > 0 ? quota.fraction.clamp(0.02, 1.0) : 0,
                    heightFactor: 1,
                    child: DecoratedBox(decoration: BoxDecoration(color: fill)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
