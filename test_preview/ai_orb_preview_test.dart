// AI sahifasi: qum zarralari halqaga yig'iladi, keyin savol maydoni chiqadi;
// halqa bosilganda qum sochilib, yana yig'iladi.
// flutter test test_preview/ai_orb_preview_test.dart → build/previews/ai_orb_*.png, ai_sand_*.png
// (ai_sand_*_scrolled — surilgan sahifa sarlavhasi)
import 'dart:math' as math;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_home_screen.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/ai_particle_orb.dart';

import 'fakes/ai_fakes.dart';
import 'fakes/base_fakes.dart';
import 'preview_harness.dart';

GoRouter _router() => GoRouter(
  initialLocation: Routes.ai,
  routes: [GoRoute(path: Routes.ai, builder: (_, _) => const AiHomeScreen())],
);

List<Override> _overrides() => [...basePreviewOverrides(), ...aiPreviewOverrides()];

/// Halqa soatini [t] soniyagacha 16 ms li kadrlar bilan olib boradi.
Future<void> _advanceTo(WidgetTester tester, double t) async {
  final orb = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
  while (orb.now < t - 1e-6) {
    final step = math.min(0.016, t - orb.now);
    await tester.pump(Duration(microseconds: (step * 1e6).round()));
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  Future<void> run(WidgetTester tester, String tag, {String lang = 'uz', bool dark = false, Size? size}) async {
    final router = _router();
    addTearDown(router.dispose);
    await savePreview(
      tester,
      'ai_orb_${tag}_0',
      const SizedBox(),
      router: router,
      overrides: _overrides(),
      lang: lang,
      dark: dark,
      size: size ?? const Size(393, 852),
      settle: const Duration(milliseconds: 150),
    );
    await captureCurrent(tester, 'ai_orb_${tag}_1', frames: 2);
    await captureCurrent(tester, 'ai_orb_${tag}_2', frames: 3);
    await captureCurrent(tester, 'ai_orb_${tag}_3', frames: 3);
    await captureCurrent(tester, 'ai_orb_${tag}_4', frames: 3);
    await captureCurrent(tester, 'ai_orb_${tag}_5', frames: 4);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  testWidgets('ai orb (uz)', (tester) => run(tester, 'uz'));
  testWidgets('ai orb (ru, 320 pt)', (tester) => run(tester, 'ru320', lang: 'ru', size: const Size(320, 640)));
  // Keng telefon: savol maydonida uzunroq yo'riqnoma (2026-11-18).
  testWidgets('ai orb (en, 430 pt)', (tester) => run(tester, 'en430', lang: 'en', size: const Size(430, 932)));

  // Kadrlar ketma-ketligi (2026-11-18): kirish (aniq vaqtlarda), sokin halqa,
  // bosish — portlash va qaytish. → build/previews/ai_sand_<o'lcham>_<bosqich>.png
  Future<void> sequence(WidgetTester tester, String tag, Size size) async {
    final router = _router();
    addTearDown(router.dispose);
    await savePreview(
      tester,
      'ai_sand_${tag}_entry_0.00',
      const SizedBox(),
      router: router,
      overrides: _overrides(),
      size: size,
      settle: Duration.zero,
    );
    for (final t in const [0.15, 0.5, 1.0, 1.8, 2.6, 3.4]) {
      await _advanceTo(tester, t);
      await captureCurrent(tester, 'ai_sand_${tag}_entry_${t.toStringAsFixed(2)}', frames: 0);
    }
    await _advanceTo(tester, 6);
    await captureCurrent(tester, 'ai_sand_${tag}_idle', frames: 0);
    // Surilgan sahifa (2026-11-21): sarlavha ostiga kirgan kontent sahifa
    // foni bilan yopiladi.
    final list = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down),
          )
          .first,
    );
    list.position.jumpTo(160);
    await tester.pump(const Duration(milliseconds: 16));
    await captureCurrent(tester, 'ai_sand_${tag}_scrolled', frames: 0);
    list.position.jumpTo(0);
    await tester.pump(const Duration(milliseconds: 16));

    // Halqaning o'ng-pastki qismiga bosish.
    final orb = tester.widget<AiParticleOrb>(find.byType(AiParticleOrb));
    final state = tester.state<AiParticleOrbState>(find.byType(AiParticleOrb));
    final origin = tester.getTopLeft(find.byType(AiParticleOrb));
    const a = 0.6;
    await tester.tapAt(origin + orb.center + Offset(math.cos(a), math.sin(a)) * orb.radius);
    expect(state.bursts, 1);
    final t0 = state.now;
    for (final dt in const [0.1, 0.3, 0.7, 1.2, 2.0, 3.0, 4.2]) {
      await _advanceTo(tester, t0 + dt);
      await captureCurrent(tester, 'ai_sand_${tag}_burst_+${dt.toStringAsFixed(1)}', frames: 0);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  testWidgets('ai sand sequence (393 pt)', (tester) => sequence(tester, '393', const Size(393, 852)));
  testWidgets('ai sand sequence (320 pt)', (tester) => sequence(tester, '320', const Size(320, 640)));
}
