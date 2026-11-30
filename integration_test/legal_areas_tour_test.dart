// Bosh sahifadagi "Huquqiy yo'nalishlar" (iOS simulyatori): illyustratsiyali
// kartalar, gorizontal surish, bosilganda mutaxassislar, qorong'i tema.
//
//   tool/design_tour.sh integration_test/legal_areas_tour_test.dart img-live
//
// `36_yonalishlar/` — rasmlar, `tour.mp4` — surish videosi, `TIMINGS` — surish
// paytidagi kadr vaqtlari. Soxta mijoz, tarmoq yo'q; tema faqat xotirada
// almashadi (simulyatordagi ilova sozlamasi o'zgarmaydi).
import 'dart:ui' show FrameTiming;

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/legal_areas_row.dart';

import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';
import '../test_preview/fakes/lawyers_fakes.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

/// Tema faqat xotirada: `Prefs` ga yozilmaydi.
class _Theme extends ThemeModeController {
  @override
  ThemeMode build() => ThemeMode.light;

  @override
  Future<void> set(ThemeMode mode) async => state = mode;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets("huquqiy yo'nalishlar", (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          themeModeProvider.overrideWith(_Theme.new),
          ...basePreviewOverrides(),
          ...homePreviewOverrides(),
          ...lawyersPreviewOverrides(),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    await _wait(2500);
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    final row = find.byType(LegalAreasRow);
    final strip = find.descendant(of: row, matching: find.byType(Scrollable));

    // Bosh sahifa qator ekranning o'rtasiga keladigan qilib suriladi.
    Future<void> center() async {
      final home = tester.state<ScrollableState>(find.ancestor(of: row, matching: find.byType(Scrollable)).first);
      final position = home.position;
      position.jumpTo((position.pixels + tester.getTopLeft(row).dy - 330).clamp(0, position.maxScrollExtent));
      await _wait(900);
    }

    Future<void> stripTo(double Function(ScrollPosition p) target) async {
      final p = tester.state<ScrollableState>(strip).position;
      await p.animateTo(target(p), duration: const Duration(milliseconds: 900), curve: Curves.easeInOutCubic);
      await _wait(600);
    }

    await center();
    _say('SHOT:36_yonalishlar/01_bosh_sahifa');
    await _wait(800);

    // Surish: barmoq bilan (inersiya bilan) — video va kadr vaqtlari.
    final timings = <FrameTiming>[];
    void collect(List<FrameTiming> t) => timings.addAll(t);
    SchedulerBinding.instance.addTimingsCallback(collect);
    _say('REC:start');
    await _wait(700);
    await tester.fling(strip, const Offset(-260, 0), 900);
    await _wait(1400);
    _say('SHOT:36_yonalishlar/02_surilgan');
    await _wait(500);
    await tester.fling(strip, const Offset(-600, 0), 2400);
    await _wait(1600);
    _say('SHOT:36_yonalishlar/03_oxiri');
    await _wait(500);
    await tester.fling(strip, const Offset(700, 0), 2600);
    await _wait(1600);
    _say('REC:stop');
    await _wait(1200);
    SchedulerBinding.instance.removeTimingsCallback(collect);

    // Bosilganda — shu yo'nalish bo'yicha mutaxassislar (Xizmatlar tabi).
    await tester.tap(find.text("Mehnat huquqi"));
    await _wait(1500);
    _say('SHOT:36_yonalishlar/04_mehnat_huquqi_bosildi');
    await _wait(800);
    container.read(routerProvider).go(Routes.clientHome);
    await _wait(1200);

    // Qorong'i tema.
    await container.read(themeModeProvider.notifier).set(ThemeMode.dark);
    await _wait(1200);
    await center();
    _say('SHOT:36_yonalishlar/05_qorongi');
    await _wait(800);
    await stripTo((p) => p.maxScrollExtent);
    _say('SHOT:36_yonalishlar/06_qorongi_oxiri');
    await _wait(800);
    await container.read(themeModeProvider.notifier).set(ThemeMode.light);
    await _wait(500);

    int ms(Duration d) => d.inMicroseconds ~/ 1000;
    final build = [for (final t in timings) ms(t.buildDuration)]..sort();
    final raster = [for (final t in timings) ms(t.rasterDuration)]..sort();
    int pct(List<int> v, double p) => v.isEmpty ? 0 : v[((v.length - 1) * p).round()];
    final over = timings.where((t) => t.buildDuration + t.rasterDuration > const Duration(milliseconds: 16)).length;
    _say(
      'TIMINGS frames=${timings.length} over16ms=$over '
      'build p50=${pct(build, .5)} p90=${pct(build, .9)} max=${pct(build, 1)} '
      'raster p50=${pct(raster, .5)} p90=${pct(raster, .9)} max=${pct(raster, 1)}',
    );
  });
}
