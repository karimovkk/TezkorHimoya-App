import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/inline_error.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_stats_section.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_summary_card.dart';

/// "Natijalarim" → Reyting: bo'lim boshi — glif va nom, katta baho ("4,8";
/// baholanmagan — "Yangi"; o'qilmagan — kulrang "—" va "Qayta urinish"), 5
/// oltin yulduz, baholar soni (backend bergan bo'lsa), mijoz baholari
/// taqsimoti (5…1 yulduz — oddiy chiziqlar, [distribution]) va bir qator
/// izoh: reytingni Tezkor Himoya hisoblaydi (ilova hech narsa hisoblamaydi).
/// Faqat o'qish.
class ResultsRatingCard extends StatelessWidget {
  const ResultsRatingCard({super.key, required this.rating, this.error, this.onRetry, this.distribution});

  final SellerStatsRating rating;

  /// Reyting o'qilmagani sababi ([SellerStatsRatingKind.unknown] da).
  final Object? error;
  final VoidCallback? onRetry;

  /// 5, 4, 3, 2, 1 yulduzli baholar soni (`ratingDistributionOf`); null yoki
  /// hammasi 0 — taqsimot chizilmaydi.
  final List<int>? distribution;

  static const starSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final r = rating;
    final value = switch (r.kind) {
      SellerStatsRatingKind.loading => null,
      SellerStatsRatingKind.rated => SellerStatsSection.ratingText(r.value, lang),
      SellerStatsRatingKind.unrated => l.sellerStatsRatingNew,
      SellerStatsRatingKind.unknown => '—',
    };
    final a11y = switch (r.kind) {
      SellerStatsRatingKind.loading => l.sellerStatsRating,
      SellerStatsRatingKind.rated => l.sellerStatsRatingA11y(value!, r.reviews),
      SellerStatsRatingKind.unrated => l.sellerStatsRatingNewA11y,
      SellerStatsRatingKind.unknown => l.sellerStatsRatingUnknownA11y,
    };
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant);
    final big = ResultsSummaryCard.valueStyle(context);
    final note = r.kind == SellerStatsRatingKind.rated ? l.sellerStatsPageRatingNote : l.sellerStatsPageRatingNewNote;
    final retry = onRetry;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: a11y,
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ResultsSummaryCard.head(context, SellerStatsSection.ratingImage, l.sellerStatsRating),
                  const SizedBox(height: 8),
                  if (value == null)
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Skeleton(width: 72, height: 30, radius: 8),
                    )
                  else
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        value,
                        maxLines: 1,
                        softWrap: false,
                        style: r.kind == SellerStatsRatingKind.unknown ? big.copyWith(color: cs.onSurfaceVariant) : big,
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (value == null)
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Skeleton(width: starSize * 5 + 16, height: 14, radius: 6),
                    )
                  else
                    _Stars(stars: r.stars),
                  if (r.kind == SellerStatsRatingKind.rated && r.reviews > 0) ...[
                    const SizedBox(height: 6),
                    Text(l.lawyersCardReviews(r.reviews), style: muted.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ),
          ),
          if (value != null && (distribution?.any((n) => n > 0) ?? false)) ...[
            const SizedBox(height: 14),
            _Distribution(counts: distribution!),
          ],
          if (r.kind == SellerStatsRatingKind.unknown && retry != null) ...[
            const SizedBox(height: 10),
            InlineError(error: error, onRetry: retry),
          ] else if (value != null) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: TintedGlyph(icon: AppIcons.info, size: 16, color: cs.onSurfaceVariant),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(note, style: muted)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 5 yulduz: to'ldirilgani va yarimtasi — oltin, qolgani — kulrang chiziq.
class _Stars extends StatelessWidget {
  const _Stars({required this.stars});

  final double stars;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final gold = AppColors.rating(cs);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++) ...[
          if (i > 1) const SizedBox(width: 4),
          Icon(
            stars >= i ? AppIcons.starFill : (stars >= i - 0.5 ? AppIcons.starHalf : AppIcons.star),
            size: ResultsRatingCard.starSize,
            color: stars >= i - 0.5 ? gold : cs.outline,
          ),
        ],
      ],
    );
  }
}

/// Mijoz baholari taqsimoti: har qatorda "5 ★", oddiy chiziq (eng ko'p
/// baholi qator — to'liq) va soni. Chiziq — bitta ko'k, fon — och kulrang;
/// raqamlar teng enli. Ekran o'quvchi har qatorni "5 yulduz: 12 ta baho"
/// deb o'qiydi.
class _Distribution extends StatelessWidget {
  const _Distribution({required this.counts});

  /// 5 → 1 tartibida.
  final List<int> counts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final gold = AppColors.rating(cs);
    final max = counts.fold(1, (a, b) => b > a ? b : a);
    final digits = theme.textTheme.labelMedium!.copyWith(
      color: cs.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // Son ustuni eng katta son kengligida (hamma chiziq bir xil uzunlikda boshlanib tugaydi).
    final painter = TextPainter(
      text: TextSpan(text: '$max', style: digits),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final countWidth = painter.width;
    painter.dispose();
    return Column(
      children: [
        for (var i = 0; i < counts.length; i++)
          Semantics(
            container: true,
            label: l.sellerStatsStarsRowA11y(5 - i, counts[i]),
            excludeSemantics: true,
            child: Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
              child: Row(
                children: [
                  Text('${5 - i}', style: digits),
                  const SizedBox(width: 3),
                  Icon(AppIcons.starFill, size: 13, color: gold),
                  const SizedBox(width: 10),
                  Expanded(child: ResultsBar(value: counts[i] / max)),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: countWidth + 1,
                    child: Text('${counts[i]}', style: digits, textAlign: TextAlign.end, maxLines: 1, softWrap: false),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
