import 'dart:math' as math;
import 'dart:typed_data';

import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_image_ops.dart';

/// O'chirg'ich rangi — o'chiriladigan joy atrofidagi qog'oz rangi
/// (CamScanner'dagi "aqlli o'chirish"ning sodda va oldindan bilinadigan
/// turi): belgi chegarasi atrofidagi halqadan har kanalning 85-foiz qiymati
/// (yozuv to'q — hisobga kirmaydi, qog'oz qoladi). Halqa sahifadan tashqarida
/// qolsa — butun sahifa bo'yicha.
///
/// Ekranda (jonli ko'rinish piksellari) ham, fon isolate'da (to'liq o'lcham)
/// ham shu funksiya — rang bir xil chiqadi. Sof Dart.
abstract final class ScanPaperColor {
  /// Halqa eni — sahifa eni ulushida.
  static const ring = 0.025;

  /// [box] (0…1) atrofidagi qog'oz rangi, `0xFFRRGGBB`.
  static int around(ScanPixels px, ScanBox box) {
    final w = px.width, h = px.height;
    if (w <= 0 || h <= 0) return 0xFFFFFFFF;
    final m = math.max(2.0, ring * w);
    final il = (box.left * w).floor(), ir = (box.right * w).ceil();
    final it = (box.top * h).floor(), ib = (box.bottom * h).ceil();
    final ol = math.max(0, il - m.round()), or = math.min(w, ir + m.round());
    final ot = math.max(0, it - m.round()), ob = math.min(h, ib + m.round());
    final hist = Int32List(256 * 3);
    // Ko'pi bilan ~24 ming nuqta (katta belgida ham tez).
    final area = math.max(1, (or - ol) * (ob - ot));
    final step = math.max(1, math.sqrt(area / 24000).floor());
    var n = 0;
    final d = px.data;
    final ch = px.channels;
    for (var y = ot; y < ob; y += step) {
      final inY = y >= it && y < ib;
      for (var x = ol; x < or; x += step) {
        if (inY && x >= il && x < ir) continue;
        final i = (y * w + x) * ch;
        hist[d[i]]++;
        hist[256 + d[i + 1]]++;
        hist[512 + d[i + 2]]++;
        n++;
      }
    }
    if (n < 16) return page(px);
    return _pick(hist, n);
  }

  /// Butun sahifaning qog'oz rangi (90-foiz).
  static int page(ScanPixels px) {
    final w = px.width, h = px.height;
    if (w <= 0 || h <= 0) return 0xFFFFFFFF;
    final hist = Int32List(256 * 3);
    final step = math.max(1, math.sqrt(w * h / 40000).floor());
    var n = 0;
    final d = px.data;
    final ch = px.channels;
    for (var y = 0; y < h; y += step) {
      for (var x = 0; x < w; x += step) {
        final i = (y * w + x) * ch;
        hist[d[i]]++;
        hist[256 + d[i + 1]]++;
        hist[512 + d[i + 2]]++;
        n++;
      }
    }
    return _pick(hist, n, share: 0.9);
  }

  static int _pick(Int32List hist, int n, {double share = 0.85}) {
    final target = math.max(1, (n * share).ceil());
    var out = 0xFF000000;
    for (var c = 0; c < 3; c++) {
      var cum = 0, v = 255;
      for (var k = 0; k < 256; k++) {
        cum += hist[c * 256 + k];
        if (cum >= target) {
          v = k;
          break;
        }
      }
      out |= v << (16 - c * 8);
    }
    return out;
  }

  /// Rangga yorqinlik va kontrast (filtrdan keyingi sozlash) — ekranda rang
  /// matritsasi qilgan ishning o'zi.
  static int toned(int argb, ScanAdjust adjust) {
    if (!adjust.hasTone) return argb;
    final r = adjust.tone((argb >> 16) & 0xFF), g = adjust.tone((argb >> 8) & 0xFF), b = adjust.tone(argb & 0xFF);
    return 0xFF000000 | (r << 16) | (g << 8) | b;
  }
}
