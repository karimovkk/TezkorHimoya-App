import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';

import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_offers.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_avatar.dart';

/// Shu xizmatni taklif qilayotgan mutaxassis (xizmat sahifasi, mutaxassis
/// tanlanmagan): avatar, ismi va bahosi, o'ngda "›". Bosilsa —
/// shu mutaxassisning xizmat sahifasi.
class ServiceOfferTile extends StatelessWidget {
  const ServiceOfferTile({super.key, required this.offer, required this.onTap});

  final ServiceOffer offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = offer.seller;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return Semantics(
      button: true,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            SellerAvatar(name: s.name, size: 44, verified: s.verified, online: s.onlineNow),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(personName(s.name), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  if (s.rated)
                    Row(
                      children: [
                        Icon(AppIcons.starFill, size: 14, color: ratingColor(cs)),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${formatRating(s.rating, lang)} · ${l.lawyersCardReviews(s.reviewsCount.round())}',
                            style: muted,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(l.lawyersCardNewSeller, style: muted),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(AppIcons.chevronRight, size: 20, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
