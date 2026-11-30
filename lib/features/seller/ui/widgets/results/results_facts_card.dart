import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_rating.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_results.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_breakdown_card.dart';

/// "Natijalarim" → Reyting → "Ko'rsatkichlar" (web `RatingBreakdown` va
/// `RatingCard` faktlari): ro'yxatdagi o'rin bali, yakunlangan buyurtmalar
/// ("12 / 15" — yopilganlardan), o'rtacha javob vaqti va tasdiqlangan
/// tajriba. Menyu guruhi uslubi: oq karta, fonsiz glif, nom (va izoh), o'ngda
/// qiymat — joy yetmasa nom ostida; raqamli plitka yoki "dashboard" emas.
/// Ostida — qachon hisoblangani va reyting qoidalari versiyasi. Backend
/// bermagan qiymat qatori chizilmaydi; ilova hech narsa hisoblamaydi.
class ResultsFactsCard extends StatelessWidget {
  const ResultsFactsCard({super.key, required this.rating});

  final OwnRating rating;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = rating;
    final rank = r.rankingScore;
    final response = r.responseSeconds;
    final years = r.experienceYears;
    String wait(num seconds) {
      final t = responseTimeOf(seconds);
      final m = t.minutes;
      return m != null ? l.sellerStatsMinutes(m) : l.sellerStatsHours(ResultsBreakdownCard.number(t.hours!, lang));
    }

    final rows = <Widget>[
      if (rank != null)
        _FactRow(
          icon: AppIcons.trophy,
          label: l.sellerStatsRanking,
          note: l.sellerStatsRankingNote,
          value: '${rank.round()}',
        ),
      _FactRow(
        icon: AppIcons.checksFill,
        label: l.sellerStatsCompleted,
        note: l.sellerStatsCompletedNote,
        value: l.sellerStatsCompletedValue(r.completedOrders, r.terminalOrders),
      ),
      if (response != null) _FactRow(icon: AppIcons.timer, label: l.sellerStatsResponse, value: wait(response)),
      _FactRow(
        icon: AppIcons.experience,
        label: l.sellerStatsExperience,
        value: years != null && years > 0
            ? l.sellerStatsYears(ResultsBreakdownCard.number(years, lang))
            : l.sellerStatsNoExperience,
        muted: years == null || years <= 0,
      ),
    ];
    // Faqat hisoblangan vaqt: qoidalar versiyasi — ichki atama (tekshiruv 2026-11-23).
    final at = r.calculatedAt;
    final foot = at == null ? '' : l.sellerStatsCalculatedAt(formatDateTime(at));
    final divider = Divider(height: 1, thickness: 1, indent: 68, color: cs.outlineVariant.withValues(alpha: 0.6));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, row) in rows.indexed) ...[if (i > 0) divider, row],
            ],
          ),
        ),
        if (foot.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: FitText(
              foot,
              minScale: 0.7,
              style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35),
            ),
          ),
      ],
    );
  }
}

/// Qator: glif, nom (va izoh), o'ngda qiymat — sig'masa qiymat nom ostida.
/// [muted] — qiymat kulrang (masalan, "Hali tasdiqlanmagan").
class _FactRow extends StatelessWidget {
  const _FactRow({required this.icon, required this.label, required this.value, this.note = '', this.muted = false});

  final IconData icon;
  final String label;
  final String value;
  final String note;
  final bool muted;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final labelStyle = theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w500, color: cs.onSurface);
    final noteStyle = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.3);
    final valueStyle = muted
        ? theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)
        : TextStyle(
            fontFamily: AppText.display,
            fontSize: 16,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          );
    // Qiymat bo'linmaydi (so'zlar orasida bo'linmas bo'shliq).
    final shown = value.replaceAll(' ', ' ');
    final labelCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FitText(label, style: labelStyle, minScale: 0.6),
        if (note.isNotEmpty) ...[const SizedBox(height: 2), FitText(note, style: noteStyle, minScale: 0.7)],
      ],
    );
    return Semantics(
      container: true,
      label: [label, value, if (note.isNotEmpty) note].join(', '),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            IconTile(icon: icon, size: 38),
            const SizedBox(width: 14),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  final p =
                      TextPainter(
                          textDirection: Directionality.of(context),
                          textScaler: MediaQuery.textScalerOf(context),
                          maxLines: 1,
                        )
                        ..text = TextSpan(text: shown, style: valueStyle)
                        ..layout();
                  final valueW = p.width;
                  p
                    ..maxLines = null
                    ..text = TextSpan(text: label, style: labelStyle)
                    ..layout();
                  final labelWord = p.minIntrinsicWidth;
                  p.dispose();
                  final side = valueW <= c.maxWidth * 0.5 && labelWord + _gap + valueW <= c.maxWidth;
                  final valueText = Text(shown, style: valueStyle, maxLines: 1, softWrap: false);
                  if (side) {
                    return Row(
                      children: [
                        Expanded(child: labelCol),
                        const SizedBox(width: _gap),
                        valueText,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      labelCol,
                      const SizedBox(height: 4),
                      FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: valueText),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
