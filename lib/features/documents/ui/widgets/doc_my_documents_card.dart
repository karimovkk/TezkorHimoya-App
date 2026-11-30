import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Katalog boshidagi "Yuridik hujjatlarim" kartasi (2026-11-18 gacha "Mening
/// hujjatlarim"): so'rovlar holati va tayyor fayllar ro'yxatiga o'tish.
class DocMyDocumentsCard extends StatelessWidget {
  const DocMyDocumentsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      // Ro'yxatdan kelingan bo'lsa — unga qaytadi (katalog ↔ ro'yxat stekni o'stirmasin).
      onTap: () => openRoute(context, Routes.documentRequests),
      child: Row(
        children: [
          const IconTile(icon: AppIcons.folder, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // To'liq o'raladi — "…" bilan kesilmaydi; eng uzun so'z sig'masa shrift
                // kichrayadi (tor ekran, katta matn — so'z bo'linmaydi).
                FitText(l.documentsMyDocuments, minScale: 0.6, style: theme.textTheme.titleSmall!),
                const SizedBox(height: 2),
                FitText(
                  l.documentsMyDocumentsSub,
                  minScale: 0.6,
                  style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}
