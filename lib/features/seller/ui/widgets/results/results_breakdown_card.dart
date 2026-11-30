import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_rating.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_bar.dart';

/// "Natijalarim" → Reyting → "Reyting tarkibi" (web `RatingBreakdown`,
/// `mine`): reyting qanday yig'ilgani — backend bergan omillar ([OwnRating.components]
/// tartibida): nomi, ulushi ("ulushi 30%"), nimadan iboratligi va bali 0–100
/// — ostida oddiy chiziq (bitta ko'k; "yaxshi/yomon" ranglari yo'q). Yangi
/// advokatda — "Mijoz baholari" ulushi boshqa omillardan hisoblanishi haqida
/// izoh; oxirida jarimalar (asosli shikoyatlar, olib tashlangan ballar
/// bilan) yoki "Jarima yo'q". Hech narsa hisoblanmaydi,
/// faqat o'qish; omil bo'lmasa (backend bermagan) — karta chizilmaydi.
class ResultsBreakdownCard extends StatelessWidget {
  const ResultsBreakdownCard({super.key, required this.rating});

  final OwnRating rating;

  /// Chizishga arziydimi: omil, yangi advokat izohi yoki jarima bor.
  static bool hasContent(OwnRating r) =>
      r.components.isNotEmpty || (r.coldStart && !r.rated) || r.penalties != null || r.rulesText.isNotEmpty;

  /// Omil nomi (web `factor.*`; noma'lumi — "Boshqa omil").
  static String factorLabel(AppLocalizations l, String key) => switch (key) {
    'client_reviews' => l.sellerStatsFactorClientReviews,
    'completion_rate' => l.sellerStatsFactorCompletion,
    'acceptance_rate' => l.sellerStatsFactorAcceptance,
    'response_score' => l.sellerStatsFactorResponse,
    'verified_experience' => l.sellerStatsFactorExperience,
    'verified_achievements' => l.sellerStatsFactorAchievements,
    'sla' => l.sellerStatsFactorSla,
    'complaints' => l.sellerStatsFactorComplaints,
    'cancellations' => l.sellerStatsFactorCancellations,
    _ => l.sellerStatsFactorOther,
  };

  /// Omil nimadan iborat (web `hint.*`; '' — izohsiz).
  static String factorHint(AppLocalizations l, String key) => switch (key) {
    'client_reviews' => l.sellerStatsHintClientReviews,
    'completion_rate' => l.sellerStatsHintCompletion,
    'acceptance_rate' => l.sellerStatsHintAcceptance,
    'response_score' => l.sellerStatsHintResponse,
    'verified_experience' => l.sellerStatsHintExperience,
    'verified_achievements' => l.sellerStatsHintAchievements,
    _ => '',
  };

  /// Son ko'rinishi: butun bo'lsa — butun, aks holda o'ndan bir aniqlikda
  /// (o'zbek va rus tilida vergul bilan).
  static String number(num v, String lang) {
    final r = (v * 10).round() / 10;
    final s = r == r.roundToDouble() ? r.round().toString() : r.toStringAsFixed(1);
    return lang == 'en' ? s : s.replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = rating;
    final penalties = r.penalties;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final children = <Widget>[
      FitText(l.sellerStatsBreakdownLead, style: muted, minScale: 0.7),
      for (final f in r.components) ...[const SizedBox(height: 16), _FactorRow(factor: f, weight: r.weightOf(f.key))],
      if (r.coldStart && !r.rated) ...[const SizedBox(height: 16), _Note(text: l.sellerStatsColdStart)],
      // Server tushuntirishi (MD 2026-11-26 §7) — qanday kelgan bo'lsa, tanlangan yozuvda.
      if (r.rulesText.isNotEmpty) ...[const SizedBox(height: 16), _Note(text: serverText(context, r.rulesText))],
      if (penalties != null) ...[
        const SizedBox(height: 16),
        Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.6)),
        const SizedBox(height: 14),
        _Penalties(penalties: penalties),
      ],
    ];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// Bitta omil: nomi va o'ngda bali, ostida "ulushi N% · izoh", keyin chiziq.
class _FactorRow extends StatelessWidget {
  const _FactorRow({required this.factor, required this.weight});

  final RatingFactor factor;

  /// Ulush, foizda (null — backend bermagan, yozilmaydi).
  final num? weight;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Server nomi bo'lsa — u (MD 2026-11-26 §7), aks holda ilovaning o'zi.
    final label = factor.label.isNotEmpty
        ? serverText(context, factor.label)
        : ResultsBreakdownCard.factorLabel(l, factor.key);
    final hint = ResultsBreakdownCard.factorHint(l, factor.key);
    final w = weight;
    final note = [
      if (w != null) l.sellerStatsWeight('${ResultsBreakdownCard.number(w, lang)}%'),
      if (hint.isNotEmpty) hint,
    ].join(' · ');
    final score = factor.score.round();
    final has = factor.hasValue;
    return Semantics(
      container: true,
      label: [has ? l.sellerStatsFactorA11y(label, score) : label, note].where((s) => s.isNotEmpty).join('. '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FitText(
                  label,
                  minScale: 0.7,
                  style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                has ? '$score' : '—',
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 2),
            FitText(
              note,
              minScale: 0.7,
              style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.3),
            ),
          ],
          // Qiymat yo'q (baholanmagan) — chiziq ham yo'q.
          if (has) ...[const SizedBox(height: 8), ResultsBar(value: factor.score / 100)],
        ],
      ),
    );
  }
}

/// Jarimalar: "Jarima yo'q …" yoki asosli shikoyatlar soni, o'ngda olib
/// tashlangan ballar ("−6"; qizil emas — xato emas).
class _Penalties extends StatelessWidget {
  const _Penalties({required this.penalties});

  final RatingPenalties penalties;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = penalties;
    final title = Text(
      l.sellerStatsPenalties,
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    );
    if (p.clean) {
      return MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            const SizedBox(height: 2),
            FitText(
              l.sellerStatsNoPenalties,
              minScale: 0.7,
              style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      );
    }
    Widget row(String label, num points) {
      final value = ResultsBreakdownCard.number(points, lang);
      return Semantics(
        container: true,
        label: '$label. ${l.sellerStatsPenPointsA11y(value)}',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: FitText(label, minScale: 0.7, style: theme.textTheme.bodyMedium!)),
              const SizedBox(width: 12),
              Text(
                points == 0 ? value : '−$value',
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: title),
        row(l.sellerStatsPenComplaints(p.complaints), p.complaintPoints),
      ],
    );
  }
}

/// Bir qator izoh: kulrang "i" glifi va matn (reyting kartasidagi izoh kabi).
class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: TintedGlyph(icon: AppIcons.lightbulb, size: 16, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FitText(text, minScale: 0.7, style: theme.textTheme.bodySmall!.copyWith(color: muted, height: 1.35)),
        ),
      ],
    );
  }
}
