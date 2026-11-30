import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/sand_field.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';

/// Qum halqasining kadr vaqti (Stopwatch, ~200 kadr). Debug JIT'da o'lchanadi —
/// haqiqiy qurilmadagi (AOT) qiymatdan bir necha baravar sekin; chegara faqat
/// keskin sekinlashuvni ushlaydi. Natija konsolga chiqadi.
void main() {
  test('benchmark: SandField.evaluate per frame', () {
    final f = SandField()
      ..setPalette(const [0xFFFFFF, 0xEEF2FF, 0xD0DCFF, 0xA9C0FF, 0x7EA0FF, 0x5585FF], 0xFFFFFF)
      ..layout(393, 852, 196.5, 252, 129.7)
      ..assemble(0);
    double measure(double from) {
      for (var i = 0; i < 30; i++) {
        f.evaluate(from + i / 120);
      }
      final sw = Stopwatch()..start();
      for (var i = 0; i < 200; i++) {
        f.evaluate(from + i / 120);
      }
      return sw.elapsedMicroseconds / 1000 / 200;
    }

    final entry = measure(0.5);
    final idle = measure(8);
    f.burst(196.5 + 129.7 * math.cos(0.6), 252 + 129.7 * math.sin(0.6), 10);
    final burst = measure(10.02);
    final back = measure(11.6);
    // ignore: avoid_print
    print(
      'SandField ${f.count} grains, debug JIT: entry ${entry.toStringAsFixed(2)} · idle ${idle.toStringAsFixed(2)} · '
      'burst ${burst.toStringAsFixed(2)} · return ${back.toStringAsFixed(2)} ms/frame',
    );
    expect(math.max(math.max(entry, idle), math.max(burst, back)), lessThan(40));
  });

  testWidgets('benchmark: full orb frame (tick + paint) in a widget test', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.aiNight(),
        home: const Scaffold(body: AiParticleOrb(center: Offset(196.5, 252), radius: 129.7)),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 8));
    }
    final sw = Stopwatch()..start();
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 8));
    }
    final ms = sw.elapsedMicroseconds / 1000 / 200;
    // ignore: avoid_print
    print('AiParticleOrb frame (pump: tick + build + layout + paint record), debug JIT: ${ms.toStringAsFixed(2)} ms');
    expect(ms, lessThan(60));
    await tester.pumpWidget(const SizedBox());
  });
}
