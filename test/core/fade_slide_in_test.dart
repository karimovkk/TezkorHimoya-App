import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';

import '../helpers/app_harness.dart';

// Paydo bo'lish animatsiyasi (2026-11-21, iPhone 11 Pro'dagi qotish): sahifa
// ochilganda (ro'yxat boshida) avvalgidek so'nib chiqadi; ro'yxat surilgan
// paytda yaratilgan element (pastdagi yangi qator yoki surib qaytarilganda
// qayta qurilgan bo'lim) — darhol joyida, kechikishsiz.

double _opacityOf(WidgetTester tester, Finder item) => tester
    .widget<FadeTransition>(find.descendant(of: item, matching: find.byType(FadeTransition)).first)
    .opacity
    .value;

Widget _list(ScrollController controller, {int count = 40}) => ListView.builder(
  controller: controller,
  itemCount: count,
  itemBuilder: (context, i) => FadeSlideIn(
    key: ValueKey('row-$i'),
    delay: const Duration(milliseconds: 200),
    child: SizedBox(height: 120, child: Text('row $i')),
  ),
);

void main() {
  testWidgets('at the top of a list: fades in as before (with its delay)', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(appHarness(Scaffold(body: _list(controller))));
    expect(_opacityOf(tester, find.byKey(const ValueKey('row-0'))), 0);
    await tester.pump(const Duration(milliseconds: 300));
    final mid = _opacityOf(tester, find.byKey(const ValueKey('row-0')));
    expect(mid, greaterThan(0));
    expect(mid, lessThan(1));
    await tester.pumpAndSettle();
    expect(_opacityOf(tester, find.byKey(const ValueKey('row-0'))), 1);
  });

  testWidgets('rows built while the list is scrolled appear at once', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(appHarness(Scaffold(body: _list(controller))));
    await tester.pumpAndSettle();

    // Pastga: yangi qatorlar shu kadrning o'zida to'liq ko'rinadi.
    controller.jumpTo(2400);
    await tester.pump();
    final row = find.byKey(const ValueKey('row-21'));
    expect(row, findsOneWidget);
    expect(_opacityOf(tester, row), 1);
    expect(tester.hasRunningAnimations, isFalse, reason: 'no fade-in tickers while scrolling');

    // Tepaga qaytish: ekrandan chiqib qayta qurilgan bo'limlar qayta "so'nib chiqmaydi".
    controller.jumpTo(120);
    await tester.pump();
    expect(find.byKey(const ValueKey('row-1')), findsOneWidget);
    expect(_opacityOf(tester, find.byKey(const ValueKey('row-1'))), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('inside a horizontal row of a scrolled page: at once as well', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      appHarness(
        Scaffold(
          body: ListView.builder(
            controller: controller,
            itemCount: 30,
            itemBuilder: (context, i) => SizedBox(
              height: 120,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var j = 0; j < 3; j++)
                    FadeSlideIn(
                      key: ValueKey('cell-$i-$j'),
                      child: SizedBox(width: 100, child: Text('$i/$j')),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    controller.jumpTo(1800);
    await tester.pump();
    final cell = find.byKey(const ValueKey('cell-16-0'));
    expect(cell, findsOneWidget);
    expect(_opacityOf(tester, cell), 1);
  });

  testWidgets('outside any scrollable: unchanged (animates)', (tester) async {
    await tester.pumpWidget(
      appHarness(const Scaffold(body: Center(child: FadeSlideIn(child: Text('alone'))))),
    );
    expect(_opacityOf(tester, find.byType(FadeSlideIn)), 0);
    await tester.pumpAndSettle();
    expect(_opacityOf(tester, find.byType(FadeSlideIn)), 1);
  });
}
