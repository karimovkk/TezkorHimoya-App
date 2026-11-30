// Kichik trend chizig'i (Sparkline): ko'rinish turi, nuqtalar joyi, silliq
// egri chiziq nuqtalar orasida "toshib" ketmasligi (monoton kubik), oxirgi
// nuqtadagi doira, ma'lumotsiz chiziq, ranglar (yorug'/qorong'i), qayta
// chizish qoidasi, ekran o'quvchidan yashirinligi va animatsiyasizligi.
import 'package:flutter/rendering.dart' show RenderCustomPaint;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/sparkline.dart';

Future<void> _pump(WidgetTester tester, Widget child, {bool dark = false, Size size = const Size(88, 20)}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: Scaffold(
          body: Center(
            child: SizedBox.fromSize(size: size, child: child),
          ),
        ),
      ),
    );

SparklinePainter _painter(WidgetTester tester) =>
    tester
            .renderObject<RenderCustomPaint>(
              find.descendant(of: find.byType(Sparkline), matching: find.byType(CustomPaint)),
            )
            .painter!
        as SparklinePainter;

/// Yo'l bo'ylab har 0,25 pt dagi nuqtalar.
List<Offset> _samples(Path path) => [
  for (final m in path.computeMetrics())
    for (var d = 0.0; d <= m.length; d += 0.25) m.getTangentForOffset(d)!.position,
];

void main() {
  group('shapeOf', () {
    test('no data or all zeros — muted', () {
      expect(SparklinePainter.shapeOf(const []), SparkShape.empty);
      expect(SparklinePainter.shapeOf(const [0, 0, 0, 0, 0, 0, 0, 0]), SparkShape.empty);
    });

    test('the same non-zero value — flat line with the dot', () {
      expect(SparklinePainter.shapeOf(const [5, 5, 5, 5, 5, 5, 5, 5]), SparkShape.flat);
      expect(SparklinePainter.shapeOf(const [3]), SparkShape.flat);
    });

    test('changing values — curve', () {
      expect(SparklinePainter.shapeOf(const [0, 0, 0, 1, 0, 0, 0, 0]), SparkShape.curve);
      expect(SparklinePainter.shapeOf(const [14, 15, 15, 17, 18, 20, 22, 24]), SparkShape.curve);
    });
  });

  group('pointsOf', () {
    const inset = EdgeInsets.fromLTRB(1, 4.5, 4.5, 4.5);
    const size = Size(88, 20);

    test('evenly spaced from the left edge to the right edge inside the insets', () {
      final p = SparklinePainter.pointsOf(const [2, 4, 3, 5, 2, 6, 4, 5], size, inset);
      expect(p, hasLength(8));
      expect(p.first.dx, 1);
      expect(p.last.dx, closeTo(88 - 4.5, 1e-9));
      for (var i = 1; i < p.length; i++) {
        expect(p[i].dx - p[i - 1].dx, closeTo((88 - 5.5) / 7, 1e-9));
      }
    });

    test('the smallest value sits on the bottom edge, the largest on the top', () {
      final p = SparklinePainter.pointsOf(const [2, 4, 3, 5, 2, 6, 4, 5], size, inset);
      expect(p[0].dy, closeTo(20 - 4.5, 1e-9));
      expect(p[4].dy, closeTo(20 - 4.5, 1e-9));
      expect(p[5].dy, closeTo(4.5, 1e-9));
    });

    test('equal values — the middle; one value — the right end', () {
      for (final o in SparklinePainter.pointsOf(const [5, 5, 5], size, inset)) {
        expect(o.dy, closeTo(10, 1e-9));
      }
      final one = SparklinePainter.pointsOf(const [7], size, inset);
      expect(one.single, const Offset(88 - 4.5, 10));
    });

    test('a `List<int>` works (no `reduce` type error) and a tiny box never goes negative', () {
      final ints = <int>[1, 2, 3];
      expect(SparklinePainter.pointsOf(ints, size, inset), hasLength(3));
      final tiny = SparklinePainter.pointsOf(ints, const Size(2, 2), inset);
      for (final o in tiny) {
        expect(o.dx.isFinite && o.dy.isFinite, isTrue);
      }
    });
  });

  group('pathOf — smooth but never overshoots', () {
    const inset = EdgeInsets.fromLTRB(1, 4.5, 4.5, 4.5);

    for (final values in const [
      [2, 4, 3, 5, 2, 6, 4, 5],
      [0, 0, 0, 1, 0, 0, 0, 0],
      [0, 9, 0, 9, 0, 9, 0, 9],
      [14, 15, 15, 17, 18, 20, 22, 24],
      [1, 1, 1, 1, 1, 1, 1, 30],
      [30, 1, 1, 1, 1, 1, 1, 1],
    ]) {
      test('$values: every segment stays between its two points', () {
        final p = SparklinePainter.pointsOf(values, const Size(120, 30), inset);
        final samples = _samples(SparklinePainter.pathOf(p));
        expect(samples, isNotEmpty);
        for (final s in samples) {
          var i = 0;
          while (i < p.length - 2 && s.dx > p[i + 1].dx) {
            i++;
          }
          final lo = p[i].dy < p[i + 1].dy ? p[i].dy : p[i + 1].dy;
          final hi = p[i].dy > p[i + 1].dy ? p[i].dy : p[i + 1].dy;
          expect(s.dy, inInclusiveRange(lo - 0.05, hi + 0.05), reason: 'x=${s.dx}');
        }
        // Chiziq aynan nuqtalardan o'tadi.
        final ends = samples.first;
        expect(ends.dx, closeTo(p.first.dx, 0.01));
        expect(ends.dy, closeTo(p.first.dy, 0.01));
      });
    }

    test('a flat run stays flat', () {
      final p = SparklinePainter.pointsOf(const [3, 3, 3, 9], const Size(90, 30), inset);
      for (final s in _samples(SparklinePainter.pathOf(p)).where((s) => s.dx <= p[2].dx)) {
        expect(s.dy, closeTo(p.first.dy, 0.05));
      }
    });
  });

  group('painting', () {
    testWidgets('curve: one stroke in primary and the end dot with a ring in the card colour', (tester) async {
      await _pump(tester, const Sparkline(values: [2, 4, 3, 5, 2, 6, 4, 5]));
      final cs = AppTheme.light().colorScheme;
      final paint = find.descendant(of: find.byType(Sparkline), matching: find.byType(CustomPaint));
      expect(
        paint,
        paints
          ..path(color: cs.primary, strokeWidth: 2, style: PaintingStyle.stroke)
          ..circle(color: cs.surface, radius: 4.5)
          ..circle(color: cs.primary, radius: 3),
      );
      final dot = _painter(tester);
      expect(dot.ringColor, cs.surface);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no data: one thin grey line, no dot', (tester) async {
      await _pump(tester, const Sparkline(values: [0, 0, 0, 0, 0, 0, 0, 0]));
      final cs = AppTheme.light().colorScheme;
      final paint = find.descendant(of: find.byType(Sparkline), matching: find.byType(CustomPaint));
      expect(paint, paints..line(color: cs.outline, strokeWidth: SparklinePainter.mutedStroke));
      expect(paint, isNot(paints..circle()));
      expect(paint, isNot(paints..path()));
    });

    testWidgets('flat non-zero: a straight line in the middle and the dot', (tester) async {
      await _pump(tester, const Sparkline(values: [5, 5, 5, 5]));
      final paint = find.descendant(of: find.byType(Sparkline), matching: find.byType(CustomPaint));
      expect(
        paint,
        paints
          ..path()
          ..circle()
          ..circle(x: 88 - 4.5, y: 10, radius: 3),
      );
    });

    testWidgets('dark theme: the ring matches the dark card (surfaceContainerLow)', (tester) async {
      await _pump(tester, const Sparkline(values: [1, 2, 3]), dark: true);
      final cs = AppTheme.dark().colorScheme;
      final p = _painter(tester);
      expect(p.ringColor, cs.surfaceContainerLow);
      expect(p.color, cs.primary);
      expect(p.mutedColor, cs.outline);
    });

    testWidgets('a zero-size box paints nothing and throws nothing', (tester) async {
      await _pump(tester, const Sparkline(values: [1, 5, 2]), size: Size.zero);
      expect(tester.takeException(), isNull);
      await _pump(tester, const Sparkline(values: [1, 5, 2]), size: const Size(3, 3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('hidden from screen readers; no animation (no frames scheduled)', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, const Sparkline(values: [2, 4, 3, 5]));
      expect(find.descendant(of: find.byType(Sparkline), matching: find.byType(ExcludeSemantics)), findsOneWidget);
      await tester.pump();
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      handle.dispose();
    });
  });

  group('shouldRepaint', () {
    SparklinePainter p(List<num> v, {Color color = const Color(0xFF0055F0)}) => SparklinePainter(
      values: v,
      color: color,
      mutedColor: const Color(0xFFC6CAD3),
      ringColor: const Color(0xFFFFFFFF),
    );

    test('only when values or colours change', () {
      expect(p(const [1, 2, 3]).shouldRepaint(p(const [1, 2, 3])), isFalse);
      expect(p(<int>[1, 2, 3]).shouldRepaint(p(const [1, 2, 3])), isFalse);
      expect(p(const [1, 2, 4]).shouldRepaint(p(const [1, 2, 3])), isTrue);
      expect(p(const [1, 2, 3], color: const Color(0xFF000000)).shouldRepaint(p(const [1, 2, 3])), isTrue);
    });
  });

  // 2026-11-28 ("Natijalarim" — wow): chiziq bir marta chizilib chiqadi, keyin tinch; kamaytirilgan harakatda — darhol.
  testWidgets('animate: draws in once (0 → 1), then no frames; reduce motion — at once', (tester) async {
    double progress() =>
        (tester
                    .widget<CustomPaint>(
                      find.descendant(of: find.byType(Sparkline), matching: find.byType(CustomPaint)),
                    )
                    .painter!
                as SparklinePainter)
            .progress;
    Widget host({bool still = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: const Center(
          child: SizedBox(width: 120, height: 24, child: Sparkline(values: [1, 3, 2, 5], animate: true)),
        ),
      ),
    );
    await tester.pumpWidget(host());
    expect(progress(), 0);
    await tester.pump(const Duration(milliseconds: 450));
    expect(progress(), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(progress(), 1);
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(host(still: true));
    expect(progress(), 1, reason: 'reduce motion — drawn at once');
  });
}
