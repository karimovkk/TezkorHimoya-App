import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Chiziqchali uzun so'zli matn (xizmat nomi: "Экспресс-видеоконсультация"):
/// so'z joyga bir qatorda sig'masa — chiziqchadan keyin keyingi qatorga
/// o'tadi ("Экспресс-" / "видеоконсультация"), butun nom kichrayib ketmaydi.
///
/// Nega kerak: matn dvigateli kirill chiziqchali so'zni chiziqchada bo'lmaydi
/// va uni bitta so'z deb o'lchaydi (`minIntrinsicWidth`; ZWSP ham yordam
/// bermaydi — o'lchangan), shuning uchun [FitText] shunday nomni so'z sig'guncha
/// — ko'pincha yarmigacha — kichraytirardi. Bo'lish faqat kerakli joyda
/// ([breakHyphens]: bo'laklar bir qatorga sig'guncha birga qoladi).
///
/// Keyin — [FitText] qoidasi: eng uzun bo'lak sig'guncha shrift [minScale]
/// gacha kichrayadi; "…" yo'q, so'z o'rtasidan bo'linmaydi. Ekran o'quvchi
/// asl matnni o'qiydi (qo'yilgan qator bo'linishisiz).
///
/// [FitText] kabi `LayoutBuilder` ustida — `IntrinsicHeight`/`IntrinsicWidth`
/// ichida ishlatilmaydi; u yerda eni ma'lum bo'lsa [breakHyphens] va oddiy `Text`.
class HyphenWrapText extends StatelessWidget {
  const HyphenWrapText(this.text, {super.key, required this.style, this.textAlign, this.minScale = 0.5});

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  /// Shriftning eng kichik ulushi ([FitText.minScale]).
  final double minScale;

  /// Ichki chiziqcha: ikki tomonida bo'sh joy yoki boshqa chiziqcha yo'q
  /// ("-abc", "abc-" va "a--b" bo'linmaydi). Bo'linmas chiziqcha (U+2011) —
  /// chiziqcha emas, unga tegilmaydi.
  static final _innerHyphen = RegExp(r'(?<=[^\s\-])-(?=[^\s\-])');
  static final _word = RegExp(r'\S+');

  /// [text] dagi bir qatorda [maxWidth] ga sig'maydigan chiziqchali so'zlarni
  /// chiziqchadan keyin bo'ladi (`\n`). Bo'laklar chapdan o'ngga yig'iladi:
  /// keyingisi shu qatorga sig'sa — birga qoladi ("a-b-c" → "a-b-" / "c").
  /// Sig'adigan so'z va chiziqchasiz matn o'zgarmaydi.
  static String breakHyphens(
    String text,
    TextStyle style, {
    required TextScaler scaler,
    required TextDirection direction,
    required double maxWidth,
  }) {
    if (!text.contains('-') || !maxWidth.isFinite || maxWidth <= 0) return text;
    final painter = TextPainter(textDirection: direction, textScaler: scaler, maxLines: 1);
    double width(String s) {
      painter
        ..text = TextSpan(text: s, style: style)
        ..layout();
      return painter.width;
    }

    final out = text.splitMapJoin(
      _word,
      onMatch: (m) {
        final word = m[0]!;
        if (!_innerHyphen.hasMatch(word) || width(word) <= maxWidth) return word;
        // Bo'laklar: har biri o'z chiziqchasi bilan tugaydi (oxirgisidan tashqari).
        final parts = <String>[];
        var start = 0;
        for (final h in _innerHyphen.allMatches(word)) {
          parts.add(word.substring(start, h.end));
          start = h.end;
        }
        parts.add(word.substring(start));
        final lines = <String>[];
        var line = parts.first;
        for (final part in parts.skip(1)) {
          if (width(line + part) <= maxWidth) {
            line += part;
          } else {
            lines.add(line);
            line = part;
          }
        }
        lines.add(line);
        return lines.join('\n');
      },
      onNonMatch: (s) => s,
    );
    painter.dispose();
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, c) {
        final scaler = MediaQuery.textScalerOf(context);
        final direction = Directionality.of(context);
        final shown = breakHyphens(text, effective, scaler: scaler, direction: direction, maxWidth: c.maxWidth);
        final k = FitText.fit(
          shown,
          effective,
          scaler: scaler,
          direction: direction,
          maxWidth: c.maxWidth,
          minScale: minScale,
        ).scale;
        return Text(
          shown,
          textAlign: textAlign,
          style: FitText.scaled(effective, k),
          semanticsLabel: shown == text ? null : text,
        );
      },
    );
  }
}
