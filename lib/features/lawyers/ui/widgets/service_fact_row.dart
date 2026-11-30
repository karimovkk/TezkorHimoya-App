import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Ma'lumot qatori: chapda nomi (ostida ixtiyoriy izoh), o'ngda qiymati.
/// Qiymat doim o'ng chetda turadi: nom bilan bir qatorga sig'sa — yonida
/// (nom kerak bo'lsa bir necha qatorga o'raladi), sig'masa (tor ekran, katta
/// matn) — nom ostida, yana o'ng chetda. Hech narsa kesilmaydi va so'z
/// o'rtasidan bo'linmaydi.
///
/// "Xizmat haqida" oynasi uchun.
class ServiceFactRow extends StatelessWidget {
  const ServiceFactRow({
    super.key,
    required this.label,
    required this.value,
    this.note = '',
    this.labelStyle,
    this.noteStyle,
    this.valueStyle,
  });

  final String label;
  final String value;

  /// Nom ostidagi izoh ('' — yo'q).
  final String note;
  final TextStyle? labelStyle;
  final TextStyle? noteStyle;
  final TextStyle? valueStyle;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    final label = base.merge(labelStyle);
    final note = base.merge(noteStyle);
    final value = base.merge(valueStyle);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    TextPainter measure(String text, TextStyle style) => TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
    )..layout();

    return LayoutBuilder(
      builder: (context, c) {
        // Yonma-yon: qiymat bir qatorda, nomning eng uzun so'zi ham qolgan joyga sig'adi.
        final v = measure(this.value, value);
        final l = measure(this.label, label);
        final n = this.note.isEmpty ? null : measure(this.note, note);
        final valueWidth = v.maxIntrinsicWidth;
        final word = math.max(l.minIntrinsicWidth, n?.minIntrinsicWidth ?? 0);
        v.dispose();
        l.dispose();
        n?.dispose();
        final inline = !c.hasBoundedWidth || valueWidth + _gap + word <= c.maxWidth;

        final left = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(this.label, style: label),
            if (this.note.isNotEmpty) Text(this.note, style: note),
          ],
        );
        final right = Text(this.value, style: value, textAlign: TextAlign.end);
        return MergeSemantics(
          child: inline
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(child: left),
                    const SizedBox(width: _gap),
                    right,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    left,
                    const SizedBox(height: 2),
                    Align(alignment: AlignmentDirectional.centerEnd, child: right),
                  ],
                ),
        );
      },
    );
  }
}
