import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_review.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/rating_stars.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/review_tile.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/reviews_empty_card.dart';

/// Xizmat sahifasining pastki bo'limi — "Mutaxassis bahosi va sharhlar ·
/// Batafsil ›": umumiy baho (raqam, yulduzlar, baholar soni) va ko'pi bilan
/// [maxShown] ta sharh. Sharhlar xizmatga emas, mutaxassisga bog'langan
/// (backendda xizmat bo'yicha sharh yo'q) — sarlavha shuni aytadi.
/// "Batafsil" — barcha sharhlar oynasi ([onMore]); sharhlar [maxShown] tadan
/// ko'p bo'lsagina ko'rinadi (aks holda hammasi shu yerda).
class ServiceReviewsSection extends StatelessWidget {
  const ServiceReviewsSection({super.key, required this.seller, required this.reviews, required this.onMore});

  final MarketSeller seller;
  final List<MarketReview> reviews;
  final VoidCallback onMore;

  static const maxShown = 3;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final shown = reviews.take(maxShown).toList();
    final summary = seller.rated
        ? AppCard(
            child: MergeSemantics(
              child: Row(
                children: [
                  Text(
                    formatRating(seller.rating, lang),
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RatingStars(rating: seller.rating),
                        const SizedBox(height: 4),
                        Text(l.lawyersCardReviews(seller.reviewsCount.round()), style: muted),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
        : shown.isEmpty
        ? null
        : AppCard(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.lawyersCardNewSeller, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(l.lawyersRatingUnratedWhy, style: muted),
                ],
              ),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l.lawyersServiceReviewsTitle,
          actionLabel: reviews.length > maxShown ? l.commonDetails : null,
          onAction: onMore,
          balanced: true,
          actionMinHeight: 48,
        ),
        if (summary != null) ...[summary, const SizedBox(height: 10)],
        if (shown.isEmpty)
          const ReviewsEmptyCard()
        else
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            ReviewTile(review: shown[i]),
          ],
      ],
    );
  }
}
