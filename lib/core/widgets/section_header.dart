import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Bo'lim sarlavhasi: chapda nom, o'ngda ixtiyoriy "Barchasi ›" havolasi.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.padding,
    this.balanced = false,
    this.actionMinHeight = 0,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry? padding;

  /// Uzun, ikki qatorli sarlavha uchun (2026-11-18, bosh sahifadagi "Muammo va
  /// masalalaringiz sohasini tanlang"): qatorlar teng bo'linadi — oxirgi
  /// qatorda bitta so'z qolib ketmaydi; tor ekranda ikki qatorga sig'masa
  /// shrift biroz kichrayadi ([BalancedTitle]).
  final bool balanced;

  /// Havolaning eng kichik bosish balandligi (ko'rinishi o'zgarmaydi), masalan
  /// 48 — ekran o'quvchi va katta barmoq uchun (xizmat sahifasi). 0 — avvalgidek.
  final double actionMinHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    return Padding(
      padding: padding ?? const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: balanced ? BalancedTitle(text: title, style: style) : Text(title, style: style),
          ),
          if (actionLabel != null && onAction != null)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onAction,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: actionMinHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(actionLabel!, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
                      const SizedBox(width: 2),
                      Icon(AppIcons.chevronRight, size: 16, color: theme.colorScheme.primary),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Qatorlari teng bo'lingan sarlavha.
///
/// - Eng uzun so'z sig'masa (katta matn, tor ekran) shrift u sig'guncha
///   kichrayadi ([minWordScale] gacha) — so'z o'rtasidan bo'linmaydi.
/// - Keyin [maxLines] qatorga sig'guncha shrift [minScale] gacha kichrayadi
///   (oddiy o'lchamda sig'sa — o'zgarmaydi; katta matnda qatorlar ko'payishi
///   mumkin).
/// - Keyin matn eni qatorlar soni o'zgarmaydigan eng tor kenglikkacha
///   toraytiriladi: "Muammo va masalalaringiz sohasini / tanlang" o'rniga
///   "Muammo va masalalaringiz / sohasini tanlang".
class BalancedTitle extends StatelessWidget {
  const BalancedTitle({super.key, required this.text, this.style});

  final String text;
  final TextStyle? style;

  static const maxLines = 2;
  static const minScale = 0.85;
  static const minWordScale = 0.5;

  /// [width] da qatorlari teng bo'lingan sarlavha uchun shrift ulushi va matn
  /// eni (testlar ham shu bilan tekshiradi).
  static ({double scale, double width, int lines}) layout({
    required String text,
    required TextStyle style,
    required double width,
    required TextScaler scaler,
    required TextDirection direction,
    Locale? locale,
  }) {
    final size = style.fontSize ?? 16;
    int linesAt(double k, double w) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(fontSize: size * k),
        ),
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
      )..layout(maxWidth: w);
      final n = painter.computeLineMetrics().length;
      painter.dispose();
      return n;
    }

    double wordWidth(double k) {
      var widest = 0.0;
      // Bo'linmas bo'shliq (U+00A0) so'zni ajratmaydi: "buyurtmalar · 2" — bitta
      // bo'lak (qatorga u bilan birga sig'ishi kerak).
      for (final word in text.split(RegExp(r'[ \t\n\r]+'))) {
        if (word.isEmpty) continue;
        final painter = TextPainter(
          text: TextSpan(
            text: word,
            style: style.copyWith(fontSize: size * k),
          ),
          textDirection: direction,
          textScaler: scaler,
          locale: locale,
          maxLines: 1,
        )..layout();
        widest = math.max(widest, painter.width);
        painter.dispose();
      }
      return widest;
    }

    var k = 1.0;
    final word = wordWidth(1);
    if (word > width) k = math.max(minWordScale, width / word * 0.99);
    final floor = math.min(k, minScale);
    while (k > floor && linesAt(k, width) > maxLines) {
      k = math.max(floor, k - 0.03);
    }
    final n = linesAt(k, width);
    if (n < 2) return (scale: k, width: width, lines: n);
    // Qatorlar soni o'zgarmaydigan eng tor kenglik (soni kenglik bilan kamayadi);
    // eng uzun so'zdan tor emas — so'z bo'linmasin.
    var lo = math.min(width, wordWidth(k));
    var hi = width;
    for (var i = 0; i < 16; i++) {
      final mid = (lo + hi) / 2;
      if (linesAt(k, mid) > n) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return (scale: k, width: math.min(width, hi.ceilToDouble() + 1), lines: n);
  }

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.hasBoundedWidth) return Text(text, style: base);
        final fit = layout(
          text: text,
          style: base,
          width: c.maxWidth,
          scaler: scaler,
          direction: direction,
          locale: locale,
        );
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(
            width: fit.width,
            child: Text(text, style: base.copyWith(fontSize: (base.fontSize ?? 16) * fit.scale)),
          ),
        );
      },
    );
  }
}
