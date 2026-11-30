// Bosh sahifadagi AI maydoni (iOS simulyatori): bo'sh, fokusda va yozilgan holat.
//
//   tool/design_tour.sh integration_test/ai_input_tour_test.dart img-live
//
// `35_ai_input/` — rasmlar. Soxta mijoz, tarmoq yo'q.
import 'dart:ui' show FrameTiming;

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/home/ui/widgets/home_ai_input.dart';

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

  testWidgets('AI maydoni', (tester) async {
    await initializeDateFormatting();
    final prefs = await Prefs.load();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          ...basePreviewOverrides(),
          ...homePreviewOverrides(),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    await _wait(1500);
    // Yorug'lik aylanishi davomida bir necha kadr + video.
    final timings = <FrameTiming>[];
    void collect(List<FrameTiming> t) => timings.addAll(t);
    SchedulerBinding.instance.addTimingsCallback(collect);
    _say('REC:start');
    await _wait(500);
    // Ikki aylanishdan ko'proq vaqt: 8 kadr, har 1 s da.
    for (var i = 1; i <= 8; i++) {
      _say('SHOT:35_ai_input/00_nur_$i');
      await _wait(1000);
    }
    _say('REC:stop');
    SchedulerBinding.instance.removeTimingsCallback(collect);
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
    await _wait(800);
    _say('SHOT:35_ai_input/01_bosh');
    await _wait(1500);
    final field = find.descendant(of: find.byType(HomeAiInput), matching: find.byType(EditableText));
    await tester.tap(field);
    await _wait(800);
    _say('SHOT:35_ai_input/02_fokus');
    await _wait(1500);
    await tester.enterText(field, "Ishdan noqonuniy bo'shatildim, nima qilay?");
    await _wait(900);
    _say('SHOT:35_ai_input/03_yozildi');
    await _wait(1500);
  });
}
