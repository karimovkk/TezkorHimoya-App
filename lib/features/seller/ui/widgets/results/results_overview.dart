import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_analytics.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_results.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_style.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_stats_section.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// "Natijalarim → Umumiy" (2026-11-25, egasi: "to'liq animatsiyali dizaynda, ranglari bilan har xil analytics —
/// umumiy buyurtmalar soni"):
/// - ko'k-binafsha bosh karta: jami buyurtmalar (sanab chiqadi), 8 haftadagi o'sish, aylana diagramma —
///   Yangi (amber) · Jarayonda (ko'k) · Yakunlangan (yashil) · Bekor (qizil), izohlari sonlari bilan;
/// - "Haftalik buyurtmalar" — 8 hafta, binafsha maydonli chiziq (chizilib chiqadi);
/// - uchta ko'rsatkich bitta qatorda (sig'masa ustma-ust): mijozlar (firuza), bajarilish (yashil halqa), reyting.
/// Animatsiya faqat ochilganda (≤ 1,2 s), keyin kadr yo'q; "Harakatni kamaytirish"da darhol.
class ResultsOverview extends ConsumerWidget {
  const ResultsOverview({super.key, required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(sellerAnalyticsProvider);
    final a = async.value;
    if (a == null) {
      if (async.hasError) {
        return ErrorView(error: async.error, onRetry: ref.read(sellerResultsProvider.notifier).retry);
      }
      return const _OverviewSkeleton();
    }
    final rating = ref.watch(sellerResultsProvider).value?.stats.rating ?? SellerStatsRating.loading;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final sections = <Widget>[_Hero(a: a), _Weekly(a: a), _Kpis(a: a, rating: rating)];
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: ListView(
        key: const ValueKey('seller-results-overview'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + bottom),
        children: [
          for (final (i, w) in sections.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
              child: FadeSlideIn(delay: staggerOf(i) * 2, child: w),
            ),
        ],
      ),
    );
  }
}

Duration _d(BuildContext context, int ms) => motionDurationOf(context, Duration(milliseconds: ms));

/// 0 → 1 bir marta (ochilganda), so'ng tinch.
class _Grow extends StatelessWidget {
  const _Grow({required this.builder, this.ms = 1100, this.curve = Curves.easeOutCubic});

  final Widget Function(BuildContext context, double t) builder;
  final int ms;
  final Curve curve;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: _d(context, ms),
    curve: curve,
    builder: (context, t, _) => builder(context, t),
  );
}

// ── Bosh karta ──

class _Hero extends StatelessWidget {
  const _Hero({required this.a});

  final SellerAnalytics a;

  static const _active = Color(0xFF9CC3FF);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final recent = a.weekly.fold(0, (s, v) => s + v);
    final parts = [
      (l.sellerStatsStageNew, a.fresh, AppColors.chartAmber),
      (l.sellerStatsStageActive, a.active, _active),
      (l.sellerStatsStageDone, a.done, const Color(0xFF5BE3A1)),
      (l.sellerStatsStageCancelled, a.cancelled, const Color(0xFFFF8A80)),
    ];
    return Container(
      key: const ValueKey('seller-results-hero'),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.chartHero,
        ),
        boxShadow: [
          BoxShadow(color: AppColors.chartBlue.withValues(alpha: 0.28), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(
                      l.sellerStatsTotalOrders,
                      minScale: 0.7,
                      style: theme.textTheme.titleSmall!.copyWith(color: Colors.white70, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    _Grow(
                      builder: (context, t) => FitText(
                        SellerStatsSection.countText((a.total * t).round(), capped: a.capped),
                        minScale: 0.5,
                        style: theme.textTheme.displaySmall!.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          height: 1.05,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(AppIcons.arrowUpRight, size: 14, color: Colors.white),
                          const SizedBox(width: 4),
                          Flexible(
                            child: FitText(
                              l.sellerStatsTotalRecent(recent),
                              minScale: 0.7,
                              style: theme.textTheme.labelMedium!.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox.square(
                dimension: 108,
                child: _Grow(
                  ms: 1300,
                  builder: (context, t) => CustomPaint(
                    painter: _DonutPainter(
                      values: [for (final p in parts) p.$2.toDouble()],
                      colors: [for (final p in parts) p.$3],
                      t: t,
                      track: Colors.white.withValues(alpha: 0.16),
                    ),
                    // O'rtada — yakunlangan ulushi va uning nomi (foiz nimaniki ekani aniq bo'lsin).
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FitText(
                              a.hasTaken ? '${(a.doneRate * 100 * t).round()}%' : '—',
                              minScale: 0.6,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium!.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                            ),
                            FitText(
                              l.sellerStatsStageDone,
                              minScale: 0.5,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall!.copyWith(color: Colors.white70, fontSize: 9),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              for (final (label, n, color) in parts)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$label $n',
                      style: theme.textTheme.labelMedium!.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.values, required this.colors, required this.t, required this.track});

  final List<double> values;
  final List<Color> colors;
  final double t;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.14;
    final rect = Offset(stroke / 2, stroke / 2) & Size(size.width - stroke, size.height - stroke);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    final total = values.fold(0.0, (a, b) => a + b);
    if (total <= 0) return;
    const gap = 0.05;
    var start = -math.pi / 2;
    final full = math.pi * 2 * t;
    var drawn = 0.0;
    for (var i = 0; i < values.length; i++) {
      final sweep = math.pi * 2 * values[i] / total;
      if (sweep <= 0) continue;
      final visible = math.min(sweep, full - drawn);
      if (visible <= 0) break;
      final g = sweep > gap * 2 ? gap : 0.0;
      canvas.drawArc(
        rect,
        start + g / 2,
        math.max(0.001, visible - g),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt
          ..color = colors[i],
      );
      start += sweep;
      drawn += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.t != t || old.values != values;
}

// ── Grafiklar ──

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    super.key,
    required this.title,
    required this.note,
    required this.icon,
    required this.color,
    required this.child,
  });

  final String title;
  final String note;
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Izoh sarlavha yonida bir qatorga sig'sa — o'ngda; aks holda sarlavha ostida (siqilib 3 qatorga tushmaydi).
          LayoutBuilder(
            builder: (context, c) {
              final titleStyle = theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700);
              final noteStyle = theme.textTheme.labelSmall!.copyWith(color: cs.onSurfaceVariant);
              final scaler = MediaQuery.textScalerOf(context);
              double width(String t, TextStyle st) => (TextPainter(
                text: TextSpan(text: t, style: st),
                textDirection: TextDirection.ltr,
                textScaler: scaler,
              )..layout()).width;
              final inline = note.isEmpty || width(title, titleStyle) + width(note, noteStyle) + 28 + 12 <= c.maxWidth;
              final head = Row(
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: 8),
                  Expanded(child: FitText(title, minScale: 0.7, style: titleStyle)),
                  if (inline && note.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Text(note, maxLines: 1, style: noteStyle),
                  ],
                ],
              );
              if (inline) return head;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  head,
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 28, top: 2),
                    child: Text(note, style: noteStyle),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _Weekly extends StatelessWidget {
  const _Weekly({required this.a});

  final SellerAnalytics a;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final total = a.weekly.fold(0, (s, v) => s + v);
    return _ChartCard(
      key: const ValueKey('seller-results-weekly'),
      title: l.sellerStatsWeekly,
      note: total == 0 ? l.sellerStatsEmptyChart : '+$total',
      icon: AppIcons.chartBar,
      color: AppColors.chartViolet,
      child: SizedBox(
        height: 110,
        child: _Grow(
          ms: 1300,
          curve: Curves.easeInOutCubic,
          builder: (context, t) => CustomPaint(
            painter: _AreaPainter(
              values: a.weekly,
              t: t,
              color: AppColors.chartViolet,
              grid: cs.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}

class _AreaPainter extends CustomPainter {
  _AreaPainter({required this.values, required this.t, required this.color, required this.grid});

  final List<int> values;
  final double t;
  final Color color;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = h * i / 2;
      canvas.drawLine(Offset(0, y), Offset(w, y), gp);
    }
    if (values.isEmpty) return;
    final maxV = math.max(1, values.reduce(math.max));
    final pts = [
      for (var i = 0; i < values.length; i++)
        Offset(values.length == 1 ? w / 2 : w * i / (values.length - 1), h - 6 - (h - 16) * values[i] / maxV),
    ];
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final p0 = pts[i - 1], p1 = pts[i];
      final mx = (p0.dx + p1.dx) / 2;
      line.cubicTo(mx, p0.dy, mx, p1.dy, p1.dx, p1.dy);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w * t, h));
    final area = Path.from(line)
      ..lineTo(pts.last.dx, h)
      ..lineTo(pts.first.dx, h)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [
          color.withValues(alpha: 0.32),
          color.withValues(alpha: 0.02),
        ]),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    canvas.restore();
    if (t >= 0.98) {
      final last = pts.last;
      canvas.drawCircle(last, 7, Paint()..color = color.withValues(alpha: 0.25));
      canvas.drawCircle(last, 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_AreaPainter old) => old.t != t || old.values != values || old.color != color;
}

// ── Ko'rsatkichlar ──

class _Kpis extends StatelessWidget {
  const _Kpis({required this.a, required this.rating});

  final SellerAnalytics a;
  final SellerStatsRating rating;

  static const _gap = 12.0;

  /// Kartaning ichki chetlari (14 + 14).
  static const _inset = 28.0;

  /// Uchala nom bitta qatordagi kartaga eng kichik shriftda ([FitText] 0,7) ham so'z bo'linmasdan sig'adimi.
  static bool _fitsRow(BuildContext context, List<String> labels, double width) {
    final inner = (width - _gap * 2) / 3 - _inset;
    if (inner <= 0) return false;
    final style = Theme.of(context).textTheme.labelMedium!.copyWith(fontWeight: FontWeight.w600);
    final scaler = MediaQuery.textScalerOf(context);
    for (final label in labels) {
      for (final word in label.split(' ')) {
        final painter = TextPainter(
          text: TextSpan(text: word, style: FitText.scaled(style, 0.7)),
          textDirection: Directionality.of(context),
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        final w = painter.width;
        painter.dispose();
        if (w > inner) return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final short = Localizations.localeOf(context).languageCode;
    final ratingText = switch (rating.kind) {
      SellerStatsRatingKind.rated => SellerStatsSection.ratingText(rating.value, short),
      SellerStatsRatingKind.unrated => l.sellerStatsRatingNew,
      _ => '—',
    };
    final items = [
      _Kpi(
        key: const ValueKey('seller-results-kpi-clients'),
        color: AppColors.chartTeal,
        icon: AppIcons.groupFill,
        label: l.sellerStatsClients,
        value: (t) => SellerStatsSection.countText((a.clients * t).round()),
      ),
      _Kpi(
        key: const ValueKey('seller-results-kpi-done'),
        color: AppColors.chartGreen,
        icon: AppIcons.check,
        label: l.sellerStatsDoneRate,
        value: (t) => a.hasTaken ? '${(a.doneRate * 100 * t).round()}%' : '—',
        ring: a.doneRate,
      ),
      _Kpi(
        key: const ValueKey('seller-results-kpi-rating'),
        color: AppColors.chartAmber,
        icon: AppIcons.starFill,
        label: l.sellerStatsRating,
        value: (_) => ratingText,
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        // Bitta to'la qator; tor joyda yoki katta matnda — ustma-ust (yolg'iz karta qolmaydi).
        final row =
            MediaQuery.textScalerOf(context).scale(1) <= 1.3 &&
            _fitsRow(context, [l.sellerStatsClients, l.sellerStatsDoneRate, l.sellerStatsRating], c.maxWidth);
        if (!row) {
          return Column(
            children: [
              for (final (i, k) in items.indexed) ...[if (i > 0) const SizedBox(height: _gap), k],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, k) in items.indexed) ...[if (i > 0) const SizedBox(width: _gap), Expanded(child: k)],
          ],
        );
      },
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({super.key, required this.color, required this.icon, required this.label, required this.value, this.ring});

  final Color color;
  final IconData icon;
  final String label;
  final String Function(double t) value;

  /// Halqa ulushi (0…1) — belgi atrofida chiziladi.
  final double? ring;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: _Grow(
        builder: (context, t) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 40,
              child: CustomPaint(
                painter: ring == null ? null : _RingPainter(ring! * t, color),
                child: Center(
                  child: Container(
                    width: ring == null ? 40 : 30,
                    height: ring == null ? 40 : 30,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(ring == null ? 12 : 15),
                    ),
                    child: Icon(icon, size: ring == null ? 21 : 16, color: color),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _Steady(
              last: value(1),
              now: value(t),
              style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            FitText(
              label,
              minScale: 0.7,
              style: theme.textTheme.labelMedium!.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color);

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    canvas.drawArc(
      r,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = color.withValues(alpha: 0.15),
    );
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2 * value.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// Sanab chiqayotgan son — doim bitta qatorda: shrift o'lchami oxirgi qiymatga ([last]) qarab bir marta
/// tanlanadi (sig'masa kichrayadi, ≥ 0,55), raqamlar o'zgarganda qator ham, karta balandligi ham sakramaydi
/// (2026-11-25 tekshiruvi: uzun qiymat ikkinchi qatorga tushib-chiqardi). Ekran o'quvchiga — oxirgi qiymat.
class _Steady extends StatelessWidget {
  const _Steady({required this.last, required this.now, required this.style});

  final String last;
  final String now;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final painter = TextPainter(
        text: TextSpan(text: last, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final k = c.maxWidth.isFinite && painter.width > c.maxWidth ? math.max(0.55, c.maxWidth / painter.width) : 1.0;
      painter.dispose();
      return Semantics(
        label: last,
        excludeSemantics: true,
        child: SizedBox(
          width: double.infinity,
          child: Text(
            now,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: style.copyWith(fontSize: (style.fontSize ?? 22) * k),
          ),
        ),
      );
    },
  );
}

/// "Umumiy" yuklanayotganda — sahifa shaklida: bosh karta, haftalik grafik va uchta ko'rsatkich.
class _OverviewSkeleton extends StatelessWidget {
  const _OverviewSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    key: const ValueKey('seller-results-overview-skeleton'),
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
    children: const [
      Skeleton(height: 236, radius: 24),
      SizedBox(height: 14),
      Skeleton(height: 180, radius: 20),
      SizedBox(height: 14),
      Row(
        children: [
          Expanded(child: Skeleton(height: 128, radius: 20)),
          SizedBox(width: 12),
          Expanded(child: Skeleton(height: 128, radius: 20)),
          SizedBox(width: 12),
          Expanded(child: Skeleton(height: 128, radius: 20)),
        ],
      ),
    ],
  );
}
