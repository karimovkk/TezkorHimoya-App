// Unumdorlik tekshiruvi (perf audit, 2026-11-21) — iPhone 11 Pro o'lchamidagi
// (375×812 pt) simulyatorda asosiy ekranlarni ochadi va har birida tinch
// turib o'lchaydi:
//   - kadrlar soni (persistent frame callback) va FrameTiming (build/raster);
//   - ticker (transient callback) ulushi va ular qayerda yaratilgani;
//   - ticker'siz kadrlar manbai (`debugPrintScheduleFrameStacks`);
//   - rasm keshi hajmi.
// `SHOT:` — ekran rasmi, `CPU:` — jarayonlar CPU vaqti (runner skript yozadi).
//
// DIQQAT: bu faylda kadrlar soni test binding'ning o'z kadrlari bilan (doim
// ~60 fps) — haqiqiy tinch holat o'lchovi perf_audit_idle_test.dart da; bu fayl
// asosan iPhone 11 Pro o'lchamidagi ekran rasmlari va ticker egalari uchun.
//
// Faqat diagnostika: lib/ ga tegmaydi. Xavfsizlik: hamma ma'lumot soxta
// (test_preview/fakes), API_BASE/WS_BASE ulanib bo'lmaydigan manzil —
// production'ga so'rov ketmaydi, hech narsa POST qilinmaydi.
import 'dart:async';
import 'dart:ui' show FrameTiming;

import 'package:flutter/scheduler.dart' show SchedulerBinding, debugPrintScheduleFrameStacks;
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  final loc = m.group(2)!.replaceFirst('package:tezkor_himoya_app/', '');
  return '${m.group(1)} @ $loc';
}

/// Hozir kadr kutayotgan transient callback'lar (ticker'lar) qayerda ro'yxatdan
/// o'tgani — ilova kodidagi birinchi 3 freym.
List<String> _tickerOwners() {
  final out = <String>[];
  final prev = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    for (final part in text.split('── callback').skip(1)) {
      final app = part.split('\n').where((l) => l.contains('package:tezkor_himoya_app/')).take(3).map(_short).toList();
      out.add(
        app.isEmpty ? '(no app frame) ${part.split('\n').skip(1).take(3).map(_short).join(' <- ')}' : app.join(' <- '),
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

/// [ms] davomida `scheduleFrame()` chaqiruvlarini ilova freymlari bo'yicha sanaydi.
Future<Map<String, int>> _scheduleSources(int ms) async {
  final counts = <String, int>{};
  final prev = debugPrint;
  var grab = false;
  debugPrint = (String? message, {int? wrapWidth}) {
    final m = message ?? '';
    if (m.startsWith('scheduleFrame() called')) {
      grab = true;
      counts['_total'] = (counts['_total'] ?? 0) + 1;
      return;
    }
    if (grab) {
      grab = false;
      final lines = m.split('\n');
      final app = lines.where((l) => l.contains('package:tezkor_himoya_app/')).take(3).map(_short).join(' <- ');
      final key = app.isEmpty
          ? '(fw) ${lines.where((l) => !l.contains('scheduler/binding.dart')).take(3).map(_short).join(' <- ')}'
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

int _pct(List<int> v, double p) => v.isEmpty ? 0 : v[((v.length - 1) * p).round()];

/// Tinch turgan ekranni o'lchaydi: avval toza oyna (diagnostikasiz), keyin
/// kadr manbalarini aniqlash.
Future<void> _measure(String name, {int ms = 5000}) async {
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
    'PERF $name frames=$frames fps=${(frames * 1000 / elapsed).toStringAsFixed(1)} '
    'tickerDuty=${samples == 0 ? 0 : (active * 100 / samples).round()}% maxTickers=$maxT '
    'timings=${timings.length} over16=$over '
    'build_ms p50=${ms1(_pct(build, .5))} p90=${ms1(_pct(build, .9))} max=${ms1(_pct(build, 1))} '
    'raster_ms p50=${ms1(_pct(raster, .5))} p90=${ms1(_pct(raster, .9))} max=${ms1(_pct(raster, 1))}',
  );
  // Diagnostika (o'lchovdan keyin — natijaga ta'sir qilmasin).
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
    _say('PERF $name ticker[x${e.value}]: ${e.key}');
  }
  if (frames > 3) {
    final src = await _scheduleSources(2000);
    final sorted = src.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    for (final e in sorted.take(8)) {
      _say('PERF $name sched[${e.value}]: ${e.key}');
    }
  }
  final cache = PaintingBinding.instance.imageCache;
  _say(
    'PERF $name imageCache live=${cache.liveImageCount} cached=${cache.currentSize} '
    'MB=${(cache.currentSizeBytes / 1048576).toStringAsFixed(1)}',
  );
}

Future<void> _shot(String name) async {
  _say('SHOT:perf/$name');
  await _wait(1800);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('perf: mijoz', (tester) async {
    await initializeDateFormatting();
    _installFrameCounter();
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
          ...urgentPreviewOverrides(),
          ...aiPreviewOverrides(),
          ...chatPreviewOverrides(),
          ...ordersPreviewOverrides(),
          ...documentsPreviewOverrides(),
          ...profilePreviewOverrides(),
          ...notificationsPreviewOverrides(),
          ...sosPreviewOverrides(),
        ],
        child: const TezkorHimoyaApp(),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    _say(
      'PERF device logical=${size.width}x${size.height} dpr=${tester.view.devicePixelRatio} '
      'padding=${tester.view.padding.top / tester.view.devicePixelRatio}/${tester.view.padding.bottom / tester.view.devicePixelRatio}',
    );

    Future<void> screen(String path, String name, {int settle = 2500, bool scroll = false}) async {
      try {
        container.read(routerProvider).go(path);
        await _wait(settle);
        await _shot(name);
        await _measure(name);
        if (scroll) {
          final s = find.byType(Scrollable);
          if (s.evaluate().isNotEmpty) {
            await tester.drag(s.first, const Offset(0, -700));
            await _wait(1500);
            await _shot('${name}_b');
          }
        }
      } catch (e) {
        _say('PERF $name ERROR $e');
      }
    }

    await _wait(2500);
    // Asos: tinch sahifa (kadr bo'lmasligi kerak).
    await screen(Routes.settingsLanguage, '00_baseline_til');
    await screen(Routes.clientHome, '01_home_top', settle: 3000);
    try {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -620));
      await _wait(1500);
      await _shot('01_home_mid');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -1600));
      await _wait(2000);
      await _shot('01_home_bottom');
      await _measure('01_home_bottom');
    } catch (e) {
      _say('PERF 01_home_bottom ERROR $e');
    }
    await screen(Routes.lawyersFiltered(view: 'areas'), '02_xizmatlar', scroll: true);
    await screen(Routes.ai, '03_ai', settle: 5500, scroll: true);
    await screen(Routes.orders, '04_buyurtmalar', scroll: true);
    await screen(Routes.clientProfile, '05_profil', scroll: true);
    await screen(Routes.urgent, '06_tezkor', scroll: true);
    await screen(Routes.sos, '07_sos', scroll: true);
    await screen(Routes.documentTemplate(documentsPreviewTemplateId), '09_shablon', scroll: true);
    // Hujjat ko'ruvchisi (ildiz navigatorida oddiy sahifa).
    try {
      final ctx = rootNavigatorKey.currentContext!;
      unawaited(
        openDocViewer(ctx, const DocViewerArgs(title: docViewerCyrlTitle, source: DocSource.text(docViewerCyrlText))),
      );
      await _wait(2500);
      await _shot('10_doc_viewer');
      await _measure('10_doc_viewer');
      rootNavigatorKey.currentState?.pop();
      await _wait(800);
    } catch (e) {
      _say('PERF 10_doc_viewer ERROR $e');
    }
    // Bosh sahifaga qaytish: tepada AI maydoni va bannerlar.
    await screen(Routes.clientHome, '11_home_again', settle: 2000);
  });

  testWidgets('perf: sotuvchi', (tester) async {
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
    Future<void> screen(String path, String name, {bool scroll = false}) async {
      try {
        container.read(routerProvider).go(path);
        await _wait(2500);
        await _shot(name);
        await _measure(name);
        if (scroll) {
          final s = find.byType(Scrollable);
          if (s.evaluate().isNotEmpty) {
            await tester.drag(s.first, const Offset(0, -700));
            await _wait(1500);
            await _shot('${name}_b');
          }
        }
      } catch (e) {
        _say('PERF $name ERROR $e');
      }
    }

    await _wait(2500);
    await screen(Routes.cabinet, '20_s_kabinet', scroll: true);
    await screen(Routes.sellerRequestsAt(Routes.sectionOrders), '21_s_buyurtmalar', scroll: true);
    await screen(Routes.sellerRequests, '22_s_sorovlar');
    await screen(Routes.sellerProfile, '23_s_profil', scroll: true);
  });

  testWidgets('perf: kirish (intro + welcome)', (tester) async {
    await initializeDateFormatting();
    _installFrameCounter();
    final prefs = await Prefs.load();
    final timings = <FrameTiming>[];
    void collect(List<FrameTiming> t) => timings.addAll(t);
    SchedulerBinding.instance.addTimingsCallback(collect);
    final start = _frames;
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
    await _wait(1200);
    await _shot('30_intro_mid');
    await _wait(2500);
    _say('CPU:30_intro_b');
    SchedulerBinding.instance.removeTimingsCallback(collect);
    final raster = [for (final t in timings) t.rasterDuration.inMicroseconds]..sort();
    final build = [for (final t in timings) t.buildDuration.inMicroseconds]..sort();
    _say(
      'PERF 30_intro frames=${_frames - start} timings=${timings.length} '
      'build_ms p90=${(_pct(build, .9) / 1000).toStringAsFixed(1)} max=${(_pct(build, 1) / 1000).toStringAsFixed(1)} '
      'raster_ms p90=${(_pct(raster, .9) / 1000).toStringAsFixed(1)} max=${(_pct(raster, 1) / 1000).toStringAsFixed(1)}',
    );
    await _wait(1500);
    await _shot('31_welcome');
    await _measure('31_welcome');
  });
}
