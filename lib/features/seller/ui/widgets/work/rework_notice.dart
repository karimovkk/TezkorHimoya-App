import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';

/// Shikoyatdan keyin qayta ochilgan ish (`complaint.rework_required`) — ish
/// kartasida holat qatori ostida. Holat qatori o'zi "Ish qayta ochildi ·
/// N-marta" va qayta bajarish muddati sanog'ini ko'rsatadi; bu yerda —
/// nima bo'lgani, call-markaz izohi (o'zgartirilmaydi — operator matni) va
/// qaror vaqti (kulrang).
///
/// Web: `components/marketplace/order/ReworkNotice.tsx` (advokat ko'rinishi).
class ReworkNotice extends StatelessWidget {
  const ReworkNotice({super.key, required this.order});

  final SellerOrder order;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final r = order.rework;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final footer = r.resolvedAt == null ? '' : l.sellerOrdersReworkDecided(formatDateTime(r.resolvedAt));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.sellerOrdersReworkText, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
        if (r.resolutionNote.isNotEmpty) ...[
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.sellerOrdersReworkNote,
                    style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  // Operator matni — yozuvi o'zgartirilmaydi.
                  Text(r.resolutionNote, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
                ],
              ),
            ),
          ),
        ],
        if (footer.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: TintedGlyph(icon: AppIcons.history, size: 18, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(footer, style: muted?.copyWith(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
