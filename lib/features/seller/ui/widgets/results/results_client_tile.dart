import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';

import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_results.dart';

/// "Natijalarim" → Mijozlar: bitta mijoz qatori — bosh harfli avatar (ism
/// bo'lmasa — kulrang odam belgisi), ism backend bergan ko'rinishda (yo'q
/// bo'lsa — "Mijoz"), "N ta buyurtma · So'nggisi: sana", server ochgan
/// bo'lsa — yashirilgan telefon (`maskUzPhone`) va "›". Bosilsa — mijozning
/// eng yangi buyurtmasi ([onTap]). Butun karta bosiladi (≥ 48 pt).
class ResultsClientTile extends StatelessWidget {
  const ResultsClientTile({super.key, required this.client, required this.onTap});

  final SellerResultClient client;
  final VoidCallback onTap;

  static const avatar = 44.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final c = client;
    final name = personName(c.name);
    final shown = name.isEmpty ? l.sellerStatsPageClientNoName : name;
    final date = formatDate(c.lastAt);
    final count = l.sellerStatsPageClientOrders(c.orders);
    // Nuqta oldingi bo'lakka yopishadi — tor joyda yolg'iz "·" qolmaydi.
    final meta = date.isEmpty ? count : '$count · ${l.sellerStatsPageClientLast(date)}';
    final phone = c.phone.isEmpty ? '' : maskUzPhone(c.phone);
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant);
    return Semantics(
      button: true,
      label: [shown, meta, if (phone.isNotEmpty) phone].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12),
        child: Row(
          children: [
            if (name.isEmpty)
              Container(
                width: avatar,
                height: avatar,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.1)),
                child: Icon(AppIcons.person, size: 22, color: cs.primary),
              )
            else
              PersonAvatar(name: name, size: avatar),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LineFitText(shown, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(meta, style: muted),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        phone,
                        maxLines: 1,
                        softWrap: false,
                        style: muted.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
