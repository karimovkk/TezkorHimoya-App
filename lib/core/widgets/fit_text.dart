import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Matn, shrifti (eng kami [minScale] gacha) shunday kichrayadiki, eng uzun
/// so'z kenglikka sig'adi — katta matnda ham so'z o'rtasidan bo'linmaydi;
/// [fitHeight] bo'lsa, butun matn berilgan balandlikka ham sig'adi (kichik
/// ekran, katta matn). Joy yetarli bo'lsa — oddiy [Text].
class FitText extends StatelessWidget {
  const FitText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
    this.minScale = 0.5,
    this.fitHeight = false,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;
  final double minScale;
  final bool fitHeight;

  /// [style] ning [k] marta kichraytirilgani (harflar orasi ham).
  static TextStyle scaled(TextStyle style, double k) => k == 1
      ? style
      : style.copyWith(
          fontSize: (style.fontSize ?? 14) * k,
          letterSpacing: style.letterSpacing == null ? null : style.letterSpacing! * k,
        );

  /// Shrift koeffitsienti (0..1) va shu koeffitsientdagi matn balandligi:
  /// eng uzun so'z [maxWidth] ga, butun matn [maxHeight] ga sig'adigan qilib.
  static ({double scale, double height}) fit(
    String text,
    TextStyle style, {
    required TextScaler scaler,
    required TextDirection direction,
    required double maxWidth,
    double maxHeight = double.infinity,
    double minScale = 0.5,
  }) {
    final painter = TextPainter(textDirection: direction, textScaler: scaler);
    double word(double k) {
      painter
        ..text = TextSpan(text: text, style: scaled(style, k))
        ..layout();
      return painter.minIntrinsicWidth;
    }

    double height(double k) {
      painter
        ..text = TextSpan(text: text, style: scaled(style, k))
        ..layout(maxWidth: math.max(0, maxWidth));
      return painter.height;
    }

    var k = 1.0;
    if (maxWidth.isFinite && maxWidth > 0) {
      // Harflar orasi va shrift chiziqli kichraymaydi — bir necha marta o'lchanadi.
      for (var pass = 0; pass < 4; pass++) {
        final w = word(k);
        if (w <= maxWidth || k <= minScale) break;
        k = math.max(minScale, k * maxWidth / w * 0.99);
      }
    }
    var h = height(k);
    if (maxHeight.isFinite && h > maxHeight && k > minScale) {
      var lo = minScale;
      var hi = k;
      if (height(lo) > maxHeight) {
        k = lo;
      } else {
        for (var i = 0; i < 8; i++) {
          final mid = (lo + hi) / 2;
          if (height(mid) <= maxHeight) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        k = lo;
      }
      h = height(k);
    }
    painter.dispose();
    return (scale: k, height: h);
  }

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, c) {
        final k = fit(
          text,
          effective,
          scaler: MediaQuery.textScalerOf(context),
          direction: Directionality.of(context),
          maxWidth: c.maxWidth,
          maxHeight: fitHeight ? c.maxHeight : double.infinity,
          minScale: minScale,
        ).scale;
        return Text(text, textAlign: textAlign, style: scaled(effective, k));
      },
    );
  }
}
