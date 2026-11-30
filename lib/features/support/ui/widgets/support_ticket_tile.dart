import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_meta.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_text.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_labels.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_unread_badge.dart';

/// Ro'yxatdagi murojaat kartasi: mavzu belgisi, nom, mavzu · raqam · vaqt,
/// oxirgi xabar, holat (va "Shoshilinch"). O'qilmagan xabar bo'lsa — soni.
class SupportTicketTile extends StatelessWidget {
  const SupportTicketTile({super.key, required this.ticket, required this.onTap, this.meta});

  final SupportTicket ticket;
  final VoidCallback onTap;

  /// Server kategoriyalari (noma'lum kalitning yorlig'i uchun).
  final SupportMeta? meta;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = ticket;
    final closed = t.isClosed;
    // Ikkalasida ham telefon raqamlari yashirilgan.
    final title = supportTicketTitle(t, l.supportUntitled);
    final preview = supportLastPreview(t, title);
    final when = t.lastMessageAt ?? t.updatedAt ?? t.createdAt;
    // Mavzu, raqam va vaqt — alohida bo'laklar: sig'masa keyingi qatorga o'tadi ("…" va yolg'iz "·" yo'q).
    final line = [
      supportCategoryLabel(l, t.category, meta: meta),
      t.workId,
      formatShort(when),
    ].where((s) => s.isNotEmpty).toList();
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: supportCategoryIcon(t.category), size: 42, color: closed ? cs.onSurfaceVariant : null),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      // Nom "…" bilan kesilmaydi (to'liq o'raladi).
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (t.unreadCount > 0)
                      SupportUnreadBadge(count: t.unreadCount)
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                      ),
                  ],
                ),
                if (line.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Wrap(spacing: 10, runSpacing: 2, children: [for (final part in line) Text(part, style: muted)]),
                ],
                if (preview.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    preview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: t.unreadCount > 0 ? cs.onSurface : cs.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusChip(
                      wrap: true,
                      label: supportStatusLabel(l, t.status),
                      tone: supportStatusTone(t.status),
                      icon: supportStatusIcon(t.status),
                    ),
                    if (t.isUrgent && !closed)
                      StatusChip(label: l.supportUrgent, tone: AppTone.danger, icon: AppIcons.bolt, wrap: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
