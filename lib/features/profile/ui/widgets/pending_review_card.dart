import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/review_target.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/avatar_view.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/star_rating.dart';

/// Baholanmagan ish kartasi: mutaxassis, xizmat va sana; pastda bo'sh
/// yulduzlar (bosilgan yulduz bilan baholash oynasi ochiladi) va
/// "Baholash" tugmasi.
class PendingReviewCard extends StatelessWidget {
  const PendingReviewCard({super.key, required this.target, required this.onRate});

  final ReviewTarget target;

  /// Tanlangan yulduzlar soni bilan (tugmadan — 5).
  final ValueChanged<int> onRate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = target;
    final name = t.lawyerDisplayName;
    final meta = [serverText(context, t.service), formatDate(t.completedAt)].where((x) => x.isNotEmpty).join(' · ');
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AvatarView(url: '', name: name, radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name.isEmpty ? '—' : name, style: theme.textTheme.titleSmall),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(meta, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: StarRating(value: 0, size: 26, onChanged: onRate),
                  ),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  backgroundColor: cs.primary.withValues(alpha: 0.1),
                  foregroundColor: cs.primary,
                ),
                onPressed: () => onRate(5),
                child: Text(l.profileReviewsRate),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
