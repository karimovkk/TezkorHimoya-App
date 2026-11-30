import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_review.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/rating_stars.dart';

/// Mijoz sharhi (karta): muallif (bo'lmasa "Mijoz") va sana, yulduzlar,
/// iqtibos belgisi bilan izoh va mutaxassis javobi.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});

  final MarketReview review;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final r = review;
    final author = r.author.isNotEmpty ? r.author : l.lawyersReviewAnonymous;
    final letters = initials(author);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
                  ),
                  child: r.author.isNotEmpty && letters.isNotEmpty
                      ? Text(
                          letters,
                          // Doira o'lchami o'zgarmaydi — harflar ham katta matnda kattalashmaydi.
                          textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : Icon(AppIcons.person, size: 18, color: cs.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: 10),
              // Ism va sana chapda, yulduzlar o'ngda; sig'masa (tor ekran, katta
              // matn) yulduzlar ism ostiga tushadi — ism ham, sana ham kesilmaydi
              // (juda uzun so'z — masalan, otasining ismi — sig'masa shrift kichrayadi).
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FitText(author, minScale: 0.6, style: theme.textTheme.titleSmall!),
                        if (r.createdAt != null)
                          Text(
                            formatDate(r.createdAt),
                            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                      ],
                    ),
                    RatingStars(rating: r.rating, size: 15),
                  ],
                ),
              ),
            ],
          ),
          if (r.comment.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.quote, size: 18, color: cs.primary.withValues(alpha: 0.45)),
                const SizedBox(width: 8),
                Expanded(child: Text(r.comment, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45))),
              ],
            ),
          ],
          if (r.reply.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: BoxDecoration(
                color: dark ? cs.surfaceContainer : cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tor ekran va katta matnda nom o'raladi (qutidan chiqib ketmaydi).
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(AppIcons.reply, size: 15, color: cs.primary),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l.lawyersReviewSellerReply,
                          style: theme.textTheme.labelMedium?.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(r.reply, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurface, height: 1.4)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
