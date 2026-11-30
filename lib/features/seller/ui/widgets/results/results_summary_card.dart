import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/sparkline.dart';

/// "Natijalarim" sahifasidagi bo'lim boshi (Mijozlar va Buyurtmalar): bosh
/// sahifadagi kartaning kattasi — fonsiz ko'k glif va nom, katta son (Onest),
/// bir qator izoh ("So'nggi 8 haftada …") va o'sha 8 haftalik chiziq
/// kattaroq ([Sparkline], ostida "8 hafta oldin" · "Shu hafta"). Faqat
/// o'qish, animatsiya yo'q (chiziq bir marta chiziladi).
class ResultsSummaryCard extends StatelessWidget {
  const ResultsSummaryCard({
    super.key,
    required this.image,
    required this.label,
    required this.value,
    required this.note,
    required this.series,
  });

  /// Glif (bosh sahifa kartasidagi rasm).
  final String image;
  final String label;

  /// Katta son ("24", "500+").
  final String value;

  /// Son ostidagi bir qator izoh.
  final String note;

  /// [sellerStatsWeeks] ta nuqta, eskisidan yangisiga.
  final List<int> series;

  static const glyph = 26.0;
  static const lineHeight = 76.0;

  /// Katta son uslubi (Reyting kartasi bilan bir xil).
  static TextStyle valueStyle(BuildContext context) => TextStyle(
    fontFamily: AppText.display,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.5,
    color: Theme.of(context).colorScheme.onSurface,
  );

  /// Glif va nom qatori (Reyting kartasi bilan umumiy).
  static Widget head(BuildContext context, String image, String label) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      children: [
        Image.asset(
          image,
          width: glyph * 1.25,
          height: glyph,
          alignment: AlignmentDirectional.centerStart,
          color: cs.primary,
          colorBlendMode: BlendMode.srcIn,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FitText(
            label,
            style: theme.textTheme.titleSmall!.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
            minScale: 0.7,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant);
    final axis = theme.textTheme.labelSmall!.copyWith(color: cs.onSurfaceVariant);
    return Semantics(
      container: true,
      label: '$label: $value. $note',
      child: ExcludeSemantics(
        child: AppCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              head(context, image, label),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(value, maxLines: 1, softWrap: false, style: valueStyle(context)),
              ),
              const SizedBox(height: 2),
              Text(note, style: muted),
              const SizedBox(height: 14),
              SizedBox(
                height: lineHeight,
                child: Sparkline(values: series, strokeWidth: 2.5, dotRadius: 4),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(l.sellerStatsPageWeeksAgo, style: axis)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(l.sellerStatsPageThisWeek, style: axis, textAlign: TextAlign.end),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
