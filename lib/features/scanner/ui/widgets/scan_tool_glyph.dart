import 'package:material_ui/material_ui.dart';

/// Skaner asboblarining o'z belgilari (Phosphor'da mosi yo'q): kod bilan
/// chiziladi — har o'lchamda tiniq, bir rangli, Phosphor "regular" chizig'i
/// qalinligida (24 pt da 1,5).
enum ScanGlyph {
  /// Filtrlar: bir-birini kesib o'tgan uchta doira.
  filter,

  /// Matnni olish: skanerlash ramkasi ichida "T".
  text,
}

class ScanGlyphIcon extends StatelessWidget {
  const ScanGlyphIcon(this.glyph, {super.key, required this.color, this.size = 24});

  final ScanGlyph glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _GlyphPainter(glyph, color)),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color);

  final ScanGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.0625
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (glyph) {
      case ScanGlyph.filter:
        final r = s * 0.235;
        for (final c in [Offset(s * 0.5, s * 0.36), Offset(s * 0.36, s * 0.6), Offset(s * 0.64, s * 0.6)]) {
          canvas.drawCircle(c, r, stroke);
        }
      case ScanGlyph.text:
        final a = s * 0.14, b = s * 0.86, l = s * 0.2;
        final frame = Path()
          ..moveTo(a, a + l)
          ..lineTo(a, a)
          ..lineTo(a + l, a)
          ..moveTo(b - l, a)
          ..lineTo(b, a)
          ..lineTo(b, a + l)
          ..moveTo(b, b - l)
          ..lineTo(b, b)
          ..lineTo(b - l, b)
          ..moveTo(a + l, b)
          ..lineTo(a, b)
          ..lineTo(a, b - l);
        canvas.drawPath(frame, stroke);
        final t = Path()
          ..moveTo(s * 0.36, s * 0.37)
          ..lineTo(s * 0.64, s * 0.37)
          ..moveTo(s * 0.5, s * 0.37)
          ..lineTo(s * 0.5, s * 0.65);
        canvas.drawPath(t, stroke);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.glyph != glyph || old.color != color;
}
