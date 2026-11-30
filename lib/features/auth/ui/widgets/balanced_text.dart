import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Qatorlari teng bo'lingan matn: oxirgi qatorda bitta so'z qolib ketmaydi
/// ("Tasdiqlash kodini qayerdan / olasiz?" o'rniga "Tasdiqlash kodini /
/// qayerdan olasiz?"). Qatorlar soni o'zgarmaydi — matn eni shu qatorlar
/// sig'adigan eng tor kenglikkacha toraytiriladi.
///
/// Eng uzun so'z sig'masa (katta matn, tor ekran) shrift [minScale] gacha
/// kichrayadi — so'z o'rtasidan bo'linmaydi ([FitText.fit]). Bir qatorga
/// sig'sa — oddiy matn.
class BalancedText extends StatelessWidget {
  const BalancedText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign = TextAlign.start,
    this.minScale = 0.8,
  });

  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final double minScale;

  /// [maxWidth] da [text] qatorlari teng bo'linadigan eng tor kenglik (bir
  /// qatorli matn uchun — [maxWidth]).
  static double width(
    String text,
    TextStyle style, {
    required double maxWidth,
    required TextScaler scaler,
    required TextDirection direction,
    Locale? locale,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
      locale: locale,
    );
    int lines(double w) {
      painter.layout(maxWidth: w);
      return painter.computeLineMetrics().length;
    }

    final n = lines(maxWidth);
    if (n < 2) {
      painter.dispose();
      return maxWidth;
    }
    // Eng uzun so'zdan tor emas — so'z bo'linmasin.
    painter.layout();
    var lo = math.min(maxWidth, painter.minIntrinsicWidth);
    var hi = maxWidth;
    for (var i = 0; i < 14; i++) {
      final mid = (lo + hi) / 2;
      if (lines(mid) > n) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    painter.dispose();
    return math.min(maxWidth, hi.ceilToDouble() + 1);
  }

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.hasBoundedWidth) return Text(text, style: base, textAlign: textAlign);
        final k = FitText.fit(
          text,
          base,
          scaler: scaler,
          direction: direction,
          maxWidth: c.maxWidth,
          minScale: minScale,
        ).scale;
        final s = FitText.scaled(base, k);
        final w = width(text, s, maxWidth: c.maxWidth, scaler: scaler, direction: direction, locale: locale);
        return Align(
          heightFactor: 1,
          alignment: switch (textAlign) {
            TextAlign.center => Alignment.topCenter,
            TextAlign.end => AlignmentDirectional.topEnd,
            TextAlign.right => Alignment.topRight,
            _ => AlignmentDirectional.topStart,
          },
          child: SizedBox(
            width: w,
            child: Text(text, style: s, textAlign: textAlign),
          ),
        );
      },
    );
  }
}
