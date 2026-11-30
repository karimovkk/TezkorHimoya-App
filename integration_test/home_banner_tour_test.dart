// Bosh sahifa bannerlari (iOS simulyatori): o'zi surilishini video qiladi.
//
//   tool/design_tour.sh integration_test/home_banner_tour_test.dart img-live
//
// `img-live/tour.mp4` — kamida ikki surilish; `33_bannerlar/` — rasmlar.
// Soxta mijoz, tarmoq yo'q.
import 'dart:ui' show FrameTiming;

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';

import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('bosh sahifa bannerlari', (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    await tester.pumpWidget(ProviderScope(
      retry: (_, _) => null,
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        introDoneProvider.overrideWith(_IntroDone.new),
        ...basePreviewOverrides(),
        ...homePreviewOverrides(),
      ],
      child: const TezkorHimoyaApp(),
    ));
    await _wait(1500);
    // Kadr vaqtlari (qurish va chizish) — surilish silliqligini o'lchash.
    final timings = <FrameTiming>[];
    void collect(List<FrameTiming> t) => timings.addAll(t);
    SchedulerBinding.instance.addTimingsCallback(collect);
    _say('REC:start');
    await _wait(600);
    _say('SHOT:33_bannerlar/01_birinchi');
    await _wait(5200);
    _say('SHOT:33_bannerlar/02_ikkinchi');
    await _wait(5200);
    _say('SHOT:33_bannerlar/03_uchinchi');
    await _wait(5200);
    _say('REC:stop');
    await _wait(1500);
    SchedulerBinding.instance.removeTimingsCallback(collect);
    int ms(Duration d) => d.inMicroseconds ~/ 1000;
    final build = [for (final t in timings) ms(t.buildDuration)]..sort();
    final raster = [for (final t in timings) ms(t.rasterDuration)]..sort();
    int pct(List<int> v, double p) => v.isEmpty ? 0 : v[((v.length - 1) * p).round()];
    final over = timings.where((t) => t.buildDuration + t.rasterDuration > const Duration(milliseconds: 16)).length;
    _say('TIMINGS frames=${timings.length} over16ms=$over '
        'build p50=${pct(build, .5)} p90=${pct(build, .9)} max=${pct(build, 1)} '
        'raster p50=${pct(raster, .5)} p90=${pct(raster, .9)} max=${pct(raster, 1)}');
  });
}
