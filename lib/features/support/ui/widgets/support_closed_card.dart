import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_ticket.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_text.dart';

/// Yozishma oxirida: "Suhbat yakunlandi", vaqti va operatorning yakuniy
/// xulosasi (bo'lmasa — shu haqda izoh).
class SupportClosedCard extends StatelessWidget {
  const SupportClosedCard({super.key, required this.ticket});

  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final resolved = ticket.status == 'resolved';
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Fonsiz, bir rangli belgi: hal qilingan — ko'k, aks holda kulrang.
              IconTile(
                icon: resolved ? AppIcons.successFill : AppIcons.checks,
                size: 38,
                color: resolved ? null : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.supportClosedTitle, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    if (ticket.closedAt != null) ...[
                      const SizedBox(height: 2),
                      Text(l.supportClosedAt(formatDateTime(ticket.closedAt)), style: muted),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (ticket.resolution.isNotEmpty) ...[
            Text(l.supportResolution, style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 4),
            Text(supportMaskPhones(ticket.resolution), style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
          ] else
            Text(l.supportNoResolution, style: muted),
        ],
      ),
    );
  }
}
