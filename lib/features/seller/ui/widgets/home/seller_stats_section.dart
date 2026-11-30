import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart' show AsyncValue, AsyncValueExtensions;
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/sparkline.dart';

import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_results.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/inline_error.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_header.dart';

/// "Natijalarim" — advokat/yurist bosh sahifasining eng pastki bo'limi
/// (egasi, 2026-11-21: "mijozlar soni, buyurtmalari … shunaqa ko'rinishda";
/// namuna `design/references/image copy 49.png` — faqat ilhom). Uchta oq
/// karta: Mijozlar, Buyurtmalar, Reyting. Kartada — fonsiz bir rangli glif,
/// kichik kulrang nom, katta son (Onest) va ostida kichik ko'k trend chizig'i
/// ([Sparkline], so'nggi 8 hafta: mijozlarda — jami o'sishi, buyurtmalarda —
/// har haftadagi yangilari); reytingda chiziq o'rnida 5 yulduz (backendda
/// baho tarixi yo'q — chiziq o'ylab topilmaydi). Karta bosilsa (egasi,
/// 2026-11-21: "ichiga kirishi kerak, ma'lumotlarni ko'rish uchun") —
/// "Natijalarim" sahifasining o'sha bo'limi ([onOpen]; butun karta, ≥ 48 pt,
/// bosilganda biroz kichrayadi, ekran o'quvchida — tugma). Sahifa ham faqat
/// o'qish uchun.
///
/// Uchala nom bir qatorga (0,8 dan) va son (0,7 dan) kichraymasdan sig'sa —
/// 3 ustun, nom va sonlar hamma kartada bir xil o'lchamda; sig'masa (tor
/// ekran, katta tizim matni) — kartalar ustma-ust, har biri yotiq qator
/// (glif · nom va son · trend). "…" yo'q, so'z bo'linmaydi.
///
/// Holatlar ([stats]): yuklanmoqda — glif va nomlar joyida, son va trend
/// o'rnida skelet; xato (ma'lumot hali yo'q) — karta ichida sabab va "Qayta
/// urinish" ([onRetry]); bo'sh (yangi advokat) — "0", "0", "Yangi" va xira
/// tekis chiziqlar; ma'lumot. Reyting o'qilmagan bo'lsa — faqat o'z kartasida
/// "—". Ma'lumot bor bo'lsa, yangilash xatosida ham o'sha ko'rinadi.
///
/// Animatsiya yo'q — tinch turganda kadr so'ralmaydi (skelet to'lqini umumiy,
/// "Harakatni kamaytirish"ni o'zi hisobga oladi). Ma'lumot manbai —
/// [sellerStatsProvider].
class SellerStatsSection extends StatelessWidget {
  const SellerStatsSection({super.key, required this.stats, required this.onRetry, this.onOpen});

  final AsyncValue<SellerStats> stats;

  /// Xato kartasidagi "Qayta urinish".
  final VoidCallback onRetry;

  /// Karta bosilganda — sahifaning o'sha bo'limi (null — kartalar bosilmaydi).
  final ValueChanged<SellerResultsTab>? onOpen;

  /// Kartalar orasi ("Bo'limlar" to'ri bilan bir xil).
  static const gap = 12.0;

  /// 3 ustun: nom va son shu ulushdan kichraymasdan sig'sin.
  static const minLabelScale = 0.8;
  static const minValueScale = 0.7;

  static const clientsImage = 'assets/images/glyphs/group.png';
  static const ordersImage = 'assets/images/services/orders.png';
  static const ratingImage = 'assets/images/glyphs/star.png';

  /// Son: guruhlar bo'linmas bo'shliq bilan ("1 250"), ro'yxat to'liq
  /// o'qilmagan bo'lsa — "500+".
  static String countText(int n, {bool capped = false}) =>
      '${NumberFormat('#,##0', 'en_US').format(n).replaceAll(',', '\u00A0')}${capped ? '+' : ''}';

  /// Reyting: bitta kasr xonasi, `en` dan boshqa tillarda vergul bilan.
  static String ratingText(num v, String lang) {
    final s = v.toStringAsFixed(1);
    return lang == 'en' ? s : s.replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = stats.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SellerHomeHeader(title: l.sellerStatsTitle),
        // Chiziqlar qaysi davrni ko'rsatadi (2026-11-27, B1: avval yozilmagan edi).
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            l.sellerStatsPeriod,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
        if (data == null && stats.hasError)
          AppCard(
            key: const ValueKey('seller-stats-error'),
            child: InlineError(error: stats.error, onRetry: onRetry),
          )
        else
          _StatsBody(items: _items(context, data), onOpen: onOpen),
      ],
    );
  }

  /// Kartalar mazmuni; [s] null — yuklanmoqda.
  static List<_Stat> _items(BuildContext context, SellerStats? s) {
    // Karta kaliti — sahifa bo'limi nomi (`clients`, `orders`, `rating`).
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final r = s?.rating ?? SellerStatsRating.loading;
    String count(int n) => countText(n, capped: s?.capped ?? false);
    return [
      _Stat(
        id: 'clients',
        image: clientsImage,
        label: l.sellerStatsClients,
        sample: '000',
        value: s == null ? null : count(s.clients.value),
        a11y: s == null ? null : l.sellerStatsClientsA11y(count(s.clients.value), s.clients.recent),
        series: s?.clients.series,
      ),
      _Stat(
        id: 'orders',
        image: ordersImage,
        label: l.sellerStatsOrders,
        sample: '000',
        value: s == null ? null : count(s.orders.value),
        a11y: s == null ? null : l.sellerStatsOrdersA11y(count(s.orders.value), s.orders.recent),
        series: s?.orders.series,
      ),
      _Stat(
        id: 'rating',
        image: ratingImage,
        label: l.sellerStatsRating,
        sample: l.sellerStatsRatingNew,
        value: switch (r.kind) {
          SellerStatsRatingKind.loading => null,
          SellerStatsRatingKind.rated => ratingText(r.value, lang),
          SellerStatsRatingKind.unrated => l.sellerStatsRatingNew,
          SellerStatsRatingKind.unknown => '—',
        },
        muted: r.kind == SellerStatsRatingKind.unknown,
        a11y: switch (r.kind) {
          SellerStatsRatingKind.loading => null,
          SellerStatsRatingKind.rated => l.sellerStatsRatingA11y(ratingText(r.value, lang), r.reviews),
          SellerStatsRatingKind.unrated => l.sellerStatsRatingNewA11y,
          SellerStatsRatingKind.unknown => l.sellerStatsRatingUnknownA11y,
        },
        stars: r.kind == SellerStatsRatingKind.loading ? null : r.stars,
        rating: true,
      ),
    ];
  }
}

/// Bitta karta mazmuni.
class _Stat {
  const _Stat({
    required this.id,
    required this.image,
    required this.label,
    required this.sample,
    this.value,
    this.muted = false,
    this.a11y,
    this.series,
    this.stars,
    this.rating = false,
  });

  /// Kalit: `seller-stats-<id>`.
  final String id;
  final String image;
  final String label;

  /// Son hali yo'q bo'lganda joy o'lchovi uchun namuna.
  final String sample;

  /// null — yuklanmoqda (skelet).
  final String? value;

  /// "—": o'qib bo'lmadi.
  final bool muted;

  /// Ekran o'quvchi matni (null — nomning o'zi).
  final String? a11y;

  /// Trend chizig'i (son kartalarida).
  final List<int>? series;

  /// Yulduzlar (reytingda; null — yuklanmoqda).
  final double? stars;
  final bool rating;
}

/// O'lchov natijasi: ustunlarmi yoki qatorlar, matn uslublari va balandliklari.
class _Metrics {
  const _Metrics({
    required this.columns,
    required this.label,
    required this.value,
    required this.valueHeight,
    required this.inner,
  });

  final bool columns;
  final TextStyle label;
  final TextStyle value;

  /// Son qatorining balandligi (skelet ham shu joyni egallaydi).
  final double valueHeight;

  /// 3 ustunli kartaning ichki eni.
  final double inner;

  static _Metrics of(BuildContext context, double width, List<_Stat> items) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final label = theme.textTheme.bodySmall!.copyWith(
      fontWeight: FontWeight.w500,
      height: 1.25,
      color: cs.onSurfaceVariant,
    );
    final value = TextStyle(
      fontFamily: AppText.display,
      fontSize: 22,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.3,
      color: cs.onSurface,
    );
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    final inner = (width - 2 * SellerStatsSection.gap) / 3 - _ColumnCard.padding.horizontal;

    /// Bitta qatorda [room] ga sig'adigan ulush (eng ko'pi 1).
    double fit(String text, TextStyle style, double room) {
      var k = 1.0;
      for (var pass = 0; pass < 4; pass++) {
        painter
          ..text = TextSpan(text: text, style: FitText.scaled(style, k))
          ..layout();
        if (painter.width <= room) return k;
        k = k * room / painter.width * 0.99;
      }
      return k;
    }

    var kl = 1.0;
    var kv = 1.0;
    if (inner > 0) {
      for (final s in items) {
        kl = math.min(kl, fit(s.label, label, inner * 0.98));
        kv = math.min(kv, fit(s.value ?? s.sample, value, inner * 0.98));
      }
    }
    final columns =
        inner > 0 &&
        kl >= SellerStatsSection.minLabelScale &&
        kv >= SellerStatsSection.minValueScale &&
        inner >= _Stars.widthFor(_Stars.minSize);
    final v = columns ? FitText.scaled(value, kv) : value;
    painter
      ..text = TextSpan(text: '0', style: v)
      ..layout();
    final valueHeight = painter.height;
    painter.dispose();
    return _Metrics(
      columns: columns,
      label: columns ? FitText.scaled(label, kl) : label,
      value: v,
      valueHeight: valueHeight,
      inner: inner,
    );
  }
}

/// Kartalar: 3 ustun yoki (joy yetmasa) ustma-ust qatorlar.
class _StatsBody extends StatelessWidget {
  const _StatsBody({required this.items, required this.onOpen});

  final List<_Stat> items;
  final ValueChanged<SellerResultsTab>? onOpen;

  VoidCallback? _tap(_Stat s) {
    final open = onOpen;
    return open == null ? null : () => open(SellerResultsTab.of(s.id));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final m = _Metrics.of(context, c.maxWidth, items);
      if (m.columns) {
        return Row(
          key: const ValueKey('seller-stats-columns'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, s) in items.indexed) ...[
              if (i > 0) const SizedBox(width: SellerStatsSection.gap),
              Expanded(
                child: _ColumnCard(stat: s, metrics: m, onTap: _tap(s)),
              ),
            ],
          ],
        );
      }
      return Column(
        key: const ValueKey('seller-stats-rows'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, s) in items.indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            _RowCard(stat: s, metrics: m, onTap: _tap(s)),
          ],
        ],
      );
    },
  );
}

/// Ekran o'quvchi uchun bitta tugun (karta bitta jumla bo'lib o'qiladi;
/// bosiladigan bo'lsa — tugma).
Widget _semantics(_Stat s, Widget card, VoidCallback? onTap) => Semantics(
  container: true,
  button: onTap != null,
  label: s.a11y ?? s.label,
  onTap: onTap,
  child: ExcludeSemantics(child: card),
);

/// Glif: "Bo'limlar" kartalaridagidek 5:4 joyda (keng belgi kichik
/// ko'rinmasin), chapga tekislangan, fonsiz va brend ko'kida.
Widget _glyph(BuildContext context, String image, double height) => Image.asset(
  image,
  width: height * 1.25,
  height: height,
  alignment: AlignmentDirectional.centerStart,
  color: Theme.of(context).colorScheme.primary,
  colorBlendMode: BlendMode.srcIn,
  filterQuality: FilterQuality.medium,
  excludeFromSemantics: true,
);

/// Son (yoki yuklanayotganda — skelet).
Widget _value(BuildContext context, _Stat s, _Metrics m) {
  final v = s.value;
  if (v == null) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Skeleton(width: 44, height: m.valueHeight * 0.7, radius: 6),
    );
  }
  final cs = Theme.of(context).colorScheme;
  return FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Text(
      v,
      maxLines: 1,
      softWrap: false,
      style: s.muted ? m.value.copyWith(color: cs.onSurfaceVariant) : m.value,
    ),
  );
}

/// Trend: chiziq, yulduzlar yoki (yuklanayotganda) skelet; [width] — joy eni.
Widget _trend(_Stat s, double width) {
  final series = s.series;
  if (series != null) return Sparkline(values: series, animate: true);
  final stars = s.stars;
  if (stars != null) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: _Stars(stars: stars, size: _Stars.sizeFor(width)),
    );
  }
  return Align(
    alignment: AlignmentDirectional.centerStart,
    child: Skeleton(width: s.rating ? _Stars.widthFor(_Stars.sizeFor(width)) : null, height: 8, radius: 4),
  );
}

/// 3 ustunli karta: glif, nom, son, trend — ustma-ust.
class _ColumnCard extends StatelessWidget {
  const _ColumnCard({required this.stat, required this.metrics, this.onTap});

  final _Stat stat;
  final _Metrics metrics;
  final VoidCallback? onTap;

  static const padding = EdgeInsets.fromLTRB(12, 14, 12, 12);
  static const glyph = 24.0;
  static const trendHeight = 20.0;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    return _semantics(
      stat,
      AppCard(
        key: ValueKey('seller-stats-${stat.id}'),
        padding: padding,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _glyph(context, stat.image, glyph),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(stat.label, maxLines: 1, softWrap: false, style: m.label),
            ),
            const SizedBox(height: 2),
            SizedBox(height: m.valueHeight, child: _value(context, stat, m)),
            const SizedBox(height: 10),
            SizedBox(height: trendHeight, width: double.infinity, child: _trend(stat, m.inner)),
          ],
        ),
      ),
      onTap,
    );
  }
}

/// Tor joydagi karta: glif · nom va son · trend — bitta yotiq qator.
class _RowCard extends StatelessWidget {
  const _RowCard({required this.stat, required this.metrics, this.onTap});

  final _Stat stat;
  final _Metrics metrics;
  final VoidCallback? onTap;

  static const glyph = 26.0;
  static const trendSize = Size(64, 24);

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    return _semantics(
      stat,
      AppCard(
        key: ValueKey('seller-stats-${stat.id}'),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        onTap: onTap,
        child: Row(
          children: [
            _glyph(context, stat.image, glyph),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Uzun so'z (kirill, katta matn) bo'linmaydi — shrift biroz kichrayadi.
                  FitText(stat.label, style: m.label, minScale: 0.7),
                  const SizedBox(height: 2),
                  SizedBox(height: m.valueHeight, child: _value(context, stat, m)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox.fromSize(size: trendSize, child: _trend(stat, trendSize.width)),
          ],
        ),
      ),
      onTap,
    );
  }
}

/// 5 yulduz: to'ldirilgani va yarimtasi — oltin (ilovadagi yagona baho
/// rangi), qolgani — kulrang chiziq.
class _Stars extends StatelessWidget {
  const _Stars({required this.stars, required this.size});

  /// 0..5, yarimtalik aniqlikda.
  final double stars;
  final double size;

  static const gap = 2.0;
  static const minSize = 8.0;
  static const maxSize = 12.0;

  static double widthFor(double size) => size * 5 + gap * 4;

  /// [width] ga sig'adigan yulduz o'lchami.
  static double sizeFor(double width) => ((width - gap * 4) / 5).clamp(minSize, maxSize);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final gold = AppColors.rating(cs);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++) ...[
          if (i > 1) const SizedBox(width: gap),
          Icon(
            stars >= i ? AppIcons.starFill : (stars >= i - 0.5 ? AppIcons.starHalf : AppIcons.star),
            size: size,
            color: stars >= i - 0.5 ? gold : cs.outline,
          ),
        ],
      ],
    );
  }
}
