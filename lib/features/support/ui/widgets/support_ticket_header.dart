import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_meta.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_text.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_thread.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_labels.dart';

/// Yozishma boshidagi karta: holat (va "Shoshilinch"), raqam, mavzu,
/// kategoriya va ochilgan vaqt. Operator hali ulanmagan bo'lsa — izoh.
class SupportTicketHeader extends StatelessWidget {
  const SupportTicketHeader({super.key, required this.thread, this.meta});

  final SupportThread thread;
  final SupportMeta? meta;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = thread.ticket;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final category = t.category.isEmpty ? '' : supportCategoryLabel(l, t.category, meta: meta);
    final opened = t.createdAt == null ? '' : l.supportOpened(formatDateTime(t.createdAt));
    final waiting = !t.isClosed && t.isWaiting && thread.operatorName.isEmpty;
    final (infoBg, infoFg) = AppTone.info.colors(cs);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Holat, "Shoshilinch" va raqam bitta oqimda — tor ekranda ham kapsula to'liq enni oladi.
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (t.status.isNotEmpty)
                StatusChip(
                  wrap: true,
                  label: supportStatusLabel(l, t.status),
                  tone: supportStatusTone(t.status),
                  icon: supportStatusIcon(t.status),
                ),
              if (t.isUrgent && !t.isClosed)
                StatusChip(label: l.supportUrgent, tone: AppTone.danger, icon: AppIcons.bolt, wrap: true),
              if (t.workId.isNotEmpty) Text(t.workId, style: muted?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            supportTicketTitle(t, l.supportUntitled),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
          ),
          if (category.isNotEmpty || opened.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (category.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(supportCategoryIcon(t.category), size: 16, color: cs.onSurfaceVariant),
                      const SizedBox(width: 5),
                      Flexible(child: Text(category, style: muted)),
                    ],
                  ),
                if (opened.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.calendar, size: 16, color: cs.onSurfaceVariant),
                      const SizedBox(width: 5),
                      Flexible(child: Text(opened, style: muted)),
                    ],
                  ),
              ],
            ),
          ],
          if (waiting) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(color: infoBg, borderRadius: BorderRadius.circular(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(AppIcons.hourglass, size: 18, color: infoFg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.supportWaitingNote,
                      style: theme.textTheme.bodySmall?.copyWith(color: infoFg, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
