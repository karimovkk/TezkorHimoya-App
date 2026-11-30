import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Forma (yoki sahifa) boshi: katta fonsiz glif, sarlavha (Onest 24 w700) va
/// bitta gap izoh — hammasi o'rtada; izoh qatorlari teng bo'linadi (ikkinchi
/// qatorda yolg'iz so'z qolmaydi). Glif — rasm ([image],
/// `assets/images/glyphs/*.png`) yoki belgi ([icon], `AppIcons`); rangi
/// `primary`, to'rtburchak fon YO'Q. Sarlavha tor ekran va katta matnda
/// so'z o'rtasidan bo'linmaydi (shrift kichrayadi), "…" yo'q.
///
/// ```dart
/// FormHero(image: 'assets/images/glyphs/calendar.png', title: l.calendarNewEvent, lead: l.calendarNewEventLead)
/// ```
class FormHero extends StatelessWidget {
  const FormHero({super.key, required this.title, this.lead, this.icon, this.image, this.glyphSize = defaultGlyphSize});

  final String title;

  /// Bitta gap (kulrang). null yoki bo'sh — yo'q.
  final String? lead;
  final IconData? icon;
  final String? image;
  final double glyphSize;

  static const defaultGlyphSize = 64.0;

  /// Sarlavha uslubi: Onest 24 w700.
  static TextStyle titleStyleOf(ThemeData theme) =>
      theme.textTheme.headlineSmall!.copyWith(fontSize: 24, fontWeight: FontWeight.w700, height: 1.2);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = lead;
    final glyph = icon != null || image != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (glyph) ...[
          Center(
            child: TintedGlyph(icon: icon, image: image, size: glyphSize),
          ),
          const SizedBox(height: 14),
        ],
        Semantics(
          header: true,
          child: FitText(title, textAlign: TextAlign.center, style: titleStyleOf(theme)),
        ),
        if (text != null && text.isNotEmpty) ...[
          const SizedBox(height: 6),
          _BalancedLead(
            text,
            theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4) ?? const TextStyle(),
          ),
        ],
      ],
    );
  }
}

/// Izoh o'rtada, qatorlari teng: matn eni qatorlar soni o'zgarmaydigan eng
/// tor kenglikkacha toraytiriladi ("… kalendarga / qo'shing." o'rniga
/// "… uchrashuv yoki / muddatni kalendarga qo'shing.").
class _BalancedLead extends StatelessWidget {
  const _BalancedLead(this.text, this.style);

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (!c.hasBoundedWidth) return Text(text, style: style, textAlign: TextAlign.center);
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        textAlign: TextAlign.center,
      );
      int lines(double w) {
        painter.layout(maxWidth: w);
        return painter.computeLineMetrics().length;
      }

      final n = lines(c.maxWidth);
      var width = c.maxWidth;
      if (n >= 2) {
        painter.layout();
        var lo = math.min(c.maxWidth, painter.minIntrinsicWidth);
        var hi = c.maxWidth;
        for (var i = 0; i < 16; i++) {
          final mid = (lo + hi) / 2;
          if (lines(mid) > n) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        width = math.min(c.maxWidth, hi.ceilToDouble() + 1);
      }
      painter.dispose();
      return Center(
        child: SizedBox(
          width: width,
          child: Text(text, style: style, textAlign: TextAlign.center),
        ),
      );
    },
  );
}
