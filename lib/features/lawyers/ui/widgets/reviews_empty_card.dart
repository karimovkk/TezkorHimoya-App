import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';

/// Sharh hali yo'q (mutaxassis profili va xizmat sahifasi): jonli yulduz belgisi,
/// "Hali sharh yo'q" va izoh.
class ReviewsEmptyCard extends StatelessWidget {
  const ReviewsEmptyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      child: Row(
        children: [
          // 2026-11-19: ma'lumot yo'qligi sabab chiqadigan belgi jonli (`IconBadge`).
          const IconBadge(icon: AppIcons.star, size: 46),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.lawyersReviewsEmpty, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(l.lawyersReviewsEmptyText, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
