import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_quad.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_crop_view.dart';

// Kesish to'rtburchagi va ekran ↔ rasm akslantirishi (burilgan sahifada ham).

void main() {
  const tilted = ScanQuad(Offset(0.1, 0.12), Offset(0.88, 0.08), Offset(0.92, 0.9), Offset(0.06, 0.86));

  test('full, near, withPoint, clamp and lerp', () {
    expect(ScanQuad.full.isFull, isTrue);
    expect(tilted.isFull, isFalse);
    expect(ScanQuad.full.withPoint(2, const Offset(0.999, 1)).isFull, isTrue, reason: 'within 0.002');
    final moved = tilted.withPoint(1, const Offset(1.4, -0.2)).clamped();
    expect(moved.tr, const Offset(1, 0));
    expect(moved.tl, tilted.tl);
    final half = ScanQuad.lerp(ScanQuad.full, tilted, 0.5);
    expect(half.tl.dx, closeTo(0.05, 1e-9));
    expect(half.br.dy, closeTo(0.95, 1e-9));
  });

  test('convex and valid; a crossed (bow-tie), tiny or flat quad is not', () {
    const size = Size(1700, 2400);
    expect(ScanQuad.full.validOn(size), isTrue);
    expect(tilted.validOn(size), isTrue);
    final crossed = ScanQuad(tilted.tl, tilted.bl, tilted.br, tilted.tr);
    expect(crossed.convexOn(1700, 2400), isFalse);
    expect(crossed.validOn(size), isFalse);
    const tiny = ScanQuad(Offset(0.5, 0.5), Offset(0.55, 0.5), Offset(0.55, 0.55), Offset(0.5, 0.55));
    expect(tiny.validOn(size), isFalse, reason: 'less than 2 % of the page');
    const flat = ScanQuad(Offset(0.1, 0.5), Offset(0.9, 0.5), Offset(0.9, 0.505), Offset(0.1, 0.505));
    expect(flat.validOn(size), isFalse);
    expect(tilted.area, greaterThan(0.6));
  });

  test('from/to list: 8 numbers in 0…1; anything else is null', () {
    expect(ScanQuad.fromList(tilted.toList()), tilted);
    expect(ScanQuad.fromList([0, 0, 1, 0, 1, 1, 0, 1]), ScanQuad.full);
    expect(ScanQuad.fromList([0, 0, 1, 0, 1, 1, 0]), isNull);
    expect(ScanQuad.fromList([0, 0, 1, 0, 1, 1, 0, 'x']), isNull);
    expect(ScanQuad.fromList([0, 0, 1, 0, 1, 1, 0, double.nan]), isNull);
    expect(ScanQuad.fromList(null), isNull);
    expect(ScanQuad.fromList([-1, 0, 2, 0, 1, 1, 0, 1])!.tl.dx, 0, reason: 'clamped into the image');
    expect(ScanQuad.full.toPixels(200, 100), [0, 0, 200, 0, 200, 100, 0, 100]);
  });

  test('crop mapping: image ↔ screen round trip for every turn; the image box turns with it', () {
    const area = Rect.fromLTWH(28, 28, 320, 500);
    for (var t = 0; t < 4; t++) {
      final rect = ScanCropMapping.fit(area, const Size(1700, 2400), t);
      if (t.isOdd) {
        expect(rect.width / rect.height, closeTo(2400 / 1700, 1e-6), reason: 'turn $t: landscape box');
      } else {
        expect(rect.width / rect.height, closeTo(1700 / 2400, 1e-6));
      }
      expect(area.contains(rect.topLeft) && area.contains(rect.bottomRight - const Offset(0.01, 0.01)), isTrue);
      final map = ScanCropMapping(rect, t);
      for (final p in [...tilted.points, const Offset(0.3, 0.7)]) {
        final back = map.toImage(map.toView(p));
        expect(back.dx, closeTo(p.dx, 1e-9), reason: 'turn $t');
        expect(back.dy, closeTo(p.dy, 1e-9), reason: 'turn $t');
      }
    }
    // Chorak burilganda rasmning chap yuqori burchagi ekranda o'ng yuqorida.
    final rect = ScanCropMapping.fit(area, const Size(1700, 2400), 1);
    final map = ScanCropMapping(rect, 1);
    expect(map.toView(Offset.zero), rect.topRight);
    expect(map.toView(const Offset(0, 1)), rect.topLeft);
  });
}
