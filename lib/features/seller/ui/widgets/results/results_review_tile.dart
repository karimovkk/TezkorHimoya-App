import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';

/// "Natijalarim" → Reyting: mijoz sharhi ("Mijozlar sizni qanday ko'radi"
/// sahifasidagi sharh bilan bir xil manba — ommaviy profil `reviews[]`):
/// yulduzlar, muallif (bo'lmasa — "Mijoz"), sana va matn; sotuvchi javobi
/// bo'lsa ([PublicReview.reply]) — ostida "Sizning javobingiz" bloki (chapda
/// ingichka ko'k chiziq). Mijoz yozgan matn va javob o'girilmaydi. Faqat
/// o'qish (javob yozish yo'li backendda yo'q).
class ResultsReviewTile extends StatelessWidget {
  const ResultsReviewTile({super.key, required this.review});

  final PublicReview review;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = review;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final gold = AppColors.rating(cs);
    final v = r.rating.clamp(0, 5);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (r.rating > 0)
                Semantics(
                  label: v.toStringAsFixed(v % 1 == 0 ? 0 : 1),
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 1; i <= 5; i++)
                          Icon(
                            v >= i ? AppIcons.starFill : (v >= i - 0.5 ? AppIcons.starHalf : AppIcons.star),
                            size: 14,
                            color: v >= i - 0.5 ? gold : cs.outline,
                          ),
                      ],
                    ),
                  ),
                ),
              Text(
                r.author.isEmpty ? l.lawyersReviewAnonymous : r.author,
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (r.createdAt != null) Text(formatDate(r.createdAt), style: muted),
            ],
          ),
          if (r.comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(r.comment, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
          ],
          if (r.reply.isNotEmpty) ...[const SizedBox(height: 10), _Reply(text: r.reply)],
        ],
      ),
    );
  }
}

/// Sotuvchi javobi: och fon, chapda ingichka ko'k chiziq, "Sizning
/// javobingiz" va matn.
class _Reply extends StatelessWidget {
  const _Reply({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return MergeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(color: cs.primary, child: const SizedBox(width: 3)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l.sellerStatsReply,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
