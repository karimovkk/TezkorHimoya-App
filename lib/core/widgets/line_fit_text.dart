import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Sarlavha matni (xizmat nomi): [maxLines] qatorgacha; sig'masa shrift
/// [minScale] gacha kichrayadi; u ham yetmasa — keyingi qatorga o'tadi. Hech
/// qachon "…" bilan kesilmaydi va so'z o'rtasidan bo'linmaydi (eng uzun so'z
/// sig'magudek bo'lsa — shrift shu so'z sig'guncha kichrayadi).
class LineFitText extends StatelessWidget {
  const LineFitText(this.text, {super.key, this.style, this.maxLines = 2, this.minScale = 0.82, this.textAlign});

  final String text;
  final TextStyle? style;
  final int maxLines;
  final double minScale;
  final TextAlign? textAlign;

  static const _wordFloor = 0.5;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final size = base.fontSize ?? 14;
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.maxWidth.isFinite) return Text(text, style: base, textAlign: textAlign);
        final painter = TextPainter(
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        );
        TextStyle at(double k) => base.copyWith(fontSize: size * k);
        int lines(double k) {
          painter
            ..text = TextSpan(text: text, style: at(k))
            ..layout(maxWidth: c.maxWidth);
          return painter.computeLineMetrics().length;
        }

        double word(double k) {
          painter
            ..text = TextSpan(text: text, style: at(k))
            ..layout();
          return painter.minIntrinsicWidth;
        }

        var k = 1.0;
        while (k > minScale && lines(k) > maxLines) {
          k = math.max(minScale, k - 0.03);
        }
        // Eng uzun so'z ham sig'sin (katta matn, tor ekran).
        for (var pass = 0; pass < 4; pass++) {
          final w = word(k);
          if (w <= c.maxWidth || k <= _wordFloor) break;
          k = math.max(_wordFloor, k * c.maxWidth / w * 0.99);
        }
        painter.dispose();
        return Text(text, style: at(k), textAlign: textAlign);
      },
    );
  }
}
