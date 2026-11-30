import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_mark_geometry.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_overlay.dart';

/// Tahrir qatlamini ekranda chizadi (saqlashda xuddi shu qatlam piksellarga
/// "pishiriladi" — `ScanMarkBurner`). Koordinatalar sahifa ulushida (0…1),
/// chiziq qalinligi va shrift — sahifa eni ulushida.
class ScanOverlayPainter extends CustomPainter {
  ScanOverlayPainter({required this.overlay, required this.signs, this.selected, this.selectColor});

  final ScanOverlay overlay;

  /// Imzo rasmlari (yo'l → rasm); yuklanmagani chizilmaydi.
  final Map<String, ui.Image> signs;
  final int? selected;
  final Color? selectColor;

  static const paper = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final wm = overlay.watermark;
    if (wm != null && !wm.isEmpty) _watermark(canvas, size, wm);
    for (final m in overlay.marks) {
      switch (m) {
        case ScanStroke s:
          _stroke(canvas, s, w, h);
        case ScanShape s:
          _shape(canvas, s, w, h);
        case ScanTextMark t:
          _text(canvas, t, w, h);
        case ScanSignMark s:
          _sign(canvas, s, w, h);
      }
    }
    final sel = selected == null ? null : overlay.markOf(selected!);
    if (sel != null) {
      final b = sel.boundsOn(h / w);
      final r = Rect.fromLTRB(b.left * w, b.top * h, b.right * w, b.bottom * h).inflate(6);
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = selectColor ?? const Color(0xFF0055F0);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), p);
    }
    canvas.restore();
  }

  void _stroke(Canvas canvas, ScanStroke s, double w, double h) {
    final pts = ScanMarkGeometry.flatten(s.points, w, h, step: 2);
    if (pts.isEmpty) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(1, s.width * w)
      ..isAntiAlias = true;
    switch (s.kind) {
      case ScanStrokeKind.pen:
        paint.color = Color(s.argb);
      case ScanStrokeKind.marker:
        paint
          ..color = Color(s.argb).withValues(alpha: 0.42)
          ..blendMode = BlendMode.multiply
          ..strokeCap = StrokeCap.square;
      case ScanStrokeKind.erase:
        paint.color = paper;
    }
    final path = Path()..moveTo(pts[0], pts[1]);
    for (var i = 2; i + 1 < pts.length; i += 2) {
      path.lineTo(pts[i], pts[i + 1]);
    }
    if (pts.length == 4 && pts[0] == pts[2] && pts[1] == pts[3]) {
      canvas.drawCircle(Offset(pts[0], pts[1]), paint.strokeWidth / 2, paint..style = PaintingStyle.fill);
      return;
    }
    canvas.drawPath(path, paint);
  }

  void _shape(Canvas canvas, ScanShape s, double w, double h) {
    final ax = s.x0 * w, ay = s.y0 * h, bx = s.x1 * w, by = s.y1 * h;
    if (s.kind == ScanShapeKind.eraseRect) {
      canvas.drawRect(Rect.fromPoints(Offset(ax, ay), Offset(bx, by)), Paint()..color = paper);
      return;
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1, s.width * w)
      ..color = Color(s.argb);
    final segs = s.kind == ScanShapeKind.arrow
        ? ScanMarkGeometry.arrow(ax, ay, bx, by, s.width * w, w)
        : ScanMarkGeometry.rect(ax, ay, bx, by);
    for (final (x0, y0, x1, y1) in segs) {
      canvas.drawLine(Offset(x0, y0), Offset(x1, y1), paint);
    }
  }

  static TextPainter textPainter(String text, Color color, double fontSize, {double opacity = 1}) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color.withValues(alpha: color.a * opacity),
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        height: 1.25,
        fontFamily: 'Inter',
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout();

  void _text(Canvas canvas, ScanTextMark t, double w, double h) {
    final tp = textPainter(t.text, Color(t.argb), math.max(4, t.size * w));
    canvas.save();
    canvas.translate(t.cx * w, t.cy * h);
    canvas.rotate(t.angle);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
    tp.dispose();
  }

  void _sign(Canvas canvas, ScanSignMark s, double w, double h) {
    final img = signs[s.path];
    if (img == null) return;
    final bw = s.width * w, bh = bw * s.aspect;
    canvas.save();
    canvas.translate(s.cx * w, s.cy * h);
    canvas.rotate(s.angle);
    final paint = Paint()..filterQuality = FilterQuality.medium;
    if (s.tint != null) paint.colorFilter = ColorFilter.mode(Color(s.tint!), BlendMode.srcIn);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: bw, height: bh),
      paint,
    );
    canvas.restore();
  }

  void _watermark(Canvas canvas, Size size, ScanWatermark wm) {
    final w = size.width, h = size.height;
    final tp = textPainter(wm.text, Color(wm.argb), math.max(6, wm.size * w), opacity: wm.opacity);
    void at(double x, double y) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(wm.angle);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    if (!wm.tiled) {
      at(wm.cx * w, wm.cy * h);
    } else {
      final stepX = tp.width + w * 0.12, stepY = tp.height * 3.2;
      var row = 0;
      for (var y = -stepY; y < h + stepY; y += stepY, row++) {
        for (var x = (row.isOdd ? stepX / 2 : 0) - stepX; x < w + stepX; x += stepX) {
          at(x, y);
        }
      }
    }
    tp.dispose();
  }

  @override
  bool shouldRepaint(ScanOverlayPainter old) =>
      old.overlay != overlay || old.selected != selected || old.signs.length != signs.length;
}
