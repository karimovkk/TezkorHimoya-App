import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/my_review.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/avatar_view.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/star_rating.dart';

/// Qoldirilgan sharh kartasi: mutaxassis, sana, yulduzlar va izoh
/// (iqtibos ko'rinishida).
class MyReviewCard extends StatelessWidget {
  const MyReviewCard({super.key, required this.review});

  final MyReview review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final r = review;
    final name = r.lawyerDisplayName;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AvatarView(url: '', name: name, radius: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name.isEmpty ? '—' : name, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    StarRating(value: r.rating, size: 16),
                  ],
                ),
              ),
              if (r.createdAt != null)
                Text(
                  formatDate(r.createdAt),
                  style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
            ],
          ),
          if (r.comment.isNotEmpty) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(AppIcons.quote, size: 16, color: cs.primary.withValues(alpha: 0.7)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(r.comment, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4))),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
