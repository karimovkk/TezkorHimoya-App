import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_image_ops.dart';

// Skan sahifasi piksel amallari (CamScanner'dagidek tahrir, 2026-11-24):
// perspektiva, kichraytirish, burish va filtrlar — kichik rasmlarda.

/// [w]×[h] rasm: har piksel [fill] (x, y) → (r, g, b).
ScanPixels _image(int w, int h, (int, int, int) Function(int x, int y) fill, {int channels = 3}) {
  final d = Uint8List(w * h * channels);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final (r, g, b) = fill(x, y);
      final i = (y * w + x) * channels;
      d[i] = r;
      d[i + 1] = g;
      d[i + 2] = b;
      if (channels == 4) d[i + 3] = 255;
    }
  }
  return ScanPixels(w, h, channels, d);
}

(int, int, int) _at(ScanPixels p, int x, int y) {
  final i = (y * p.width + x) * p.channels;
  return (p.data[i], p.data[i + 1], p.data[i + 2]);
}

/// Hujjat: sarg'ish qog'oz, [light] — x bo'ylab yorug'lik (soya), har 10-satrda qora "yozuv".
ScanPixels _document({int w = 240, int h = 320, double Function(int x)? light, int channels = 3}) =>
    _image(w, h, (x, y) {
      final k = light?.call(x) ?? 1.0;
      final text = y % 10 < 3 && x > 20 && x < w - 20 && y > 20 && y < h - 20;
      if (text) return ((40 * k).round(), (40 * k).round(), (44 * k).round());
      return ((232 * k).round(), (222 * k).round(), (186 * k).round());
    }, channels: channels);

bool _isText(int x, int y, int w, int h) => y % 10 < 3 && x > 20 && x < w - 20 && y > 20 && y < h - 20;

void main() {
  group('homography', () {
    const quad = [30.0, 20.0, 170.0, 40.0, 190.0, 160.0, 10.0, 140.0];

    test('unit square corners go exactly to the quad corners', () {
      final h = ScanHomography.fromQuad(quad);
      for (final (u, v, i) in [(0.0, 0.0, 0), (1.0, 0.0, 2), (1.0, 1.0, 4), (0.0, 1.0, 6)]) {
        final (x, y) = h.map(u, v);
        expect(x, closeTo(quad[i], 1e-9));
        expect(y, closeTo(quad[i + 1], 1e-9));
      }
    });

    test('the centre is where the diagonals cross (true perspective, not a bilinear blend)', () {
      final h = ScanHomography.fromQuad(quad);
      final (cx, cy) = h.map(0.5, 0.5);
      // Diagonallar kesishmasi: tl→br va tr→bl.
      double cross(double ax, double ay, double bx, double by) => ax * by - ay * bx;
      final px = quad[0], py = quad[1], rx = quad[4] - px, ry = quad[5] - py;
      final qx = quad[2], qy = quad[3], sx = quad[6] - qx, sy = quad[7] - qy;
      final t = cross(qx - px, qy - py, sx, sy) / cross(rx, ry, sx, sy);
      expect(cx, closeTo(px + t * rx, 1e-6));
      expect(cy, closeTo(py + t * ry, 1e-6));
      // Ikki chiziqli aralashma boshqa joy beradi (to'g'rilash noto'g'ri bo'lardi).
      final bilinear = (quad[0] + quad[2] + quad[4] + quad[6]) / 4;
      expect((cx - bilinear).abs(), greaterThan(0.5));
    });

    test('a parallelogram is a plain affine map', () {
      final h = ScanHomography.fromQuad([0, 0, 100, 10, 120, 60, 20, 50]);
      expect(h.g, 0);
      expect(h.h, 0);
      final (x, y) = h.map(0.5, 0.5);
      expect(x, closeTo(60, 1e-9));
      expect(y, closeTo(30, 1e-9));
    });
  });

  group('warp', () {
    test('an axis-aligned quad is a plain crop', () {
      final src = _image(60, 40, (x, y) => (x * 4, y * 6, 128));
      // Piksel chegaralari bo'yicha: x 10…40, y 5…35.
      final out = ScanImageOps.warp(src, [10, 5, 40, 5, 40, 35, 10, 35], 30, 30);
      expect(out.width, 30);
      expect(out.height, 30);
      for (final (x, y) in [(0, 0), (15, 15), (29, 29), (7, 22)]) {
        final (r, g, b) = _at(out, x, y);
        expect(r, closeTo((10 + x) * 4, 1), reason: '($x,$y) red');
        expect(g, closeTo((5 + y) * 6, 1), reason: '($x,$y) green');
        expect(b, 128);
      }
    });

    test('a tilted paper on a dark table becomes a straight white page', () {
      // Qog'oz — perspektivada to'rtburchak (ichi oq, tashqarisi to'q).
      const quad = [40.0, 30.0, 260.0, 50.0, 280.0, 290.0, 20.0, 270.0];
      bool inside(double x, double y) {
        bool left(double ax, double ay, double bx, double by) => (bx - ax) * (y - ay) - (by - ay) * (x - ax) >= 0;
        return left(quad[0], quad[1], quad[2], quad[3]) &&
            left(quad[2], quad[3], quad[4], quad[5]) &&
            left(quad[4], quad[5], quad[6], quad[7]) &&
            left(quad[6], quad[7], quad[0], quad[1]);
      }

      final src = _image(300, 320, (x, y) => inside(x + 0.5, y + 0.5) ? (250, 250, 250) : (30, 20, 15));
      final size = ScanImageOps.warpSize(quad);
      final out = ScanImageOps.warp(src, quad, size.width, size.height);
      var white = 0;
      for (var i = 0; i < out.data.length; i += 3) {
        if (out.data[i] > 200) white++;
      }
      expect(white / (out.width * out.height), greaterThan(0.97));
    });

    test('RGBA sources stay opaque', () {
      final src = _image(20, 20, (x, y) => (200, 100, 50), channels: 4);
      final out = ScanImageOps.warp(src, [0, 0, 20, 0, 20, 20, 0, 20], 10, 10);
      expect(out.channels, 4);
      expect(out.data[3], 255);
      expect(out.data[out.data.length - 1], 255);
    });

    test('size: the longer of opposite sides, capped at the long side limit', () {
      expect(ScanImageOps.warpSize([0, 0, 100, 0, 100, 50, 0, 50]), (width: 100, height: 50));
      expect(ScanImageOps.warpSize([0, 0, 100, 0, 120, 80, 0, 60]).height, greaterThanOrEqualTo(80));
      final big = ScanImageOps.warpSize([0, 0, 5000, 0, 5000, 2500, 0, 2500], maxSide: 2500);
      expect(big, (width: 2500, height: 1250));
    });
  });

  group('downscale and rotate', () {
    test('downscale averages blocks and keeps the aspect', () {
      final src = _image(100, 50, (x, y) => (x.isEven ? 200 : 100, 60, 0));
      final out = ScanImageOps.downscale(src, 50);
      expect((out.width, out.height), (50, 25));
      final (r, g, b) = _at(out, 7, 3);
      expect(r, closeTo(150, 1));
      expect(g, 60);
      expect(b, 0);
      expect(identical(ScanImageOps.downscale(src, 200), src), isTrue, reason: 'small enough already');
      final small = ScanImageOps.downscale(src, 20);
      expect((small.width, small.height), (20, 10));
    });

    test('rotate: a quarter turn clockwise; four turns change nothing', () {
      final src = _image(2, 3, (x, y) => (x * 100, y * 100, 7));
      final r1 = ScanImageOps.rotate(src, 1);
      expect((r1.width, r1.height), (3, 2));
      // Chap yuqori → o'ng yuqori; chap past → chap yuqori.
      expect(_at(r1, 2, 0), _at(src, 0, 0));
      expect(_at(r1, 0, 0), _at(src, 0, 2));
      final r2 = ScanImageOps.rotate(src, 2);
      expect(_at(r2, 0, 0), _at(src, 1, 2));
      final r3 = ScanImageOps.rotate(src, 3);
      expect(_at(r3, 0, 1), _at(src, 0, 0));
      expect(identical(ScanImageOps.rotate(src, 4), src), isTrue);
    });
  });

  group('filters', () {
    test('«Asl» changes nothing', () {
      final p = _document();
      final before = Uint8List.fromList(p.data);
      ScanImageOps.apply(p, ScanFilter.original);
      expect(p.data, before);
    });

    test('«Avto»: yellowish paper turns white, the text stays dark', () {
      final p = _document();
      ScanImageOps.apply(p, ScanFilter.auto);
      final (r, g, b) = _at(p, 5, 5);
      expect([r, g, b], everyElement(greaterThanOrEqualTo(245)));
      final (tr, tg, tb) = _at(p, 60, 31);
      expect(_isText(60, 31, p.width, p.height), isTrue);
      expect([tr, tg, tb], everyElement(lessThanOrEqualTo(60)));
    });

    test('«Avto» barely touches a page that is already clean', () {
      final p = _image(100, 100, (x, y) => y % 10 < 3 ? (0, 0, 0) : (255, 255, 255));
      ScanImageOps.apply(p, ScanFilter.auto);
      expect(_at(p, 5, 5), (255, 255, 255));
      expect(_at(p, 5, 1), (0, 0, 0));
    });

    test('«Yorqin»: the shadowed half is as white as the lit one; text stays dark; colour stays', () {
      final p = _document(light: (x) => x < 120 ? 1.0 : 0.62);
      ScanImageOps.apply(p, ScanFilter.bright);
      final (lr, lg, lb) = _at(p, 8, 8);
      final (sr, sg, sb) = _at(p, 230, 8);
      expect([lr, lg, lb, sr, sg, sb], everyElement(greaterThanOrEqualTo(235)), reason: 'both halves are white paper');
      final (tr, _, _) = _at(p, 180, 31);
      expect(tr, lessThan(90), reason: 'text in the shadow is still dark');

      final stamp = _image(120, 120, (x, y) => x > 40 && x < 60 ? (40, 80, 200) : (240, 240, 240));
      ScanImageOps.apply(stamp, ScanFilter.bright);
      final (r, g, b) = _at(stamp, 50, 60);
      expect(b, greaterThan(r + 60), reason: 'a blue stamp stays blue');
      expect(b, greaterThan(g));
    });

    test('«Kulrang»: every pixel is grey', () {
      final p = _document();
      ScanImageOps.apply(p, ScanFilter.gray);
      for (var i = 0; i < p.data.length; i += 3) {
        expect(p.data[i], p.data[i + 1]);
        expect(p.data[i], p.data[i + 2]);
      }
    });

    test('«Oq-qora»: clean black text on white paper, even under a shadow (adaptive threshold)', () {
      final p = _document(light: (x) => 0.55 + 0.45 * (1 - x / 240));
      ScanImageOps.apply(p, ScanFilter.bw);
      var extremes = 0;
      var wrong = 0;
      for (var y = 0; y < p.height; y++) {
        for (var x = 0; x < p.width; x++) {
          final (v, g, b) = _at(p, x, y);
          expect(v, g);
          expect(v, b);
          if (v < 20 || v > 235) extremes++;
          if (_isText(x, y, p.width, p.height) ? v > 128 : v < 128) wrong++;
        }
      }
      final n = p.width * p.height;
      expect(extremes / n, greaterThan(0.9));
      expect(wrong / n, lessThan(0.02), reason: 'the shadowed paper does not turn black');
    });

    test('filters work on RGBA previews and leave alpha alone', () {
      for (final f in ScanFilter.values) {
        final p = _document(w: 120, h: 160, channels: 4);
        ScanImageOps.apply(p, f);
        expect(p.data[3], 255, reason: '$f');
      }
    });

    test('tiny and flat images do not break', () {
      for (final f in ScanFilter.values) {
        final one = _image(1, 1, (_, _) => (10, 20, 30));
        ScanImageOps.apply(one, f);
        final black = _image(16, 16, (_, _) => (0, 0, 0));
        ScanImageOps.apply(black, f);
        final white = _image(16, 16, (_, _) => (255, 255, 255));
        ScanImageOps.apply(white, f);
        expect(_at(white, 8, 8).$1, greaterThan(200), reason: '$f keeps white paper white');
      }
    });
  });
}
