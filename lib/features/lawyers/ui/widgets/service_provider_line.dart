import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_avatar.dart';

/// Xizmatni kim bajaradi (sahifa boshida, nom ostida):
///
/// - mutaxassis — avatar, "Mutaxassis", ismi, bahosi ("★ 4,9 · 27 ta baho"
///   yoki "Hali baholanmagan") va "›"; bosilsa — uning profili;
/// - [seller] yo'q — AI belgisi va "Tezkor Himoya eng mos mutaxassisni
///   tanlaydi" (bosilmaydi).
class ServiceProviderLine extends StatelessWidget {
  const ServiceProviderLine({super.key, this.seller, this.onTap});

  final MarketSeller? seller;
  final VoidCallback? onTap;

  /// Mutaxassis avatari (skelet ham shu o'lchamda).
  static const avatarSize = 44.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final s = seller;
    final tappable = s != null && onTap != null;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            // 44 pt: kichikroq doirada tasdiq muhri va onlayn nuqta bosh harflarni yopadi.
            if (s != null)
              SellerAvatar(name: s.name, size: avatarSize, verified: s.verified, online: s.onlineNow)
            else
              const IconTile(icon: AppIcons.aiFill, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.lawyersServiceSeller, style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
                  Text(
                    s == null ? l.lawyersServiceAutoSeller : personName(s.name),
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (s != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Row(
                        children: [
                          if (s.rated) ...[
                            Icon(AppIcons.starFill, size: 14, color: ratingColor(cs)),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${formatRating(s.rating, lang)} · ${l.lawyersCardReviews(s.reviewsCount.round())}',
                                style: muted,
                              ),
                            ),
                          ] else
                            Flexible(child: Text(l.lawyersCardNewSeller, style: muted)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (tappable) ...[
              const SizedBox(width: 8),
              Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
    if (!tappable) return MergeSemantics(child: content);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          key: const ValueKey('service-seller'),
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}
