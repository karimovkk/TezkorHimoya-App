import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/seller_rating.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyer_detail_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/rating_stars.dart';

/// Reyting qanday hisoblangani (karta): ball va baholar soni (yoki
/// "baholanmagan"), ro'yxatdagi o'rin bali (halqa). "Batafsil" — omillar
/// (0..100, chiziqlar to'lib boradi), yakunlangan buyurtmalar, javob vaqti,
/// tasdiqlangan tajriba. Xato bo'lsa bo'lim ko'rsatilmaydi.
class RatingBreakdownSection extends ConsumerStatefulWidget {
  const RatingBreakdownSection({super.key, required this.sellerUserId, this.padding = EdgeInsets.zero});

  final String sellerUserId;

  /// Bo'lim ko'rinsagina qo'llanadigan tashqi oraliq.
  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<RatingBreakdownSection> createState() => _RatingBreakdownSectionState();
}

class _RatingBreakdownSectionState extends ConsumerState<RatingBreakdownSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = ref.watch(lawyerRatingProvider(widget.sellerUserId)).value;
    if (r == null) return const SizedBox.shrink();
    final lang = Localizations.localeOf(context).languageCode;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);

    String wait(num sec) {
      final m = (sec / 60).round();
      if (m < 60) return l.lawyersRatingMinutes(m < 1 ? 1 : m);
      final hours = ((m / 60) * 10).round() / 10;
      final text = hours == hours.roundToDouble() ? '${hours.round()}' : formatRating(hours, lang);
      return l.lawyersRatingHours(text);
    }

    final facts = <(String, String)>[
      (l.lawyersRatingCompleted, '${r.completed.round()} / ${r.terminal.round()}'),
      if (r.responseSeconds != null) (l.lawyersRatingResponse, wait(r.responseSeconds!)),
      (
        l.lawyersRatingExperience,
        (r.experienceYears ?? 0) > 0 ? l.lawyersRatingYears(r.experienceYears!.round()) : l.lawyersRatingNoExperience,
      ),
    ];

    return Padding(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: l.lawyersRatingTitle),
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _Summary(rating: r),
                      ),
                    ),
                    if (r.rankingScore != null) ...[
                      const SizedBox(width: 12),
                      _ScoreRing(score: r.rankingScore!, label: l.lawyersRatingRanking),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Text(l.lawyersRatingLead, style: muted),
                MotionSize(
                  duration: const Duration(milliseconds: 260),
                  child: !_open
                      ? const SizedBox(width: double.infinity)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 14),
                            for (final c in r.components)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: _FactorBar(label: ratingFactorLabel(l, c.key), score: c.score),
                              ),
                            const SizedBox(height: 8),
                            Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
                            const SizedBox(height: 6),
                            for (final (label, value) in facts)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        label,
                                        style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      value,
                                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              ),
                            if (r.calculatedAt != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                l.lawyersRatingCalculatedAt(formatDateTime(r.calculatedAt)),
                                style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                              ),
                            ],
                          ],
                        ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                    onPressed: () => setState(() => _open = !_open),
                    icon: AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: motionOf(context),
                      child: const Icon(AppIcons.expand, size: 18),
                    ),
                    label: Text(_open ? l.lawyersReadLess : l.lawyersCardDetails),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ball va yulduzlar yoki "baholanmagan" matni.
class _Summary extends StatelessWidget {
  const _Summary({required this.rating});

  final SellerRating rating;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = rating;
    if (r.rated && r.publicRating != null) {
      return Row(
        children: [
          Text(
            formatRating(r.publicRating!, lang),
            style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, height: 1),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RatingStars(rating: r.publicRating!, size: 16),
                const SizedBox(height: 4),
                Text(
                  l.lawyersRatingReviews(r.reviews.round()),
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          r.unratedText.isNotEmpty ? serverText(context, r.unratedText) : l.lawyersCardNewSeller,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(l.lawyersRatingUnratedWhy, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );
  }
}

/// Ro'yxatdagi o'rin bali: to'lib boradigan halqa ichida son.
class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.score, required this.label});

  final num score;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return SizedBox(
      width: 84,
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (score / 100).clamp(0, 1).toDouble()),
            duration: motionOf(context, const Duration(milliseconds: 700)),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => SizedBox.square(
              dimension: 52,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: v,
                    strokeWidth: 5,
                    strokeCap: StrokeCap.round,
                    backgroundColor: cs.primary.withValues(alpha: 0.12),
                  ),
                  Center(
                    child: Text(
                      '${score.round()}',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant, height: 1.2),
          ),
        ],
      ),
    );
  }
}

/// Bitta omil: nomi, to'lib boradigan chiziq va ball.
class _FactorBar extends StatelessWidget {
  const _FactorBar({required this.label, required this.score});

  final String label;
  final num score;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(label, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurface)),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 110,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (score / 100).clamp(0, 1).toDouble()),
            duration: motionOf(context, const Duration(milliseconds: 600)),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: cs.primary.withValues(alpha: 0.12),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '${score.round()}',
            textAlign: TextAlign.end,
            style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
