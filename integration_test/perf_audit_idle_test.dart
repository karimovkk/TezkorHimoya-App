// Unumdorlik tekshiruvi, 2-o'tish (perf audit, 2026-11-21): tinch turgan
// ekran ilovaning o'zi so'ragan kadrlarni sanaydi.
//
// Nega kadr "darvozasi": `LiveTestWidgetsFlutterBinding` (integratsion test)
// har kadrdan keyin o'zi `platformDispatcher.scheduleFrame()` chaqiradi —
// testda hamma ekran doim 60 fps chizilardi (1-o'tishda "asos" sahifasi ham
// 60 fps). Bu yerda framework so'ramagan kadrlar o'tkazib yuboriladi —
// haqiqiy qurilmadagidek: kadr faqat ilova (ticker, setState, markNeedsPaint)
// so'raganda. Shunda kadrlar soni va jarayon CPU vaqti haqiqiy "tinch holat"
// yukini ko'rsatadi.
//
// Faqat diagnostika: lib/ ga tegmaydi. Hamma ma'lumot soxta (test_preview/fakes),
// API_BASE/WS_BASE ulanib bo'lmaydigan manzil — production'ga so'rov ketmaydi.
import 'dart:async';
import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart' show FlutterExceptionHandler;
import 'package:flutter/scheduler.dart' show SchedulerBinding, debugPrintScheduleFrameStacks;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';

import '../test/features/auth/auth_fakes.dart' show FakeSession;
import '../test_preview/fakes/ai_fakes.dart';
import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/chat_fakes.dart';
import '../test_preview/fakes/doc_viewer_fakes.dart';
import '../test_preview/fakes/documents_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';
import '../test_preview/fakes/lawyers_fakes.dart';
import '../test_preview/fakes/notifications_fakes.dart';
import '../test_preview/fakes/orders_fakes.dart';
import '../test_preview/fakes/profile_fakes.dart';
import '../test_preview/fakes/seller_cabinet_fakes.dart';
import '../test_preview/fakes/seller_work_fakes.dart';
import '../test_preview/fakes/sos_fakes.dart';
import '../test_preview/fakes/urgent_fakes.dart';

/// Faqat framework so'ragan kadrlar: engine kadrni boshlaganda framework kadr
/// so'ramagan bo'lsa (`hasScheduledFrame` false — so'rov faqat test
/// binding'ning o'zidan), kadr butunlay o'tkazib yuboriladi.
bool _gateOn = false;
int _skipped = 0;

void _installGate() {
  if (_gateOn) return;
  final pd = SchedulerBinding.instance.platformDispatcher;
  final begin = pd.onBeginFrame;
  final draw = pd.onDrawFrame;
  if (begin == null || draw == null) return;
  _gateOn = true;
  var skip = false;
  pd.onBeginFrame = (Duration t) {
    if (!SchedulerBinding.instance.hasScheduledFrame) {
      skip = true;
      _skipped++;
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

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

int _frames = 0;
bool _hook = false;

void _installFrameCounter() {
  if (_hook) return;
  _hook = true;
  SchedulerBinding.instance.addPersistentFrameCallback((_) => _frames++);
}

final _frameRe = RegExp(r'#\d+\s+(.+?) \((package:[^)]+)\)');

String _short(String line) {
  final m = _frameRe.firstMatch(line);
  if (m == null) return line.trim();
  return '${m.group(1)} @ ${m.group(2)!.replaceFirst('package:tezkor_himoya_app/', '')}';
}

List<String> _tickerOwners() {
  final out = <String>[];
  final prev = FlutterError.onError;
  FlutterError.onError = (details) {
    for (final part in details.toString().split('── callback').skip(1)) {
      final app = part.split('\n').where((l) => l.contains('package:tezkor_himoya_app/')).take(3).map(_short).toList();
      out.add(
        app.isEmpty ? '(no app frame) ${part.split('\n').skip(1).take(4).map(_short).join(' <- ')}' : app.join(' <- '),
      );
    }
  };
  try {
    SchedulerBinding.instance.debugAssertNoTransientCallbacks('perf-audit');
  } finally {
    FlutterError.onError = prev;
  }
  return out;
}

Future<Map<String, int>> _scheduleSources(int ms) async {
  final counts = <String, int>{};
  final prev = debugPrint;
  var grab = false;
  debugPrint = (String? message, {int? wrapWidth}) {
    final m = message ?? '';
    if (m.startsWith('scheduleFrame() called') || m.startsWith('scheduleForcedFrame() called')) {
      grab = true;
      counts['_total'] = (counts['_total'] ?? 0) + 1;
      return;
    }
    if (grab) {
      grab = false;
      final lines = m.split('\n');
      final app = lines.where((l) => l.contains('package:tezkor_himoya_app/')).take(3).map(_short).join(' <- ');
      final key = app.isEmpty
          ? '(fw) ${lines.where((l) => !l.contains('binding.dart') && !l.contains('assertions.dart')).take(4).map(_short).join(' <- ')}'
          : app;
      counts[key] = (counts[key] ?? 0) + 1;
      return;
    }
    prev(message, wrapWidth: wrapWidth);
  };
  debugPrintScheduleFrameStacks = true;
  try {
    await _wait(ms);
  } finally {
    debugPrintScheduleFrameStacks = false;
    debugPrint = prev;
  }
  return counts;
}

String _where = '';
final _seenErrors = <String>{};
FlutterExceptionHandler? _testHandler;

/// Testda chiqqan Flutter xatolari (masalan, RenderFlex overflow) testni
/// to'xtatmasin — qisqacha chiqariladi (qaysi ekranda, qaysi vidjet).
void _captureErrors() {
  _testHandler = FlutterError.onError;
  FlutterError.onError = (d) {
    var ex = '';
    try {
      ex = d.exceptionAsString().split('\n').first;
    } catch (_) {
      ex = d.exception.runtimeType.toString();
    }
    var where = '';
    try {
      where = d
          .toString()
          .split('\n')
          .where((l) => l.contains('file:///') || l.contains('package:tezkor_himoya_app/'))
          .take(3)
          .map((l) => l.trim())
          .join(' | ');
    } catch (_) {}
    final key = '$_where $ex $where';
    if (_seenErrors.add(key)) _say('FLUTTER_ERROR [$_where] $ex :: $where');
  };
}

void _restoreErrors() => FlutterError.onError = _testHandler;

int _pct(List<int> v, double p) => v.isEmpty ? 0 : v[((v.length - 1) * p).round()];

Future<void> _measure(String name, {int ms = 5000}) async {
  _where = name;
  final timings = <FrameTiming>[];
  void collect(List<FrameTiming> t) => timings.addAll(t);
  SchedulerBinding.instance.addTimingsCallback(collect);
  _say('CPU:${name}_a');
  final start = _frames;
  final sw = Stopwatch()..start();
  var samples = 0;
  var active = 0;
  var maxT = 0;
  while (sw.elapsedMilliseconds < ms) {
    await _wait(100);
    final n = SchedulerBinding.instance.transientCallbackCount;
    samples++;
    if (n > 0) active++;
    if (n > maxT) maxT = n;
  }
  final frames = _frames - start;
  final elapsed = sw.elapsedMilliseconds;
  _say('CPU:${name}_b');
  await _wait(300);
  SchedulerBinding.instance.removeTimingsCallback(collect);
  int us(Duration d) => d.inMicroseconds;
  final build = [for (final t in timings) us(t.buildDuration)]..sort();
  final raster = [for (final t in timings) us(t.rasterDuration)]..sort();
  final over = timings.where((t) => t.buildDuration + t.rasterDuration > const Duration(microseconds: 16667)).length;
  String ms1(int v) => (v / 1000).toStringAsFixed(1);
  _say(
    'IDLE $name frames=$frames fps=${(frames * 1000 / elapsed).toStringAsFixed(1)} ms=$elapsed '
    'tickerDuty=${samples == 0 ? 0 : (active * 100 / samples).round()}% maxTickers=$maxT '
    'timings=${timings.length} over16=$over '
    'build_ms p50=${ms1(_pct(build, .5))} p90=${ms1(_pct(build, .9))} max=${ms1(_pct(build, 1))} '
    'raster_ms p50=${ms1(_pct(raster, .5))} p90=${ms1(_pct(raster, .9))} max=${ms1(_pct(raster, 1))}',
  );
  if (frames == 0) return;
  final owners = <String, int>{};
  for (var i = 0; i < 12; i++) {
    if (SchedulerBinding.instance.transientCallbackCount > 0) {
      for (final o in _tickerOwners()) {
        owners[o] = (owners[o] ?? 0) + 1;
      }
    }
    await _wait(250);
  }
  for (final e in owners.entries) {
    _say('IDLE $name ticker[x${e.value}]: ${e.key}');
  }
  final src = await _scheduleSources(2500);
  final sorted = src.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  for (final e in sorted.take(6)) {
    _say('IDLE $name sched[${e.value}]: ${e.key}');
  }
}

Future<void> _shot(String name) async {
  _say('SHOT:idle/$name');
  await _wait(1500);
}

List<Override> _clientOverrides(Prefs prefs, {bool ordersLoading = false}) => [
  prefsProvider.overrideWithValue(prefs),
  introDoneProvider.overrideWith(_IntroDone.new),
  ...basePreviewOverrides(),
  ...homePreviewOverrides(),
  ...lawyersPreviewOverrides(),
  ...urgentPreviewOverrides(),
  ...aiPreviewOverrides(),
  ...chatPreviewOverrides(),
  ...ordersPreviewOverrides(loading: ordersLoading),
  ...documentsPreviewOverrides(),
  ...profilePreviewOverrides(),
  ...notificationsPreviewOverrides(),
  ...sosPreviewOverrides(previewSosHistory),
];

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('idle: mijoz', (tester) async {
    await initializeDateFormatting();
    _installFrameCounter();
    final prefs = await Prefs.load();
    await tester.pumpWidget(
      ProviderScope(retry: (_, _) => null, overrides: _clientOverrides(prefs), child: const TezkorHimoyaApp()),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    _captureErrors();
    _installGate();
    Future<void> go(String path, String name, {int settle = 3000, int ms = 5000}) async {
      try {
        _where = name;
        container.read(routerProvider).go(path);
        await _wait(settle);
        await _measure(name, ms: ms);
      } catch (e) {
        _say('IDLE $name ERROR $e');
      }
    }

    await _wait(2500);
    await go(Routes.settingsLanguage, '00_baseline_til');
    await go(Routes.clientHome, '01_home_top', ms: 11000);
    try {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2200));
      await _wait(2500);
      await _measure('01_home_bottom');
    } catch (e) {
      _say('IDLE 01_home_bottom ERROR $e');
    }
    await go(Routes.lawyersFiltered(view: 'areas'), '02_xizmatlar');
    await go(Routes.ai, '03_ai', settle: 6000, ms: 6000);
    try {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await _wait(2500);
      await _shot('03_ai_scrolled');
      await _measure('03_ai_scrolled');
    } catch (e) {
      _say('IDLE 03_ai_scrolled ERROR $e');
    }
    await go(Routes.orders, '04_buyurtmalar');
    await go(Routes.order(ordersPreviewOrderId), '04b_buyurtma');
    await go(Routes.clientProfile, '05_profil');
    await go(Routes.urgent, '06_tezkor');
    await go(Routes.sos, '07_sos');
    await go(Routes.documentTemplate(documentsPreviewTemplateId), '09_shablon');
    try {
      final ctx = rootNavigatorKey.currentContext!;
      unawaited(
        openDocViewer(ctx, const DocViewerArgs(title: docViewerCyrlTitle, source: DocSource.text(docViewerCyrlText))),
      );
      await _wait(3000);
      await _measure('10_doc_viewer');
      rootNavigatorKey.currentState?.pop();
      await _wait(800);
    } catch (e) {
      _say('IDLE 10_doc_viewer ERROR $e');
    }
    await go(Routes.clientChats, '11_chatlar');
    await go(Routes.notifications, '12_bildirishnomalar');
    await go(Routes.clientHome, '13_home_again', settle: 2000, ms: 8000);
    _say('IDLE skippedHarnessFrames=$_skipped');
    _restoreErrors();
  });

  testWidgets('idle: mijoz (SOS, yuklanish skeleti)', (tester) async {
    await initializeDateFormatting();
    _installFrameCounter();
    final prefs = await Prefs.load();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: _clientOverrides(prefs, ordersLoading: true),
        child: const TezkorHimoyaApp(),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    _captureErrors();
    _installGate();
    await _wait(2500);
    try {
      container.read(routerProvider).go(Routes.orders);
      await _wait(2500);
      await _shot('14_orders_skeleton');
      await _measure('14_orders_skeleton');
      container.read(routerProvider).go(Routes.sos);
      await _wait(3500);
      await _shot('15_sos');
      await _measure('15_sos', ms: 7000);
    } catch (e) {
      _say('IDLE 14/15 ERROR $e');
    }
    _restoreErrors();
  });

  testWidgets('idle: sotuvchi', (tester) async {
    await initializeDateFormatting();
    _installFrameCounter();
    final prefs = await Prefs.load();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          ...sellerBasePreviewOverrides(),
          ...sellerCabinetPreviewOverrides(),
          ...sellerWorkPreviewOverrides(),
          ...chatPreviewOverrides(),
          ...profilePreviewOverrides(),
          ...notificationsPreviewOverrides(),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    _captureErrors();
    _installGate();
    Future<void> go(String path, String name) async {
      try {
        _where = name;
        container.read(routerProvider).go(path);
        await _wait(3000);
        await _shot(name);
        await _measure(name);
      } catch (e) {
        _say('IDLE $name ERROR $e');
      }
    }

    await _wait(2500);
    await go(Routes.cabinet, '20_s_kabinet');
    await go(Routes.sellerRequestsAt(Routes.sectionOrders), '21_s_buyurtmalar');
    await go(Routes.sellerRequests, '22_s_sorovlar');
    await go(Routes.sellerOffer(sellerWorkPreviewOfferId), '22b_s_taklif');
    await go(Routes.sellerProfile, '23_s_profil');
    _restoreErrors();
  });

  testWidgets('idle: kirish (intro + welcome)', (tester) async {
    await initializeDateFormatting();
    _installFrameCounter();
    final prefs = await Prefs.load();
    final start = _frames;
    final sw = Stopwatch()..start();
    _say('CPU:30_intro_a');
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          sessionProvider.overrideWith(() => FakeSession(const SessionState(status: AuthStatus.signedOut))),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    _captureErrors();
    _installGate();
    _where = '30_intro';
    await _wait(1200);
    await _shot('30_intro_mid');
    await _wait(1000);
    _say('CPU:30_intro_b');
    _say('IDLE 30_intro frames=${_frames - start} ms=${sw.elapsedMilliseconds}');
    await _wait(1500);
    await _shot('31_welcome');
    await _measure('31_welcome', ms: 6000);
    _restoreErrors();
  });
}
