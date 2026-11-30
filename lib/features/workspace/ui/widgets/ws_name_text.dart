import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';

/// Fayl yoki papka nomi: `_ . -` dan keyin ko'rinmas bo'linish joyi bilan
/// ([WorkspaceNames.breakable]) — uzun nom shu joylardan o'raladi. Eng uzun
/// bo'lak (bo'shliq yoki bo'linish joyigacha) kenglikka sig'masa — shrift
/// [minScale] gacha kichrayadi; "…" bilan hech qachon kesilmaydi.
///
/// `FitText` bu yerda yaramaydi: matn o'lchovi (`minIntrinsicWidth`) ko'rinmas
/// bo'linish joyini hisobga olmaydi va butun nomni bitta so'z deb kichraytirib
/// yuborardi (qator esa o'sha joydan to'g'ri bo'linadi).
class WsNameText extends StatelessWidget {
  const WsNameText(this.name, {super.key, required this.style, this.minScale = 0.7});

  final String name;
  final TextStyle style;
  final double minScale;

  @override
  Widget build(BuildContext context) {
    final text = WorkspaceNames.breakable(name);
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, c) {
        var k = 1.0;
        if (c.maxWidth.isFinite && c.maxWidth > 0) {
          final longest = longestPart(text, effective, MediaQuery.textScalerOf(context), Directionality.of(context));
          if (longest > c.maxWidth) k = math.max(minScale, c.maxWidth / longest * 0.99);
        }
        return Text(text, style: FitText.scaled(effective, k));
      },
    );
  }

  /// Bo'shliq va ko'rinmas bo'linish joylari orasidagi eng uzun bo'lak eni.
  static double longestPart(String text, TextStyle style, TextScaler scaler, TextDirection direction) {
    final painter = TextPainter(textDirection: direction, textScaler: scaler, maxLines: 1);
    var max = 0.0;
    for (final part in text.split(RegExp('[\\s​]+'))) {
      if (part.isEmpty) continue;
      painter
        ..text = TextSpan(text: part, style: style)
        ..layout();
      max = math.max(max, painter.width);
    }
    painter.dispose();
    return max;
  }
}
