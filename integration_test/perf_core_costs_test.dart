// Unumdorlik: umumiy "arzon" qismlar (2026-11-21, issiqlik tekshiruvi
// tuzatishlari) — simulyatorda, kadr "darvozasi" bilan (faqat ilova so'ragan
// kadrlar sanaladi; `perf_audit_idle_test` dagidek):
//
// - Buyurtmalar ro'yxati (3 ta sanoqli karta): bitta umumiy soniya soati —
//   soniyasiga bitta kadr, kadrda faqat sanoq joyi quriladi;
// - yuklanish skeleti: eski (har quti o'z ticker'i, har kadrda qayta qurish)
//   va yangi (bitta umumiy to'lqin) — bir xil 48 ta quti;
// - uzun hujjat: bir urinishdagi bo'linish (eski) qancha vaqt asosiy oqimni
//   band qiladi va bo'lib-bo'lib bo'linishda (yangi) eng uzun kadr.
//
//   UDID=<simulyator> tool/design_tour.sh integration_test/perf_core_costs_test.dart img-live
//
// Faqat diagnostika; tarmoq yo'q (soxta ma'lumot).
import 'dart:ui' show FrameTiming;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_layout.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_tile.dart';

import '../test_preview/fakes/doc_viewer_fakes.dart';
import '../test_preview/fakes/orders_fakes.dart';

bool _gateOn = false;

/// Faqat framework so'ragan kadrlar chiziladi (test binding'ning o'z
/// so'rovlari o'tkazib yuboriladi) — haqiqiy qurilmadagidek.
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

int _frames = 0;
bool _hook = false;

void _installFrameCounter() {
  if (_hook) return;
  _hook = true;
  SchedulerBinding.instance.addPersistentFrameCallback((_) => _frames++);
}

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

// ignore: avoid_print
void _say(String s) => print(s);

int _pct(List<int> v, double p) => v.isEmpty ? 0 : v[((v.length - 1) * p).round()];

/// [ms] davomida: kadrlar, eng ko'p ticker, qurish/chizish vaqtlari.
Future<void> _measure(String name, {int ms = 5000}) async {
  final timings = <FrameTiming>[];
  void collect(List<FrameTiming> t) => timings.addAll(t);
  SchedulerBinding.instance.addTimingsCallback(collect);
  final start = _frames;
  final sw = Stopwatch()..start();
  var maxT = 0;
  while (sw.elapsedMilliseconds < ms) {
    await _wait(100);
    final n = SchedulerBinding.instance.transientCallbackCount;
    if (n > maxT) maxT = n;
  }
  final frames = _frames - start;
  final elapsed = sw.elapsedMilliseconds;
  await _wait(300);
  SchedulerBinding.instance.removeTimingsCallback(collect);
  final build = [for (final t in timings) t.buildDuration.inMicroseconds]..sort();
  final raster = [for (final t in timings) t.rasterDuration.inMicroseconds]..sort();
  String ms1(int v) => (v / 1000).toStringAsFixed(2);
  _say(
    'PERF $name frames=$frames fps=${(frames * 1000 / elapsed).toStringAsFixed(1)} maxTickers=$maxT '
    'build_ms p50=${ms1(_pct(build, .5))} p90=${ms1(_pct(build, .9))} max=${ms1(_pct(build, 1))} '
    'raster_ms p50=${ms1(_pct(raster, .5))} p90=${ms1(_pct(raster, .9))}',
  );
}

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.light(),
  locale: const Locale('uz'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  debugShowCheckedModeBanner: false,
  home: home,
);

/// Eski skelet (2026-11-21 gacha): har quti o'z `AnimationController`i bilan,
/// har kadrda `Container` qayta quriladi — taqqoslash uchun aynan nusxa.
class _OldSkeleton extends StatefulWidget {
  const _OldSkeleton({this.width, this.height = 14});

  final double? width;
  final double height;

  @override
  State<_OldSkeleton> createState() => _OldSkeletonState();
}

class _OldSkeletonState extends State<_OldSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * 2 - 0.5;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: LinearGradient(
              colors: [cs.surfaceContainer, cs.surfaceContainerLowest, cs.surfaceContainer],
              stops: [(t - 0.3).clamp(0.0, 1.0), t.clamp(0.0, 1.0), (t + 0.3).clamp(0.0, 1.0)],
            ),
          ),
        );
      },
    );
  }
}

/// 48 ta quti (Buyurtmalar skeleti kabi): [old] — eski quti.
Widget _boxes({required bool old}) => Scaffold(
  body: SafeArea(
    child: Wrap(
      spacing: 8,
      runSpacing: 10,
      children: [
        for (var i = 0; i < 48; i++)
          old
              ? _OldSkeleton(width: 40.0 + (i % 5) * 20, height: 14 + (i % 3) * 6)
              : Skeleton(width: 40.0 + (i % 5) * 20, height: 14 + (i % 3) * 6),
      ],
    ),
  ),
);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('core costs', (tester) async {
    final now = DateTime.now().toUtc();
    final rows = {for (final r in previewOrderRows(now)) r['id'] as String: MarketOrder.fromJson(r, now: now)};
    final timed = [ordersPreviewAwaitingOrderId, ordersPreviewResolutionOrderId, ordersPreviewDoneOrderId];

    await tester.pumpWidget(_app(const Scaffold(body: SizedBox())));
    await _wait(1500);
    _installGate();
    _installFrameCounter();

    // 1) Sanoqli kartalar.
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final id in timed) ...[
                OrderTile(order: rows[id]!, onTap: () {}, onChat: () {}),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
    await _wait(2000);
    await _measure('orders_timed_cards');

    // 2) Skelet: eski va yangi.
    await tester.pumpWidget(_app(_boxes(old: true)));
    await _wait(1500);
    await _measure('skeleton48_old');
    await tester.pumpWidget(_app(_boxes(old: false)));
    await _wait(1500);
    await _measure('skeleton48_new');
    await tester.pumpWidget(_app(const Scaffold(body: SizedBox())));
    await _wait(1000);

    // 3) Uzun hujjat (~120 bet): eski — bir urinishda; yangi — bo'lib-bo'lib.
    final blocks = parseDocText(docViewerLongText(800));
    final sw = Stopwatch()..start();
    final whole = DocLayout.of(blocks);
    final oneGo = sw.elapsedMilliseconds;
    final pages = whole.pageCount;
    whole.dispose();
    _say('PERF doc_layout_one_go pages=$pages main_thread_blocked_ms=$oneGo');

    // Bo'linish paytida ekranda skelet to'lqini — kadrlar uzilmasligi ko'rinadi.
    await tester.pumpWidget(_app(_boxes(old: false)));
    await _wait(500);
    final timings = <FrameTiming>[];
    void collect(List<FrameTiming> t) => timings.addAll(t);
    SchedulerBinding.instance.addTimingsCallback(collect);
    final frames0 = _frames;
    var slices = 0;
    var worst = 0;
    final total = Stopwatch()..start();
    final job = DocLayoutJob(blocks);
    while (true) {
      final s = Stopwatch()..start();
      final done = job.step(DocLayout.slice);
      final took = s.elapsedMicroseconds;
      if (took > worst) worst = took;
      slices++;
      if (done) break;
      await Future<void>.delayed(Duration.zero);
    }
    total.stop();
    job.result.dispose();
    await _wait(300);
    SchedulerBinding.instance.removeTimingsCallback(collect);
    final gaps = [for (final t in timings) t.totalSpan.inMicroseconds]..sort();
    _say(
      'PERF doc_layout_slices pages=${job.result.pageCount} slices=$slices total_ms=${total.elapsedMilliseconds} '
      'longest_slice_ms=${(worst / 1000).toStringAsFixed(1)} frames_during=${_frames - frames0} '
      'frame_total_ms_max=${(_pct(gaps, 1) / 1000).toStringAsFixed(1)}',
    );
    await tester.pumpWidget(_app(const Scaffold(body: SizedBox())));
    await _wait(500);
  });
}
