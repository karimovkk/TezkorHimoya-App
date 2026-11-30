import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/expandable_text.dart';

/// "Mutaxassis haqida": bio (uzun bo'lsa — ochiladigan), yo'nalish teglari,
/// hudud, tillar, tashkilot va advokatning oldingi tajribasi.
class SellerAboutSection extends StatelessWidget {
  const SellerAboutSection({super.key, required this.seller});

  final MarketSeller seller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final s = seller;
    final place = [
      if (s.region.isNotEmpty) regionLabel(l, s.region),
      if (s.district.isNotEmpty && s.district.toLowerCase() != 'demo') serverText(context, s.district),
    ].join(', ');
    final langs = {for (final x in s.languages) langLabel(l, x)}.join(' · ');
    final org = s.barAssociation.isNotEmpty ? s.barAssociation : s.organizationName;
    final tags = sellerTags(l, s).map((t) => serverText(context, t)).toSet().toList();
    final lines = <(IconData, String, String)>[
      if (place.isNotEmpty) (AppIcons.place, place, ''),
      if (langs.isNotEmpty) (AppIcons.translate, langs, ''),
      if (org.isNotEmpty) (AppIcons.organization, org, ''),
      if (s.sellerType == 'advokat' && s.priorYears > 0)
        (AppIcons.history, l.lawyersStatPrior, l.lawyersStatYears(s.priorYears.round())),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.lawyersAboutTitle),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (s.bio.isNotEmpty)
                ExpandableText(s.bio)
              else
                Text(
                  l.lawyersDetailNoBio,
                  style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, fontStyle: FontStyle.italic),
                ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in tags)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: dark ? 0.16 : 0.08),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          t,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: dark ? cs.onPrimaryContainer : cs.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (lines.isNotEmpty) ...[
                const SizedBox(height: 16),
                Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
                const SizedBox(height: 6),
                for (final (icon, text, value) in lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 19, color: cs.onSurfaceVariant),
                        const SizedBox(width: 12),
                        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
                        if (value.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Text(value, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
