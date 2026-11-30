import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';

/// Profildagi xizmat qatori (guruhlangan karta ichida): belgi, nom,
/// kategoriya va muddat, izoh. Butun qator bosiladi — xizmat sahifasi
/// ([onOpen]); sahifa ochilishini o'ngdagi "›" bildiradi.
class SellerServiceTile extends StatelessWidget {
  const SellerServiceTile({super.key, required this.service, required this.onOpen});

  final MarketService service;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final svc = service;
    final eta = deliveryLabel(l, svc.deliveryMinutes);
    final category = svc.categoryTitle.isEmpty ? '' : categoryLabel(l, svc.categoryTitle);
    final meta = [if (category.isNotEmpty) serverText(context, category), if (eta.isNotEmpty) eta].join(' · ');
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);

    return InkWell(
      onTap: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: AppIcons.document, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      serverText(context, svc.title),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    if (meta.isNotEmpty) ...[const SizedBox(height: 3), Text(meta, style: muted)],
                    if (svc.experienceNote.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        svc.experienceNote,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: muted?.copyWith(fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
