import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_layout.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';

/// Bitta varaqni chizadi: o'lchangan matnlar hujjat nuqtalarida, varaq eni
/// ekrandagi o'lchamga moslab kichraytiriladi (matn vektor — kattalashtirilsa
/// ham xiralashmaydi). To'ldiriladigan joy — yumshoq ko'k fon va ingichka
/// chiziq ("chip"), yorlig'i qavssiz.
class DocPagePainter extends CustomPainter {
  const DocPagePainter(this.page, this.spec);

  final DocPage page;
  final DocPageSpec spec;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / spec.widthPt;
    canvas
      ..save()
      ..scale(k)
      ..clipRect(Offset.zero & Size(spec.widthPt, spec.heightPt))
      ..translate(spec.marginLeftPt, spec.marginTopPt);
    final rule = Paint()
      ..color = DocPalette.rule
      ..strokeWidth = 0.75
      ..style = PaintingStyle.stroke;
    for (final r in page.rules) {
      canvas.drawLine(r.from, r.to, rule);
    }
    final fill = Paint()..color = DocPalette.fieldFill;
    final underline = Paint()
      ..color = DocPalette.fieldRule
      ..strokeWidth = 0.7;
    for (final t in page.texts) {
      final origin = t.offset - Offset(0, t.from);
      final whole = t.from <= 0 && t.to >= t.painter.height;
      canvas.save();
      if (!whole) {
        // Oyna chegarasi aniq (qo'shni varaqdagi qatorlar ko'rinmasin); xatboshining
        // o'z boshi va oxirida — kichik zaxira (Ў, Й ustidagi belgilar, osilgan harflar).
        canvas.clipRect(
          Rect.fromLTRB(
            -spec.marginLeftPt,
            t.offset.dy - (t.from > 0 ? 0 : 4),
            spec.widthPt,
            t.offset.dy + t.height + (t.to < t.painter.height ? 0 : 4),
          ),
        );
      }
      for (final r in t.fields) {
        final boxes = t.painter.getBoxesForSelection(TextSelection(baseOffset: r.start, extentOffset: r.end));
        for (final b in boxes) {
          final rect = b.toRect().shift(origin);
          final box = Rect.fromLTRB(rect.left - 1.4, rect.top - 0.4, rect.right + 1.4, rect.bottom + 0.8);
          canvas
            ..drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(2.4)), fill)
            ..drawLine(box.bottomLeft, box.bottomRight, underline);
        }
      }
      t.painter.paint(canvas, origin);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(DocPagePainter old) => !identical(old.page, page) || old.spec != spec;
}
