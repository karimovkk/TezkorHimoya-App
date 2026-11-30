import 'dart:math' as math;
import 'dart:typed_data';

import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_mark_geometry.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_paper_color.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_image_ops.dart';

/// Tayyor rasm bo'lagi (imzo PNG'si yoki asosiy isolate'da chizilgan matn):
/// `rgba` — oddiy (premultiply qilinmagan) alfa bilan, satrma-satr.
/// [fontPx] — matn shu shrift o'lchamida chizilgan (imzoda 0).
final class ScanRaster {
  const ScanRaster(this.width, this.height, this.rgba, {this.fontPx = 0});

  final int width;
  final int height;
  final Uint8List rgba;
  final double fontPx;
}

/// Belgilarni piksellarga "pishirish" (PDF va JPG uchun, fon isolate'da):
/// qalam va ramka — yumshoq chetli (antialias) chiziqlar; marker — ostidagi
/// rang bilan ko'paytiriladi (yozuv to'q qoladi); o'chirg'ich — atrofidagi
/// qog'oz rangida ([ScanPaperColor]); matn, imzo va suv belgisi — tayyor
/// rasm bo'lagi burib, kattalashtirib, ikki chiziqli (bilinear) o'qish bilan.
/// Ekrandagi ko'rinish ham xuddi shu geometriya bilan chiziladi.
///
/// Sof Dart; har chiziq uchun faqat o'z chegarasidagi qamrov niqobi.
abstract final class ScanMarkBurner {
  /// Marker quyuqligi (ekrandagi bilan bir xil).
  static const markerAlpha = 0.5;

  /// [marks] tartibda, keyin suv belgisi. Matn bo'laklari — [texts] (belgi id →),
  /// imzolar — [signs] (fayl yo'li →); bo'lagi yo'q belgi tashlanadi.
  static void burn(
    ScanPixels px, {
    List<ScanMark> marks = const [],
    ScanWatermark? watermark,
    Map<int, ScanRaster> texts = const {},
    ScanRaster? watermarkText,
    Map<String, ScanRaster> signs = const {},
  }) {
    final w = px.width.toDouble(), h = px.height.toDouble();
    if (w <= 0 || h <= 0) return;
    // O'chirg'ich ranglari belgilar chizilishidan OLDIN (ekranda ham shunday).
    final papers = <int, int>{
      for (final m in marks)
        if (scanMarkErases(m)) m.id: ScanPaperColor.around(px, m.boundsOn(h / w)),
    };
    for (final m in marks) {
      switch (m) {
        case ScanStroke s:
          final line = ScanMarkGeometry.flatten(s.points, w, h, step: 2);
          final segs = <(double, double, double, double)>[
            for (var i = 0; i + 3 < line.length; i += 2) (line[i], line[i + 1], line[i + 2], line[i + 3]),
          ];
          final r = math.max(0.5, s.width * w / 2);
          switch (s.kind) {
            case ScanStrokeKind.pen:
              _capsules(px, segs, r, s.argb, 1, _Mode.normal);
            case ScanStrokeKind.marker:
              _capsules(px, segs, r, s.argb, markerAlpha, _Mode.multiply);
            case ScanStrokeKind.erase:
              _capsules(px, segs, r, papers[s.id] ?? 0xFFFFFFFF, 1, _Mode.normal);
          }
        case ScanShape s:
          final ax = s.x0 * w, ay = s.y0 * h, bx = s.x1 * w, by = s.y1 * h;
          final r = math.max(0.5, s.width * w / 2);
          switch (s.kind) {
            case ScanShapeKind.rect:
              _capsules(px, ScanMarkGeometry.rect(ax, ay, bx, by), r, s.argb, 1, _Mode.normal);
            case ScanShapeKind.arrow:
              _capsules(px, ScanMarkGeometry.arrow(ax, ay, bx, by, r * 2, w), r, s.argb, 1, _Mode.normal);
            case ScanShapeKind.eraseRect:
              _fillRect(px, ax, ay, bx, by, papers[s.id] ?? 0xFFFFFFFF);
          }
        case ScanTextMark t:
          final raster = texts[t.id];
          if (raster == null || raster.fontPx <= 0) continue;
          stamp(px, raster, cx: t.cx * w, cy: t.cy * h, scale: t.size * w / raster.fontPx, angle: t.angle);
        case ScanSignMark s:
          final raster = signs[s.path];
          if (raster == null || raster.width <= 0) continue;
          stamp(
            px,
            raster,
            cx: s.cx * w,
            cy: s.cy * h,
            scale: s.width * w / raster.width,
            angle: s.angle,
            tint: s.tint,
          );
      }
    }
    final wm = watermark;
    final raster = watermarkText;
    if (wm != null && !wm.isEmpty && raster != null && raster.fontPx > 0) {
      final scale = wm.size * w / raster.fontPx;
      if (wm.tiled) {
        for (final (x, y) in ScanMarkGeometry.tiles(w, h, raster.width * scale, raster.height * scale, wm.angle)) {
          stamp(px, raster, cx: x, cy: y, scale: scale, angle: wm.angle, opacity: wm.opacity);
        }
      } else {
        stamp(px, raster, cx: wm.cx * w, cy: wm.cy * h, scale: scale, angle: wm.angle, opacity: wm.opacity);
      }
    }
  }

  /// Yumaloq uchli kesmalar ([segs]) — bitta qamrov niqobi bilan (ustma-ust
  /// tushgan joy ikki marta bo'yalmaydi), so'ng [mode] bilan aralashtiriladi.
  static void _capsules(
    ScanPixels px,
    List<(double, double, double, double)> segs,
    double r,
    int argb,
    double alpha,
    _Mode mode,
  ) {
    if (segs.isEmpty) return;
    final w = px.width, h = px.height;
    var l = double.infinity, t = double.infinity, rr = -double.infinity, b = -double.infinity;
    for (final (x0, y0, x1, y1) in segs) {
      l = math.min(l, math.min(x0, x1));
      rr = math.max(rr, math.max(x0, x1));
      t = math.min(t, math.min(y0, y1));
      b = math.max(b, math.max(y0, y1));
    }
    final pad = r + 1;
    final bl = math.max(0, (l - pad).floor()), br = math.min(w, (rr + pad).ceil());
    final bt = math.max(0, (t - pad).floor()), bb = math.min(h, (b + pad).ceil());
    if (bl >= br || bt >= bb) return;
    final mw = br - bl;
    final mask = Uint8List(mw * (bb - bt));
    for (final (x0, y0, x1, y1) in segs) {
      final sl = math.max(bl, (math.min(x0, x1) - pad).floor()), sr = math.min(br, (math.max(x0, x1) + pad).ceil());
      final st = math.max(bt, (math.min(y0, y1) - pad).floor()), sb = math.min(bb, (math.max(y0, y1) + pad).ceil());
      final dx = x1 - x0, dy = y1 - y0;
      final len2 = dx * dx + dy * dy;
      final inv = len2 <= 1e-12 ? 0.0 : 1 / len2;
      for (var y = st; y < sb; y++) {
        final py = y + 0.5;
        final row = (y - bt) * mw - bl;
        for (var x = sl; x < sr; x++) {
          final pxx = x + 0.5;
          var k = ((pxx - x0) * dx + (py - y0) * dy) * inv;
          if (k < 0) {
            k = 0;
          } else if (k > 1) {
            k = 1;
          }
          final qx = x0 + k * dx - pxx, qy = y0 + k * dy - py;
          final cov = r + 0.5 - math.sqrt(qx * qx + qy * qy);
          if (cov <= 0) continue;
          final v = cov >= 1 ? 255 : (cov * 255).round();
          final j = row + x;
          if (v > mask[j]) mask[j] = v;
        }
      }
    }
    final d = px.data;
    final ch = px.channels;
    final cr = (argb >> 16) & 0xFF, cg = (argb >> 8) & 0xFF, cb = argb & 0xFF;
    final a256 = (alpha * 256).round();
    for (var y = bt; y < bb; y++) {
      final row = (y - bt) * mw;
      var i = (y * w + bl) * ch;
      for (var x = 0; x < mw; x++, i += ch) {
        final m = mask[row + x];
        if (m == 0) continue;
        final a = (m * a256) >> 8; // 0…256
        if (mode == _Mode.multiply) {
          // dst · (1 − a + a·c/255)
          d[i] = (d[i] * (65280 - a * (255 - cr))) ~/ 65280;
          d[i + 1] = (d[i + 1] * (65280 - a * (255 - cg))) ~/ 65280;
          d[i + 2] = (d[i + 2] * (65280 - a * (255 - cb))) ~/ 65280;
        } else {
          d[i] += ((cr - d[i]) * a) ~/ 256;
          d[i + 1] += ((cg - d[i + 1]) * a) ~/ 256;
          d[i + 2] += ((cb - d[i + 2]) * a) ~/ 256;
        }
      }
    }
  }

  /// To'rtburchakni [argb] bilan to'ldiradi (chetlari pikselning qoplangan ulushi bilan).
  static void _fillRect(ScanPixels px, double ax, double ay, double bx, double by, int argb) {
    final w = px.width, h = px.height;
    final l = math.min(ax, bx), r = math.max(ax, bx), t = math.min(ay, by), b = math.max(ay, by);
    final x0 = math.max(0, l.floor()), x1 = math.min(w, r.ceil());
    final y0 = math.max(0, t.floor()), y1 = math.min(h, b.ceil());
    final d = px.data;
    final ch = px.channels;
    final cr = (argb >> 16) & 0xFF, cg = (argb >> 8) & 0xFF, cb = argb & 0xFF;
    for (var y = y0; y < y1; y++) {
      final cy = (math.min(y + 1.0, b) - math.max(y.toDouble(), t)).clamp(0.0, 1.0);
      var i = (y * w + x0) * ch;
      for (var x = x0; x < x1; x++, i += ch) {
        final cx = (math.min(x + 1.0, r) - math.max(x.toDouble(), l)).clamp(0.0, 1.0);
        final a = (cx * cy * 256).round();
        if (a <= 0) continue;
        d[i] += ((cr - d[i]) * a) ~/ 256;
        d[i + 1] += ((cg - d[i + 1]) * a) ~/ 256;
        d[i + 2] += ((cb - d[i + 2]) * a) ~/ 256;
      }
    }
  }

  /// Rasm bo'lagini [cx], [cy] markazga, [scale] marta kattalashtirib va
  /// [angle] ga burib qo'yadi; [opacity] — umumiy quyuqlik, [tint] — rangini
  /// almashtirish (alfasi o'zi).
  static void stamp(
    ScanPixels px,
    ScanRaster raster, {
    required double cx,
    required double cy,
    required double scale,
    double angle = 0,
    double opacity = 1,
    int? tint,
  }) {
    final rw = raster.width, rh = raster.height;
    if (scale <= 0 || rw <= 0 || rh <= 0 || opacity <= 0) return;
    final w = px.width, h = px.height;
    final c = math.cos(angle), s = math.sin(angle);
    final hw = rw * scale / 2, hh = rh * scale / 2;
    final ex = (hw * c).abs() + (hh * s).abs(), ey = (hw * s).abs() + (hh * c).abs();
    final x0 = math.max(0, (cx - ex).floor()), x1 = math.min(w, (cx + ex).ceil() + 1);
    final y0 = math.max(0, (cy - ey).floor()), y1 = math.min(h, (cy + ey).ceil() + 1);
    if (x0 >= x1 || y0 >= y1) return;
    final inv = 1 / scale;
    final src = raster.rgba;
    final d = px.data;
    final ch = px.channels;
    final tr = tint == null ? 0 : (tint >> 16) & 0xFF;
    final tg = tint == null ? 0 : (tint >> 8) & 0xFF;
    final tb = tint == null ? 0 : tint & 0xFF;
    final op = (opacity.clamp(0.0, 1.0) * 256).round();
    // Ekran nuqtasi → bo'lak nuqtasi (piksel markazlari): teskari burish.
    final du = c * inv, dv = -s * inv;
    for (var y = y0; y < y1; y++) {
      final dy = y + 0.5 - cy;
      final dx = x0 + 0.5 - cx;
      var u = (dx * c + dy * s) * inv + rw / 2 - 0.5;
      var v = (-dx * s + dy * c) * inv + rh / 2 - 0.5;
      var i = (y * w + x0) * ch;
      for (var x = x0; x < x1; x++, i += ch, u += du, v += dv) {
        if (u <= -1 || v <= -1 || u >= rw || v >= rh) continue;
        final ux = u.floor(), vy = v.floor();
        final fx = u - ux, fy = v - vy;
        var a = 0.0, r = 0.0, g = 0.0, b = 0.0;
        for (var k = 0; k < 4; k++) {
          final sx = ux + (k & 1), sy = vy + (k >> 1);
          if (sx < 0 || sy < 0 || sx >= rw || sy >= rh) continue;
          final wgt = ((k & 1) == 0 ? 1 - fx : fx) * ((k >> 1) == 0 ? 1 - fy : fy);
          if (wgt <= 0) continue;
          final j = (sy * rw + sx) * 4;
          final sa = src[j + 3] * wgt;
          if (sa <= 0) continue;
          a += sa;
          r += src[j] * sa;
          g += src[j + 1] * sa;
          b += src[j + 2] * sa;
        }
        if (a <= 0.5) continue;
        final alpha = ((a * op) / 255).round(); // 0…256
        if (alpha <= 0) continue;
        final cr = tint == null ? (r / a).round() : tr;
        final cg = tint == null ? (g / a).round() : tg;
        final cb = tint == null ? (b / a).round() : tb;
        d[i] += ((cr - d[i]) * alpha) ~/ 256;
        d[i + 1] += ((cg - d[i + 1]) * alpha) ~/ 256;
        d[i + 2] += ((cb - d[i + 2]) * alpha) ~/ 256;
      }
    }
  }
}

enum _Mode { normal, multiply }
