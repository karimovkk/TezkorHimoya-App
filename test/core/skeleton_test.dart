import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

import '../helpers/app_harness.dart';

// Yuklanish skeleti (2026-11-21, issiqlik tekshiruvi): ekrandagi hamma quti
// bitta umumiy to'lqin soatidan yuradi (avval har biri o'z ticker'i bilan —
// bir sahifada 48 ta); ko'rinmasa va "Harakatni kamaytirish"da — soat yo'q;
// o'lcham avvalgi `Container` bilan bir xil.

Widget _boxes(int n) => ListView(
  children: [
    for (var i = 0; i < n; i++) const Padding(padding: EdgeInsets.all(4), child: Skeleton(width: 200, height: 12)),
  ],
);

void main() {
  testWidgets('many boxes share one shimmer ticker; it stops when they are gone', (tester) async {
    await tester.pumpWidget(appHarness(Scaffold(body: _boxes(1))));
    await tester.pump(const Duration(seconds: 1));
    final one = SchedulerBinding.instance.transientCallbackCount;
    expect(one, 1, reason: 'the shimmer ticker');
    await tester.pumpWidget(appHarness(Scaffold(body: _boxes(24))));
    await tester.pump(const Duration(seconds: 1));
    expect(Skeleton.debugShimmerUsers, 24);
    expect(Skeleton.debugShimmerRunning, isTrue);
    expect(SchedulerBinding.instance.transientCallbackCount, one, reason: '24 boxes — still one ticker');

    // Har kadrda to'lqin siljiydi (qayta chiziladi), quti qayta qurilmaydi.
    final before = tester.widget<Skeleton>(find.byType(Skeleton).first);
    await tester.pump(const Duration(milliseconds: 350));
    expect(identical(tester.widget<Skeleton>(find.byType(Skeleton).first), before), isTrue);

    await tester.pumpWidget(appHarness(const Scaffold(body: SizedBox())));
    expect(Skeleton.debugShimmerUsers, 0);
    expect(Skeleton.debugShimmerRunning, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
  });

  testWidgets('hidden (TickerMode off) boxes leave the clock; shown again — they rejoin', (tester) async {
    var on = true;
    late StateSetter set;
    await tester.pumpWidget(
      appHarness(
        StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return Scaffold(
              body: TickerMode(enabled: on, child: _boxes(5)),
            );
          },
        ),
      ),
    );
    expect(Skeleton.debugShimmerUsers, 5);
    set(() => on = false);
    await tester.pump();
    expect(Skeleton.debugShimmerUsers, 0);
    expect(Skeleton.debugShimmerRunning, isFalse, reason: 'nothing visible — no frames');
    await tester.pump(const Duration(seconds: 2));
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

    set(() => on = true);
    await tester.pump();
    expect(Skeleton.debugShimmerUsers, 5);
    expect(Skeleton.debugShimmerRunning, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reduce motion (iOS or Android setting): no shimmer clock at all', (tester) async {
    for (final reduce in [
      (MediaQueryData d) => d.copyWith(disableAnimations: true),
      (MediaQueryData d) => d.copyWith(reduceMotion: true),
    ]) {
      await tester.pumpWidget(
        appHarness(
          Builder(
            builder: (context) => MediaQuery(
              data: reduce(MediaQuery.of(context)),
              child: Scaffold(body: _boxes(6)),
            ),
          ),
        ),
      );
      expect(find.byType(Skeleton), findsNWidgets(6));
      expect(Skeleton.debugShimmerUsers, 0);
      expect(Skeleton.debugShimmerRunning, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('size rules are the old Container ones: full width without a width, 0 in unbounded space', (
    tester,
  ) async {
    await tester.pumpWidget(
      appHarness(
        const Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(key: ValueKey('full')),
              Skeleton(key: ValueKey('fixed'), width: 120, height: 30, radius: 15),
              Row(children: [Skeleton(key: ValueKey('row'))]),
            ],
          ),
        ),
      ),
    );
    final screen = tester.getSize(find.byType(Scaffold));
    expect(tester.getSize(find.byKey(const ValueKey('full'))), Size(screen.width, 14));
    expect(tester.getSize(find.byKey(const ValueKey('fixed'))), const Size(120, 30));
    expect(tester.getSize(find.byKey(const ValueKey('row'))), const Size(0, 14));
    await tester.pumpWidget(const SizedBox());
  });
}
