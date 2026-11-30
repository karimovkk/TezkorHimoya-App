import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/rating_stars.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_avatar.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/verified_badge.dart';

/// Profil boshi (karta): katta avatar (tasdiq muhri, onlayn nuqta), ism,
/// tur va hudud, reyting qatori, belgilar (tasdiqlangan, onlayn) va
/// 2×2 ko'rsatkich: tajriba ("7 yil"), yuritgan ishlari (`total_cases` —
/// mutaxassis amaliyotidagi ishlar, profilida o'zi kiritadi), ulardagi
/// muvaffaqiyat (`success_rate`) va Tezkor Himoya'da bajargan buyurtmalari
/// (`completed_orders`). GM (2026-11-23): "staj" emas — "tajriba"; "Ish"
/// nima ekani aniq yozilsin, buyurtmalar soni bilan zid ko'rinmasin.
///
/// Litsenziya raqami, ma'lumoti va tekshiruv holati KO'RSATILMAYDI —
/// faqat "Tasdiqlangan" belgisi.
class SellerHeader extends StatelessWidget {
  const SellerHeader({super.key, required this.seller});

  final MarketSeller seller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = seller;
    final place = [
      if (s.region.isNotEmpty) regionLabel(l, s.region),
      if (s.district.isNotEmpty && s.district.toLowerCase() != 'demo') serverText(context, s.district),
    ].join(', ');
    final stats = <(IconData, String, String)>[
      (
        AppIcons.work,
        s.experienceYears > 0 ? l.lawyersStatYears(s.experienceYears.round()) : '—',
        s.sellerType == 'advokat' ? l.lawyersStatAdvocacy : l.lawyersStatExperience,
      ),
      (AppIcons.gavel, s.totalCases > 0 ? '${s.totalCases.round()}' : '—', l.lawyersStatCases),
      (AppIcons.trendingUp, s.hasSuccess ? '${s.successRate.round()}%' : '—', l.lawyersStatSuccess),
      (AppIcons.success, '${s.completedOrders.round()}', l.lawyersStatCompleted),
    ];
    final muted = theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(
        children: [
          SellerAvatar(name: s.name, size: 92, verified: s.verified, online: s.onlineNow),
          const SizedBox(height: 14),
          Text(
            personName(s.name),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.2),
          ),
          const SizedBox(height: 4),
          Text(
            [sellerTypeLabel(l, s.sellerType), if (place.isNotEmpty) place].join(' · '),
            textAlign: TextAlign.center,
            style: muted,
          ),
          const SizedBox(height: 10),
          if (s.rated)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RatingStars(rating: s.rating, size: 17),
                const SizedBox(width: 8),
                Text(
                  formatRating(s.rating, lang),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 6),
                Flexible(child: Text('· ${l.lawyersCardReviews(s.reviewsCount.round())}', style: muted)),
              ],
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.star, size: 17, color: cs.onSurfaceVariant),
                const SizedBox(width: 6),
                Flexible(child: Text(l.lawyersCardNewSeller, style: muted)),
              ],
            ),
          if (s.verified || s.onlineNow) ...[
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                if (s.verified) VerifiedBadge(label: s.badgeLabel),
                if (s.onlineNow) StatusChip(label: l.lawyersOnlineNow, tone: AppTone.info, icon: AppIcons.dot),
              ],
            ),
          ],
          const SizedBox(height: 18),
          _StatsGrid(stats: stats),
        ],
      ),
    );
  }
}

/// Ko'rsatkichlar: 2×2 katak — belgi, qiymat (katta) va nomi (3 qatorgacha).
/// Tor ekranda yoki katta matnda nom so'z o'rtasidan bo'linmasin va "…"
/// bilan kesilmasin: biror katakka sig'masa, kataklar ustma-ust (bitta ustun).
class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final List<(IconData, String, String)> stats;

  /// Katak ichidagi chekinishlar (chap + o'ng), belgi va oraliq.
  static const _padding = EdgeInsets.fromLTRB(10, 10, 8, 10);
  static const _icon = 32.0;
  static const _gap = 8.0;
  static const _maxLabelLines = 3;

  /// Belgidan keyin matnga qoladigan eni (katak eni [tile] bo'lganda).
  static double textWidth(double tile) => tile - _padding.horizontal - _icon - _gap;

  /// [width] enli matn ustuniga hamma qiymat bir qatorga, hamma nom
  /// [_maxLabelLines] qatorga so'z bo'linmay sig'adimi.
  static bool fits(
    BuildContext context,
    List<(IconData, String, String)> stats,
    double width,
    TextStyle? value,
    TextStyle? label,
  ) {
    if (width <= 0) return false;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    TextPainter laid(String text, TextStyle? style, [double max = double.infinity]) => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: max);
    bool narrow(String text, TextStyle? style) {
      final p = laid(text, style);
      final ok = p.width <= width;
      p.dispose();
      return ok;
    }

    for (final (_, v, l) in stats) {
      if (!narrow(v, value)) return false;
      if (!l.split(RegExp(r'\s+')).every((w) => narrow(w, label))) return false;
      final p = laid(l, label, width);
      final lines = p.computeLineMetrics().length;
      p.dispose();
      if (lines > _maxLabelLines) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final valueStyle = theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.15);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant, height: 1.2);

    Widget tile((IconData, String, String) s) => Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainer : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          IconTile(icon: s.$1, size: _icon),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.$2, style: valueStyle),
                Text(s.$3, style: labelStyle),
              ],
            ),
          ),
        ],
      ),
    );

    Widget pair(int a) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: tile(stats[a])),
          const SizedBox(width: 8),
          Expanded(child: tile(stats[a + 1])),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final twoColumns = fits(context, stats, textWidth((box.maxWidth - 8) / 2), valueStyle, labelStyle);
        if (twoColumns) return Column(children: [pair(0), const SizedBox(height: 8), pair(2)]);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < stats.length; i++) ...[if (i > 0) const SizedBox(height: 8), tile(stats[i])],
          ],
        );
      },
    );
  }
}
