import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_mark_burner.dart';

/// Matn belgilari va suv belgisi shrifti — ekranda ham, PDF/JPG uchun
/// chizilganda ham AYNAN shu uslub (ko'rinish va natija bir xil).
abstract final class ScanMarkText {
  /// Matn belgisi: Inter (kirill va yangi lotin harflari bor).
  static TextStyle style(int argb, double fontPx) => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: const ['Onest'],
    fontWeight: FontWeight.w600,
    fontSize: fontPx,
    height: 1.25,
    color: Color(argb),
  );

  /// Suv belgisi: Onest, qalin, harflar biroz ochiq.
  static TextStyle watermark(int argb, double fontPx) => TextStyle(
    fontFamily: 'Onest',
    fontFamilyFallback: const ['Inter'],
    fontWeight: FontWeight.w800,
    fontSize: fontPx,
    height: 1.1,
    letterSpacing: fontPx * 0.06,
    color: Color(argb),
  );

  /// Markazlangan matn bloki (qatorlar o'rtada).
  static TextPainter layout(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  )..layout();

  /// Rasm bo'lagi chetidagi bo'sh joy (harf "dumlari" kesilmasin).
  static double pad(double fontPx) => (fontPx * 0.2).ceilToDouble();
}

/// Matnni rasm bo'lagiga aylantiradi (asosiy isolate'da — shrift dvigateli
/// shu yerda): fon isolate faqat tayyor piksellarni joylaydi. Testlarda soxtasi.
class ScanTextRasterizer {
  const ScanTextRasterizer();

  /// Bo'lakning eng katta tomoni (piksel).
  static const maxSide = 4000;

  Future<ScanRaster> text(String text, {required int argb, required double fontPx}) =>
      _render(text, (px) => ScanMarkText.style(argb, px), fontPx);

  Future<ScanRaster> watermark(String text, {required int argb, required double fontPx}) =>
      _render(text, (px) => ScanMarkText.watermark(argb, px), fontPx);

  Future<ScanRaster> _render(String text, TextStyle Function(double px) styleOf, double fontPx) async {
    var px = math.max(4.0, fontPx);
    var tp = ScanMarkText.layout(text, styleOf(px));
    var pad = ScanMarkText.pad(px);
    final longest = math.max(tp.width, tp.height) + pad * 2;
    if (longest > maxSide) {
      tp.dispose();
      px *= maxSide / longest;
      tp = ScanMarkText.layout(text, styleOf(px));
      pad = ScanMarkText.pad(px);
    }
    final w = math.max(1, (tp.width + pad * 2).ceil());
    final h = math.max(1, (tp.height + pad * 2).ceil());
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    // Markaz — bo'lak markazi (ekranda matn markazi belgining markazida).
    tp.paint(canvas, Offset((w - tp.width) / 2, (h - tp.height) / 2));
    tp.dispose();
    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    picture.dispose();
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      if (data == null) throw StateError('no pixels');
      return ScanRaster(w, h, data.buffer.asUint8List(), fontPx: px);
    } finally {
      image.dispose();
    }
  }
}

final scanTextRasterizerProvider = Provider<ScanTextRasterizer>((ref) => const ScanTextRasterizer());
