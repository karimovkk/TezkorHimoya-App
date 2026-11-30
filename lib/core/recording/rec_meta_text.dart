import 'package:material_ui/material_ui.dart';

/// "18:05 · 31:14 · 57.2 MB" kabi bo'laklar qatori: bo'laklar qatorga
/// sig'guncha " · " bilan qo'shiladi, sig'magani keyingi qatordan boshlanadi
/// (tor ekran, katta matn). Qator boshida yoki oxirida yolg'iz "·" qolmaydi;
/// uzun bo'lak o'zi o'raladi (hajmda son va birlik bo'linmaydi —
/// `RecordingText.size`).
class RecMetaText extends StatelessWidget {
  const RecMetaText(this.parts, {super.key, this.style, this.textAlign = TextAlign.start});

  final List<String> parts;
  final TextStyle? style;
  final TextAlign textAlign;

  static const _separator = ' · ';

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final p in parts)
        if (p.trim().isNotEmpty) p.trim(),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final effective = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        bool fits(String text) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: effective),
            textDirection: direction,
            textScaler: scaler,
            maxLines: 1,
          )..layout(maxWidth: c.maxWidth);
          final ok = !painter.didExceedMaxLines;
          painter.dispose();
          return ok;
        }

        // Bo'laklar qatorlarga ketma-ket joylanadi: sig'guncha " · " bilan.
        final lines = <String>[];
        var current = '';
        for (final p in items) {
          final candidate = current.isEmpty ? p : '$current$_separator$p';
          if (current.isEmpty || fits(candidate)) {
            current = candidate;
          } else {
            lines.add(current);
            current = p;
          }
        }
        lines.add(current);
        if (lines.length == 1) return Text(lines.single, style: style, textAlign: textAlign);
        final cross = switch (textAlign) {
          TextAlign.center => CrossAxisAlignment.center,
          TextAlign.right || TextAlign.end => CrossAxisAlignment.end,
          _ => CrossAxisAlignment.start,
        };
        return Column(
          crossAxisAlignment: cross,
          children: [for (final line in lines) Text(line, style: style, textAlign: textAlign)],
        );
      },
    );
  }
}
