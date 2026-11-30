import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_review.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/review_tile.dart';

/// Xizmat sahifasidagi "Batafsil ›" (sharhlar bo'limi) — pastdan chiqadigan
/// oyna: mutaxassis bahosi va BARCHA sharhlari (profil javobidagi
/// `reviews[]` — qo'shimcha so'rovsiz). Balandligi mazmuniga qarab, ko'pi
/// bilan ekranning 90 %; uzun ro'yxat ichida suriladi.
class ServiceReviewsSheet extends StatelessWidget {
  const ServiceReviewsSheet({super.key, required this.seller, required this.reviews});

  final MarketSeller seller;
  final List<MarketReview> reviews;

  static Future<void> show(BuildContext context, {required MarketSeller seller, required List<MarketReview> reviews}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        // Sahifa foni — oq sharh kartalari ajralib tursin.
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        builder: (context) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
          child: ServiceReviewsSheet(seller: seller, reviews: reviews),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant);
    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Semantics(
          header: true,
          child: Text(
            l.lawyersServiceReviewsTitle,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
          ),
        ),
        const SizedBox(height: 4),
        MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (seller.rated) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(AppIcons.starFill, size: 16, color: ratingColor(cs)),
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  seller.rated
                      ? '${formatRating(seller.rating, lang)} · ${l.lawyersCardReviews(seller.reviewsCount.round())}'
                      : l.lawyersCardNewSeller,
                  style: muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < reviews.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          ReviewTile(review: reviews[i]),
        ],
      ],
    );
  }
}
