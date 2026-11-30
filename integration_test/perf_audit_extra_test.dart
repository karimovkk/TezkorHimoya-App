// Unumdorlik tekshiruvi, 3-o'tish (perf audit, 2026-11-21) — simulyatorda:
//   1) har ochilishda chiqadigan robotli tanishtiruv oynasi tinch turganda
//      qancha kadr so'raydi (`--dart-define=HOME_TOUR=true` bilan ishga tushiriladi);
//   2) iOS "Harakatni kamaytirish" (`reduceMotion`) yoqilganda bosh sahifa va
//      AI sahifasi kadr so'rashda davom etadimi.
// Kadrlar perf_audit_idle_test.dart dagi kabi sanaladi (test binding'ning o'z
// kadrlari o'tkazib yuboriladi). Faqat diagnostika, lib/ ga tegmaydi; tarmoq yo'q.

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
import 'package:tezkor_himoya_app/features/home/logic/home_tour.dart';

import '../test_preview/fakes/ai_fakes.dart';
import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';
import '../test_preview/fakes/lawyers_fakes.dart';
import '../test_preview/fakes/orders_fakes.dart';

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

int _frames = 0;
bool _gateOn = false;

void _install() {
  if (_gateOn) return;
  final pd = SchedulerBinding.instance.platformDispatcher;
  final begin = pd.onBeginFrame;
  final draw = pd.onDrawFrame;
  if (begin == null || draw == null) return;
  _gateOn = true;
  SchedulerBinding.instance.addPersistentFrameCallback((_) => _frames++);
  var skip = false;
  pd.onBeginFrame = (Duration t) {
    if (!SchedulerBinding.instance.hasScheduledFrame) {
      skip = true;
      return;
    }
    begin(t);
  };
  pd.onDrawFrame = () {
    if (skip) {
      skip = false;
      return;
    }
    draw();
  };
}

final _frameRe = RegExp(r'#\d+\s+(.+?) \((package:[^)]+)\)');

List<String> _owners() {
  final out = <String>[];
  final prev = FlutterError.onError;
  FlutterError.onError = (details) {
    for (final part in details.toString().split('── callback').skip(1)) {
      final app = part
          .split('\n')
          .where((l) => l.contains('package:tezkor_himoya_app/'))
          .take(2)
          .map((l) {
            final m = _frameRe.firstMatch(l);
            return m == null
                ? l.trim()
                : '${m.group(1)} @ ${m.group(2)!.replaceFirst('package:tezkor_himoya_app/', '')}';
          })
          .join(' <- ');
      out.add(app.isEmpty ? '(framework)' : app);
    }
  };
  try {
    SchedulerBinding.instance.debugAssertNoTransientCallbacks('perf-audit');
  } finally {
    FlutterError.onError = prev;
  }
  return out;
}

Future<void> _measure(String name, {int ms = 6000}) async {
  _say('CPU:${name}_a');
  final start = _frames;
  final sw = Stopwatch()..start();
  final owners = <String, int>{};
  var samples = 0;
  var active = 0;
  while (sw.elapsedMilliseconds < ms) {
    await _wait(250);
    samples++;
    if (SchedulerBinding.instance.transientCallbackCount > 0) {
      active++;
      if (samples % 4 == 0) {
        for (final o in _owners()) {
          owners[o] = (owners[o] ?? 0) + 1;
        }
      }
    }
  }
  _say('CPU:${name}_b');
  final frames = _frames - start;
  _say(
    'EXTRA $name frames=$frames fps=${(frames * 1000 / sw.elapsedMilliseconds).toStringAsFixed(1)} '
    'tickerDuty=${(active * 100 / samples).round()}%',
  );
  for (final e in owners.entries) {
    _say('EXTRA $name ticker[x${e.value}]: ${e.key}');
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('extra: tanishtiruv oynasi va reduceMotion', (tester) async {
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
          ...lawyersPreviewOverrides(),
          ...aiPreviewOverrides(),
          ...ordersPreviewOverrides(),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    _install();
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    container.read(routerProvider).go(Routes.clientHome);
    // Tanishtiruv sahifa ko'ringach ~1,2 s da ochiladi; robot yig'iladi.
    await _wait(6000);
    _say('SHOT:extra/40_tour_sheet');
    await _wait(1500);
    await _measure('40_tour_sheet', ms: 8000);

    // iOS "Harakatni kamaytirish" (faqat reduceMotion; disableAnimations — Android'niki).
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
    // Tanishtiruv oynasini yopish uchun ilova qayta quriladi.
    await tester.pumpWidget(const SizedBox());
    await _wait(500);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          homeTourEnabledProvider.overrideWithValue(false),
          ...basePreviewOverrides(),
          ...homePreviewOverrides(),
          ...lawyersPreviewOverrides(),
          ...aiPreviewOverrides(),
          ...ordersPreviewOverrides(),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    final c2 = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    c2.read(routerProvider).go(Routes.clientHome);
    await _wait(4000);
    await _measure('41_home_reduceMotion');
    c2.read(routerProvider).go(Routes.ai);
    await _wait(5000);
    _say('SHOT:extra/42_ai_reduceMotion');
    await _wait(1500);
    await _measure('42_ai_reduceMotion');
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    await tester.pumpWidget(const SizedBox());
    await _wait(500);
  });
}
