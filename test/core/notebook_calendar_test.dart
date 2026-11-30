import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calendar/month_marks.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_calendar.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/notebook_page.dart';
import 'package:tezkor_himoya_app/core/widgets/calendar/spiral_rings.dart';
import 'package:tezkor_himoya_app/core/widgets/page_flip.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_calendar.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import '../features/calendar/calendar_test_harness.dart';

// Daftar-kalendar (bosh sahifa va "Kalendar" sahifasi — bitta vidjet,
// 2026-11-24): 42 kunlik varaq, bugun / tanlangan kun, nuqtalar, ‹ › va
// surish, varaqlanish (halqalar joyida), haqiqiy shriftlar bilan
// 320–430 pt × uz / uz_Cyrl / ru / en × ×1 / ×1,3 / ×2 — hech narsa
// kesilmaydi, kataklar ≥ 48 pt.

final _today = DateTime(2026, 11, 24);

/// Sinov sahifasi: kalendar va qaytgan qiymatlar.
class _Host extends StatefulWidget {
  const _Host({this.selectable = true});

  final bool selectable;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  DateTime month = DateTime(2026, 11);
  DateTime? selected;
  final shifts = <int>[];
  final taps = <DateTime>[];

  @override
  void initState() {
    super.initState();
    if (widget.selectable) selected = _today;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        NotebookCalendar(
          month: month,
          today: _today,
          selected: selected,
          marks: {DateTime(2026, 11, 24): 2, DateTime(2026, 11, 27): 5, DateTime(2026, 12, 3): 1},
          onShift: (d) => setState(() {
            shifts.add(d);
            month = DateTime(month.year, month.month + d);
          }),
          onSelect: (d) => setState(() {
            taps.add(d);
            if (widget.selectable) selected = d;
          }),
        ),
      ],
    ),
  );
}

Finder _cell(String day) => find.byKey(ValueKey('notebook-day-$day'));

BoxDecoration _circle(WidgetTester tester, String day) =>
    tester
            .widget<AnimatedContainer>(find.descendant(of: _cell(day), matching: find.byType(AnimatedContainer)))
            .decoration!
        as BoxDecoration;

int _dots(WidgetTester tester, String day) => find
    .descendant(
      of: _cell(day),
      matching: find.byWidgetPredicate(
        (w) => w is Container && w.constraints == const BoxConstraints.tightFor(width: 5, height: 5),
      ),
    )
    .evaluate()
    .length;

Future<_HostState> _pump(WidgetTester tester, {bool selectable = true, double width = 393}) async {
  await pumpScreen(
    tester,
    _Host(selectable: selectable),
    overrides: const [],
    width: width,
    height: 900,
  );
  return tester.state<_HostState>(find.byType(_Host));
}

void main() {
  testWidgets('a 42-day page; today glows when nothing is selected; marks → 1 to 3 dots', (tester) async {
    await _pump(tester, selectable: false);
    final cells = find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('notebook-day-'),
    );
    expect(cells, findsNWidgets(42), reason: 'always 6 weeks — pages are the same height');
    expect(_cell('2026-10-26'), findsOneWidget, reason: 'starts on the Monday before the 1st');
    expect(_cell('2026-12-06'), findsOneWidget);
    expect(_circle(tester, '2026-11-24').gradient, isNotNull, reason: 'today — blue glow');
    expect(_circle(tester, '2026-11-25').gradient, isNull);
    expect(_dots(tester, '2026-11-24'), 2);
    expect(_dots(tester, '2026-11-27'), 3, reason: 'at most three dots');
    expect(_dots(tester, '2026-11-25'), 0);
    expect(_dots(tester, '2026-12-03'), 1, reason: 'next month days keep their dots (faded)');
    expect(find.text('Noyabr 2026'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets('selected day — white disc; today, when not selected — blue ring', (tester) async {
    final host = await _pump(tester);
    expect(_circle(tester, '2026-11-24').gradient, isNotNull, reason: 'today selected — glow');
    await tester.tap(_cell('2026-11-26'));
    await frames(tester, 4);
    expect(host.taps.single, DateTime(2026, 11, 26));
    expect(_circle(tester, '2026-11-26').color, Colors.white);
    expect(_circle(tester, '2026-11-24').gradient, isNull);
    expect(_circle(tester, '2026-11-24').border, isNotNull, reason: 'today — ring');
    await closeScreen(tester);
  });

  testWidgets('‹ › and swipes change the month; a short drag does nothing; the page turns', (tester) async {
    final host = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('notebook-next')));
    await tester.pump();
    expect(host.shifts, [1]);
    expect(find.byType(PageFlipLayer), findsNWidgets(2), reason: 'the page turns');
    await tester.pumpAndSettle();
    expect(find.byType(PageFlipLayer), findsOneWidget);
    expect(find.text('Dekabr 2026'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('notebook-prev')));
    await tester.pumpAndSettle();
    expect(host.shifts, [1, -1]);

    await tester.fling(_cell('2026-11-11'), const Offset(-240, 0), 1200);
    await tester.pumpAndSettle();
    expect(host.shifts.last, 1, reason: 'swipe left — next month');
    await tester.fling(_cell('2026-12-09'), const Offset(240, 0), 1200);
    await tester.pumpAndSettle();
    expect(host.shifts.last, -1, reason: 'swipe right — previous month');

    final count = host.shifts.length;
    await tester.drag(_cell('2026-11-11'), const Offset(-30, 0));
    await tester.pumpAndSettle();
    expect(host.shifts, hasLength(count), reason: 'a short slow drag is not a swipe');
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'no frames when idle');
    await closeScreen(tester);
  });

  testWidgets('rapid taps never glitch: ends on the last month, one page left', (tester) async {
    final host = await _pump(tester);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const ValueKey('notebook-next')));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(PageFlipLayer).evaluate().length, lessThanOrEqualTo(4));
    await tester.pumpAndSettle();
    expect(host.month, DateTime(2027, 4));
    expect(find.byType(PageFlipLayer), findsOneWidget);
    expect(find.text('Aprel 2027'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  testWidgets('the rings and ‹ › stay above the pages and do not move while a page turns', (tester) async {
    await _pump(tester);
    final rings = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is SpiralRingsPainter);
    expect(rings, findsOneWidget);
    final before = tester.getRect(find.byKey(const ValueKey('notebook-next')));
    await tester.tap(find.byKey(const ValueKey('notebook-next')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getRect(find.byKey(const ValueKey('notebook-next'))), before);
    expect(rings, findsOneWidget);
    await tester.pumpAndSettle();
    expect(SpiralRingsPainter.countFor(343), inInclusiveRange(6, 11));
    await closeScreen(tester);
  });

  group('home card', () {
    testWidgets('marks from the provider; ‹ › turns the page; dots follow the month', (tester) async {
      await pumpScreen(
        tester,
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [SellerHomeCalendar(today: _today)],
          ),
        ),
        overrides: [
          calendarMonthMarksProvider.overrideWith(
            (ref, month) async => {DateTime(2026, 11, 25): 1, DateTime(2026, 12, 15): 2},
          ),
        ],
        height: 900,
      );
      await frames(tester, 4);
      expect(_dots(tester, '2026-11-25'), 1);
      expect(_circle(tester, '2026-11-24').gradient, isNotNull, reason: 'today glows on the home card');
      await tester.tap(find.byKey(const ValueKey('notebook-next')));
      await tester.pump();
      expect(find.byType(PageFlipLayer), findsNWidgets(2));
      await tester.pumpAndSettle();
      expect(find.text('Dekabr 2026'), findsOneWidget);
      expect(_dots(tester, '2026-12-15'), 2);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await closeScreen(tester);
    });
  });

  group('layout (real fonts)', () {
    setUpAll(loadPreviewFonts);
    for (final width in layoutWidths) {
      for (final lang in layoutLangs) {
        for (final scale in layoutScales) {
          testWidgets('nothing cut, cells ≥ 48 pt ($width pt, $lang, ×$scale)', (tester) async {
            await pumpScreen(
              tester,
              const _Host(),
              overrides: const [],
              width: width,
              lang: lang,
              scale: scale,
              dark: lang == 'ru' && scale == 2,
              height: 1000,
            );
            await tester.tap(_cell('2026-11-26'));
            await frames(tester, 4);
            expectWhole(tester, 'notebook');
            for (final e in find.byKey(const ValueKey('notebook-day-2026-11-26')).evaluate()) {
              final box = e.renderObject! as RenderBox;
              expect(box.size.height, greaterThanOrEqualTo(48), reason: 'day cell height');
              expect(box.size.width, greaterThanOrEqualTo(36), reason: 'day cell width');
            }
            for (final k in ['notebook-prev', 'notebook-next']) {
              final r = tester.getRect(find.byKey(ValueKey(k)));
              expect(r.height, greaterThanOrEqualTo(48));
              expect(r.width, greaterThanOrEqualTo(48));
            }
            // Sarlavha ‹ › tugmalariga tegmaydi.
            final prev = tester.getRect(find.byKey(const ValueKey('notebook-prev')));
            final next = tester.getRect(find.byKey(const ValueKey('notebook-next')));
            final title = tester.getRect(
              find.descendant(of: find.byType(NotebookPage), matching: find.byType(FittedBox)).first,
            );
            expect(title.left, greaterThanOrEqualTo(prev.right));
            expect(title.right, lessThanOrEqualTo(next.left));
            await closeScreen(tester);
          });
        }
      }
    }
  });
}
