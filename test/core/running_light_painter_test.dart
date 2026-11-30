import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/running_light_painter.dart';

/// Kapsula chegarasi bo'ylab yuguruvchi nur (bosh sahifa va AI sahifasi):
/// 2026-11-21 dan nur `MaskFilter.blur` siz — bitta atlas chizishi, lekin
/// ko'rinishi avvalgi xira chiziqdek (6 pt chiziq ⊗ blur σ 5).

/// erf — Abramowitz–Stegun 7.1.26 (xatosi < 1,5·10⁻⁷).
double _erf(double x) {
  final s = x < 0 ? -1.0 : 1.0;
  final a = x.abs();
  final t = 1 / (1 + 0.3275911 * a);
  final y =
      1 -
      (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) *
          t *
          math.exp(-a * a);
  return s * y;
}

/// Avvalgi nur: kengligi 6 pt chiziq, σ 5 bilan xiralashtirilgan — markazdan
/// [d] pt dagi qoplami.
double _oldGlow(double d) => 0.5 * (_erf((d + 3) / (5 * math.sqrt2)) - _erf((d - 3) / (5 * math.sqrt2)));

void main() {
  const size = Size(361, 48);
  const radius = 24.0;

  RunningLightPainter painter(double t, {Color color = const Color(0xFFFFFFFF)}) =>
      RunningLightPainter(progress: AlwaysStoppedAnimation<double>(t), color: color, core: color, radius: radius);

  test('no blur pass per frame: one atlas for the glow, crisp paths for the line', () {
    final canvas = TestRecordingCanvas();
    painter(0.4).paint(canvas, size);
    final names = [for (final i in canvas.invocations) i.invocation.memberName];
    expect(names.where((n) => n == #drawRawAtlas), hasLength(1));
    expect(names.where((n) => n == #drawPath), hasLength(21), reason: '20 line slices + the bright tip');
    for (final i in canvas.invocations) {
      for (final a in i.invocation.positionalArguments) {
        if (a is Paint) expect(a.maskFilter, isNull, reason: '${i.invocation.memberName}');
      }
    }
    // Aylanmayotganda — hech narsa.
    for (final t in const [0.0, 1.0]) {
      final idle = TestRecordingCanvas();
      painter(t).paint(idle, size);
      expect(idle.invocations, isEmpty);
    }
  });

  testWidgets('the glow cross-section is the old blurred 6 pt stroke (within 3/255)', (tester) async {
    const dpr = 3.0;
    const pad = 20.0;
    // Bosh to'g'ri chegarada, uning orqasida 21 pt — nurning eng yorqin
    // (6-) pog'onasi o'rtasi, atrofi ±25 pt to'g'ri chiziq.
    final metric =
        (Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(0.5), const Radius.circular(radius))))
            .computeMetrics()
            .first;
    final len = metric.length;
    bool straight(double s) => metric.getTangentForOffset(s % len)!.vector.dy.abs() < 1e-6;
    var t = 0.0;
    for (var k = 30; k < 95; k++) {
      final head = k / 100 * len;
      if ([-46.0, -21.0, 4.0].every((o) => straight(head + o))) {
        t = k / 100;
        break;
      }
    }
    expect(t, greaterThan(0));
    final at = metric.getTangentForOffset(t * len - 21)!;
    final normal = Offset(-at.vector.dy, at.vector.dx);

    final pixels = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..scale(dpr)
        ..drawRect(Offset.zero & Size(size.width + 2 * pad, size.height + 2 * pad), Paint())
        ..translate(pad, pad);
      painter(t).paint(canvas, size);
      final image = await recorder.endRecording().toImage(
        ((size.width + 2 * pad) * dpr).round(),
        ((size.height + 2 * pad) * dpr).round(),
      );
      final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final w = image.width;
      image.dispose();
      return (data, w);
    });
    final (data, width) = pixels!;
    double sample(Offset p) {
      final x = ((p.dx + pad) * dpr).floor();
      final y = ((p.dy + pad) * dpr).floor();
      return data.getUint8((y * width + x) * 4) / 255;
    }

    // Chiziq (1,8 pt) tashqarisida — faqat nur. Eng yorqin pog'ona: 0,45.
    for (final d in const [3.0, 4.0, 6.0, 8.0, 10.0, 12.0]) {
      for (final side in const [-1.0, 1.0]) {
        final p = at.position + normal * (d * side);
        expect(sample(p), closeTo(0.45 * _oldGlow(d), 3 / 255), reason: 'd = $d, side $side');
      }
    }
  });
}
