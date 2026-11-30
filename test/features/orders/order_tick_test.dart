import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/case_header.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_case_card.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_tile.dart';

import '../../../test_preview/fakes/orders_fakes.dart';
import '../../helpers/app_harness.dart';

// Buyurtma sanog'i (2026-11-21, issiqlik tekshiruvi): har soniyada faqat
// sanoqli joy (holat qatori, baholash tugmasi) qayta quriladi — karta boshi,
// nomi va kuzatuv (halqa bir pikselga qisqarmaguncha) o'sha-o'sha nusxa;
// ekrandagi hamma sanoq bitta umumiy soatda.

void main() {
  final now = DateTime.now().toUtc();
  final rows = {for (final r in previewOrderRows(now)) r['id'] as String: MarketOrder.fromJson(r, now: now)};

  Future<void> pumpTiles(WidgetTester tester, List<String> ids) => tester.pumpWidget(
    appHarness(
      Scaffold(
        body: ListView(
          children: [for (final id in ids) OrderTile(order: rows[id]!, onTap: () {}, onChat: () {})],
        ),
      ),
    ),
  );

  testWidgets('awaiting card: each second only the state bar is rebuilt', (tester) async {
    await pumpTiles(tester, [ordersPreviewAwaitingOrderId]);
    final header = tester.widget<CaseHeader>(find.byType(CaseHeader));
    final title = tester.widget<LineFitText>(find.byType(LineFitText));
    final track = tester.widget<CaseStepTrack>(find.byType(CaseStepTrack));
    final bar = tester.widget<StateBar>(find.byType(StateBar));
    expect(bar.time, matches(RegExp(r'^\d{2}:\d{2}$')), reason: 'the countdown sits in the state bar');

    await tester.pump(const Duration(seconds: 1));
    expect(identical(tester.widget<CaseHeader>(find.byType(CaseHeader)), header), isTrue);
    expect(identical(tester.widget<LineFitText>(find.byType(LineFitText)), title), isTrue);
    expect(identical(tester.widget<CaseStepTrack>(find.byType(CaseStepTrack)), track), isTrue);
    expect(identical(tester.widget<StateBar>(find.byType(StateBar)), bar), isFalse, reason: 'the countdown ticks');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the ring is redrawn once it shrinks by a pixel, not every second', (tester) async {
    // 30 daqiqalik halqa, 3× ekran: yoy ~460 piksel — bir piksel ≈ 4 soniya.
    expect(OrderCaseCard.ringSteps(CaseStepTrack.nodeSize, 3), inInclusiveRange(440, 480));
    expect(OrderCaseCard.ringSteps(38, 2), inInclusiveRange(270, 290));
  });

  testWidgets('several timed cards share one clock and tick in the same frame', (tester) async {
    await pumpTiles(tester, [ordersPreviewAwaitingOrderId, ordersPreviewResolutionOrderId, ordersPreviewDoneOrderId]);
    // Har kartada ikkita kichik sanoq (kuzatuv/doira va pastki joy/tugma) — hammasi bitta soatda.
    expect(CaseCountdown.debugTickingCount, 6);
    expect(CaseCountdown.debugClockRunning, isTrue);
    await tester.pumpWidget(const SizedBox());
    expect(CaseCountdown.debugClockRunning, isFalse);
  });

  testWidgets('compact card with the rating window: the button ticks, the rest stays', (tester) async {
    await pumpTiles(tester, [ordersPreviewDoneOrderId]);
    final title = tester.widget<LineFitText>(find.byType(LineFitText));
    final node = tester.widget<CaseStepNode>(find.byType(CaseStepNode));
    final button = tester.widget<WideButton>(find.byType(WideButton));
    expect(node.ring, isNotNull, reason: 'the 15-minute rating window ring');

    await tester.pump(const Duration(seconds: 1));
    expect(identical(tester.widget<LineFitText>(find.byType(LineFitText)), title), isTrue);
    expect(identical(tester.widget<CaseStepNode>(find.byType(CaseStepNode)), node), isTrue);
    expect(identical(tester.widget<WideButton>(find.byType(WideButton)), button), isFalse);
    await tester.pumpWidget(const SizedBox());
  });
}
