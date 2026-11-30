import 'dart:async' show unawaited;
import 'dart:ui' show SemanticsAction;

import 'package:flutter/rendering.dart' show RenderCustomPaint, RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/hand_drawn_arrow.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;

const _screen = Size(393, 852);
const _companionKey = Key('companion');
const _long = 'Vaziyatingizni shu yerga yozing — AI darhol tushuntirib beradi, cho\'ntagingizdagi huquqshunos';

/// A box that "points": the arrow starts at [tipAt] (top-right), it records what it is told.
class _Pointer extends CoachCompanion {
  _Pointer({this.way});

  final Offset? way;
  static const tipAt = Offset(86, 12);
  final aims = <Offset>[];
  final appears = <double>[];

  @override
  Size get size => const Size(90, 100);

  @override
  Widget build(BuildContext context, {required Offset aim, required double appear}) {
    aims.add(aim);
    appears.add(appear);
    return Opacity(
      opacity: appear.clamp(0.0, 1.0),
      child: const ColoredBox(key: _companionKey, color: Colors.amber),
    );
  }

  @override
  Offset tip(Offset aim) => tipAt;

  @override
  Offset? leave(Offset aim) => way;
}

/// A target in the upper part of the screen (the AI input's place on Home).
final _high = Rect.fromLTWH(16, 220, 361, 48);

/// A target in the lower part (centre below 56 % of the height).
final _low = Rect.fromLTWH(16, 640, 361, 100);

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = _screen * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// [reduce] — Android "Animatsiyalarni o'chirish"; [iosReduce] — iOS "Reduce Motion" (faqat `reduceMotion`).
Widget _app(Widget home, {bool reduce = false, bool iosReduce = false}) => MaterialApp(
  theme: AppTheme.light(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce, reduceMotion: iosReduce),
    child: child!,
  ),
  home: home,
);

Widget _view({
  required Rect target,
  String text = 'Write your situation here',
  String action = 'Next',
  String? skip,
  String? back,
  int step = 0,
  int steps = 1,
  CoachCompanion? companion,
}) => CoachMarkView(
  target: target,
  text: text,
  action: action,
  skip: skip,
  back: back,
  step: step,
  steps: steps,
  companion: companion,
);

Finder get _coach => find.byType(CoachMarkView);
Finder get _scrim => find.descendant(
  of: _coach,
  matching: find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_ScrimPainter'),
);
Finder get _dots => find.descendant(of: _coach, matching: find.byType(AnimatedContainer));

HandDrawnArrowPainter _arrow(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: _coach, matching: find.byType(CustomPaint)))
    .map((c) => c.painter)
    .whereType<HandDrawnArrowPainter>()
    .single;

/// What the scrim painter draws now: (the hole — the inner edge of its thick stroke, the stroke's pen, all calls).
({RRect hole, Paint pen, List<Invocation> calls}) _scrimNow(WidgetTester tester) {
  final box = tester.renderObject<RenderCustomPaint>(_scrim);
  final canvas = TestRecordingCanvas();
  box.painter!.paint(canvas, box.size);
  final calls = [for (final r in canvas.invocations) r.invocation];
  final first = calls.firstWhere((c) => c.memberName == #drawRRect);
  final pen = first.positionalArguments[1] as Paint;
  return (hole: (first.positionalArguments[0] as RRect).deflate(pen.strokeWidth / 2), pen: pen, calls: calls);
}

double _opacityOf(WidgetTester tester, Finder f) =>
    tester.widget<Opacity>(find.ancestor(of: f, matching: find.byType(Opacity)).first).opacity;

/// Unmounts everything: the binding then checks that no timer is left behind.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  group('placement', () {
    testWidgets('a target in the upper part: companion under it, text to its right, the arrow from the tip up to it', (
      tester,
    ) async {
      await _phone(tester);
      final companion = _Pointer();
      await tester.pumpWidget(_app(_view(target: _high, companion: companion), reduce: true));
      final hole = _high.inflate(8);
      final box = tester.getRect(find.byKey(_companionKey));
      final text = tester.getRect(find.text('Write your situation here'));
      expect(box.top, greaterThan(hole.bottom), reason: 'the companion is under the target');
      expect(box.size, const Size(90, 100));
      expect(text.top, greaterThan(hole.bottom));
      expect(text.left, greaterThanOrEqualTo(box.right), reason: 'the text is to the right of the companion');
      expect(text.top, greaterThan(box.top), reason: 'the text starts below the fingertip line');

      final arrow = _arrow(tester);
      expect(arrow.from, offsetMoreOrLessEquals(box.topLeft + _Pointer.tipAt, epsilon: 0.01));
      expect(arrow.to.dy, inInclusiveRange(hole.bottom, hole.bottom + 20), reason: 'ends just under the hole');
      expect(arrow.to.dx, inInclusiveRange(hole.left, hole.right));
      expect(arrow.from.dy, greaterThan(arrow.to.dy), reason: 'points up');
      expect(arrow.leave, const Offset(0, -1), reason: 'by default out of the fingertip upwards');
      expect(arrow.arrive, const Offset(0, -1), reason: 'into the target from below');
      // The companion is told where the arrow ends (to look and point there).
      expect(companion.aims.last, offsetMoreOrLessEquals(arrow.to - box.topLeft, epsilon: 0.01));
      expect(companion.appears.last, 1);

      // The action button is below the text, at the bottom.
      final button = tester.getRect(find.widgetWithText(FilledButton, 'Next'));
      expect(button.top, greaterThan(text.bottom));
      expect(button.bottom, lessThanOrEqualTo(_screen.height));
      await _end(tester);
    });

    testWidgets("the companion's own way out is used for the arrow", (tester) async {
      await _phone(tester);
      await tester.pumpWidget(
        _app(
          _view(
            target: _high,
            companion: _Pointer(way: const Offset(1, 0)),
          ),
          reduce: true,
        ),
      );
      expect(_arrow(tester).leave, const Offset(1, 0));
      expect(_arrow(tester).arrive, const Offset(0, -1));
      await _end(tester);
    });

    testWidgets('a target in the lower part: no companion, text and buttons above it, the arrow points down to it', (
      tester,
    ) async {
      await _phone(tester);
      await tester.pumpWidget(_app(_view(target: _low, companion: _Pointer(), skip: 'Later'), reduce: true));
      final hole = _low.inflate(8);
      expect(find.byKey(_companionKey), findsNothing);
      final text = tester.getRect(find.text('Write your situation here'));
      final next = tester.getRect(find.widgetWithText(FilledButton, 'Next'));
      final later = tester.getRect(find.widgetWithText(TextButton, 'Later'));
      expect(text.bottom, lessThan(next.top));
      expect(later.bottom, lessThan(hole.top), reason: 'everything above the target');
      expect(text.top, greaterThan(0));
      final arrow = _arrow(tester);
      expect(arrow.to.dy, inInclusiveRange(hole.top - 20, hole.top));
      expect(arrow.to.dx, inInclusiveRange(hole.left, hole.right));
      expect(arrow.from.dy, lessThan(arrow.to.dy), reason: 'points down');
      expect(arrow.from.dy, greaterThan(later.bottom), reason: 'from under the buttons');
      expect((arrow.leave, arrow.arrive), (const Offset(0, 1), const Offset(0, 1)));
      await _end(tester);
    });

    testWidgets(
      'the line is 56 % of the screen height: a target centred just above it — text below, just under it — above',
      (tester) async {
        await _phone(tester);
        final line = _screen.height * 0.56;
        await tester.pumpWidget(
          _app(
            _view(
              target: Rect.fromCenter(center: Offset(196, line - 6), width: 361, height: 48),
              companion: _Pointer(),
            ),
            reduce: true,
          ),
        );
        expect(find.byKey(_companionKey), findsOneWidget);
        expect(tester.getRect(find.text('Write your situation here')).top, greaterThan(line));

        await tester.pumpWidget(
          _app(
            _view(
              target: Rect.fromCenter(center: Offset(196, line + 6), width: 361, height: 48),
              companion: _Pointer(),
            ),
            reduce: true,
          ),
        );
        expect(find.byKey(_companionKey), findsNothing);
        expect(tester.getRect(find.text('Write your situation here')).bottom, lessThan(line));
        await _end(tester);
      },
    );

    testWidgets('without a companion the text is centred under the target and the arrow starts just above it', (
      tester,
    ) async {
      await _phone(tester);
      await tester.pumpWidget(_app(_view(target: _high), reduce: true));
      final text = tester.getRect(find.text('Write your situation here'));
      final arrow = _arrow(tester);
      expect(text.center.dx, closeTo(_screen.width / 2, 1));
      expect(arrow.from.dx, closeTo(_screen.width / 2, 0.01));
      expect(arrow.from.dy, inExclusiveRange(_high.inflate(8).bottom, text.top));
      await _end(tester);
    });
  });

  group('fits with the buttons', () {
    // Real fonts: word widths and line heights as on the phone.
    setUpAll(loadPreviewFonts);

    /// Text block, dots and buttons: never on top of each other, all on screen and above [floor].
    void expectFits(WidgetTester tester, Size screen, {required double floor, required String why}) {
      final text = tester.getRect(find.byType(RichText).first);
      final next = tester.getRect(find.widgetWithText(FilledButton, 'Next'));
      final later = tester.getRect(find.widgetWithText(TextButton, 'Maybe later'));
      final dots = tester.getRect(_dots.first);
      expect(text.bottom, lessThanOrEqualTo(dots.top), reason: '$why: the text runs into the dots');
      expect(dots.bottom, lessThanOrEqualTo(next.top), reason: why);
      expect(later.bottom, lessThanOrEqualTo(floor), reason: '$why: the buttons above the bottom bar');
      expect(text.top, greaterThanOrEqualTo(0), reason: why);
      // Never split mid-word: the longest word fits the width the text was given.
      final p = tester.renderObject<RenderParagraph>(find.text(_long));
      expect(p.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.constraints.maxWidth + 0.5), reason: why);
      expect(tester.takeException(), isNull, reason: why);
    }

    Future<void> pumpAt(WidgetTester tester, Size screen, double scale, Rect target, {double inset = 0}) async {
      tester.view.physicalSize = screen * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          CoachMarkView(
            target: target,
            text: _long,
            action: 'Next',
            skip: 'Maybe later',
            steps: 2,
            companion: _Pointer(),
            bottomInset: inset,
          ),
          reduce: true,
        ),
      );
    }

    testWidgets('320x568 at text x1, x1.3 and x2: text, dots and buttons stay apart and on screen', (tester) async {
      for (final scale in [1.0, 1.3, 2.0]) {
        await pumpAt(tester, const Size(320, 568), scale, const Rect.fromLTWH(16, 150, 288, 48));
        expectFits(tester, const Size(320, 568), floor: 568, why: 'x$scale');
      }
      await _end(tester);
    });

    testWidgets('landscape 852x393: a target at the top — still apart, on screen, no overflow', (tester) async {
      for (final scale in [1.0, 2.0]) {
        await pumpAt(tester, const Size(852, 393), scale, const Rect.fromLTWH(80, 16, 692, 48));
        expectFits(tester, const Size(852, 393), floor: 393, why: 'x$scale');
        // The column is capped and centred on a wide screen.
        expect(tester.getRect(find.widgetWithText(FilledButton, 'Next')).width, lessThanOrEqualTo(520));
      }
      await _end(tester);
    });

    testWidgets('bottomInset (the iOS 26 tab bar under the scrim): the buttons stay above it', (tester) async {
      await pumpAt(tester, _screen, 1, _high, inset: 97);
      expectFits(tester, _screen, floor: _screen.height - 97, why: 'tab bar 97 pt');
      await _end(tester);
    });

    testWidgets('roomBelow measures what the view needs: the real text height grows with the text scale', (
      tester,
    ) async {
      double room = 0;
      for (final scale in [1.0, 2.0]) {
        await pumpAt(tester, _screen, scale, _high);
        final context = tester.element(_coach);
        final next = CoachMarkMetrics.of(
          context,
          media: MediaQuery.of(context),
          text: _long,
          action: 'Next',
          skip: 'Maybe later',
          steps: 2,
          bottomInset: 97,
        ).roomBelow(_Pointer());
        expect(next, greaterThan(room), reason: 'x$scale');
        room = next;
      }
      expect(room, greaterThan(CoachMarkView.arrowRoom + 97 + 54 + 46));
      await _end(tester);
    });
  });

  group('buttons and steps', () {
    testWidgets('no skip: only the action button; with skip: a text button under it', (tester) async {
      await _phone(tester);
      await tester.pumpWidget(_app(_view(target: _high), reduce: true));
      expect(find.descendant(of: _coach, matching: find.byType(FilledButton)), findsOneWidget);
      expect(find.descendant(of: _coach, matching: find.byType(TextButton)), findsNothing);

      await tester.pumpWidget(_app(_view(target: _high, skip: 'Maybe later'), reduce: true));
      expect(find.widgetWithText(TextButton, 'Maybe later'), findsOneWidget);
      expect(
        tester.getRect(find.widgetWithText(TextButton, 'Maybe later')).top,
        greaterThanOrEqualTo(tester.getRect(find.widgetWithText(FilledButton, 'Next')).bottom),
      );
      await _end(tester);
    });

    testWidgets('one step: no dots; three steps: three dots, the current one long', (tester) async {
      await _phone(tester);
      await tester.pumpWidget(_app(_view(target: _high), reduce: true));
      expect(_dots, findsNothing);

      await tester.pumpWidget(_app(_view(target: _high, step: 1, steps: 3), reduce: true));
      expect(_dots, findsNWidgets(3));
      // The dot itself (inside its 3 pt side margins).
      final sizes = [
        for (final e in _dots.evaluate())
          tester.getSize(find.descendant(of: find.byWidget(e.widget), matching: find.byType(DecoratedBox))),
      ];
      expect(sizes, [const Size(7, 7), const Size(18, 7), const Size(7, 7)]);
      expect(tester.getRect(_dots.first).bottom, lessThan(tester.getRect(find.byType(FilledButton)).top));
      await _end(tester);
    });
  });

  group('motion', () {
    testWidgets('reduce motion: on the first frame the hole is closed, the arrow drawn, text and buttons shown', (
      tester,
    ) async {
      await _phone(tester);
      final companion = _Pointer();
      await tester.pumpWidget(_app(_view(target: _high, companion: companion, skip: 'Later'), reduce: true));
      expect(_arrow(tester).progress, 1);
      for (final f in [find.text('Write your situation here'), find.text('Next'), find.text('Later')]) {
        expect(_opacityOf(tester, f), 1, reason: '$f');
      }
      expect(companion.appears.last, 1);
      final hole = _high.inflate(8);
      final scrim = _scrimNow(tester);
      expect(
        scrim.hole.outerRect,
        rectMoreOrLessEquals(hole, epsilon: 0.01),
        reason: 'the hole is closed on the target',
      );
      expect(scrim.hole.tlRadiusX, closeTo(20, 0.01));
      expect(scrim.pen.style, PaintingStyle.stroke);
      expect(scrim.pen.color, isSameColorAs(AppColors.coachScrim(AppTheme.light().colorScheme)));
      // The stroke's outer edge lies beyond every corner of the screen: all of it is dimmed.
      final outer = scrim.hole.inflate(scrim.pen.strokeWidth);
      for (final corner in [Offset.zero, _screen.topRight(Offset.zero), _screen.bottomLeft(Offset.zero)]) {
        expect(outer.contains(corner), isTrue, reason: '$corner');
      }
      expect(outer.contains(_screen.bottomRight(Offset.zero)), isTrue);
      // No even-odd path (a shader compiled on first use on Impeller) — strokes only.
      expect(scrim.calls.where((c) => c.memberName == #drawPath), isEmpty);
      // The scrim and the hole's edge only — no breathing ring — and nothing keeps animating.
      expect(tester.renderObject(_scrim), paintsExactlyCountTimes(#drawRRect, 2));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
      await _end(tester);
    });

    testWidgets('normally: the hole closes in from far around the target, the arrow is drawn after it, then the rest', (
      tester,
    ) async {
      await _phone(tester);
      final companion = _Pointer();
      await tester.pumpWidget(_app(_view(target: _high, companion: companion, skip: 'Later')));
      final text = find.text('Write your situation here');
      final above = Offset(_high.center.dx, _high.top - 20); // outside the final hole
      const far = Offset(196, 80);

      // First frame: nothing yet.
      expect(_arrow(tester).progress, 0);
      expect(_opacityOf(tester, text), 0);
      expect(_opacityOf(tester, find.text('Next')), 0);
      expect(tester.renderObject(_scrim), paintsNothing);

      // The scrim comes in with a wide hole around the target …
      await tester.pump(const Duration(milliseconds: 150));
      var hole = _scrimNow(tester).hole;
      expect(hole.contains(above), isTrue, reason: 'still wide');
      expect(hole.contains(far), isFalse);
      expect(_arrow(tester).progress, 0);

      // … that closes in on it; only then the arrow starts.
      await tester.pump(const Duration(milliseconds: 450));
      hole = _scrimNow(tester).hole;
      expect(hole.outerRect, rectMoreOrLessEquals(_high.inflate(8), epsilon: 0.01));
      expect(hole.contains(above), isFalse);
      expect(hole.contains(_high.center), isTrue);
      expect(_arrow(tester).progress, lessThan(0.01));

      await tester.pump(const Duration(milliseconds: 300));
      final drawing = _arrow(tester).progress;
      expect(drawing, inExclusiveRange(0, 1), reason: 'the arrow is being drawn');
      expect(companion.appears.last, greaterThan(0), reason: 'the companion pops in');

      await tester.pump(const Duration(milliseconds: 700));
      expect(_arrow(tester).progress, 1);
      for (final f in [text, find.text('Next'), find.text('Later')]) {
        expect(_opacityOf(tester, f), 1, reason: '$f');
      }
      expect(companion.appears.last, closeTo(1, 0.001));
      // Then the ring around the hole keeps breathing (the scrim, the edge and the ring).
      expect(tester.renderObject(_scrim), paintsExactlyCountTimes(#drawRRect, 3));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await _end(tester);
    });

    testWidgets('the ring breathes CoachMarkView.breaths times, then the pointer stands still — no frames', (
      tester,
    ) async {
      await _phone(tester);
      await tester.pumpWidget(_app(_view(target: _high, companion: _Pointer(), skip: 'Later')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(CoachMarkView.breath * (CoachMarkView.breaths - 1) + const Duration(milliseconds: 300));
      expect(tester.renderObject(_scrim), paintsExactlyCountTimes(#drawRRect, 3), reason: 'still breathing');
      expect(tester.binding.hasScheduledFrame, isTrue);

      await tester.pump(CoachMarkView.breath);
      await tester.pump();
      expect(tester.renderObject(_scrim), paintsExactlyCountTimes(#drawRRect, 2), reason: 'no ring after the last');
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'nothing keeps animating');
      expect(_coach, findsOneWidget);
      await _end(tester);
    });

    testWidgets('iOS reduce motion (reduceMotion only): all shown at once, no breathing, nothing animates', (
      tester,
    ) async {
      await _phone(tester);
      final companion = _Pointer();
      await tester.pumpWidget(_app(_view(target: _high, companion: companion, skip: 'Later'), iosReduce: true));
      expect(_arrow(tester).progress, 1);
      expect(companion.appears.last, 1);
      for (final f in [find.text('Write your situation here'), find.text('Next'), find.text('Later')]) {
        expect(_opacityOf(tester, f), 1, reason: '$f');
      }
      expect(tester.renderObject(_scrim), paintsExactlyCountTimes(#drawRRect, 2));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
      await _end(tester);
    });

    testWidgets('the arrow is drawn progressively, never backwards', (tester) async {
      await _phone(tester);
      await tester.pumpWidget(_app(_view(target: _high)));
      var last = 0.0;
      var steps = 0;
      for (var t = 0; t < 1600; t += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        final p = _arrow(tester).progress;
        expect(p, greaterThanOrEqualTo(last));
        if (p > last && p < 1) steps++;
        last = p;
      }
      expect(last, 1);
      expect(steps, greaterThan(20), reason: 'drawn over many frames, not in one jump');
      await _end(tester);
    });
  });

  group('input', () {
    testWidgets('the scrim takes every tap — on the hole too — so nothing under it is pressed', (tester) async {
      await _phone(tester);
      var taps = 0;
      Widget page({required bool coach}) => _app(
        Scaffold(
          body: Stack(
            children: [
              Positioned.fromRect(
                rect: _high,
                child: FilledButton(onPressed: () => taps++, child: const Text('under')),
              ),
              if (coach) Positioned.fill(child: _view(target: _high)),
            ],
          ),
        ),
      );
      await tester.pumpWidget(page(coach: false));
      await tester.tapAt(_high.center);
      expect(taps, 1, reason: 'the button works without the pointer');

      await tester.pumpWidget(page(coach: true));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.tapAt(_high.center);
      await tester.tapAt(_high.topLeft + const Offset(4, 4));
      await tester.tapAt(const Offset(30, 60));
      await tester.pump();
      expect(taps, 1);
      expect(_coach, findsOneWidget);
      await _end(tester);
    });

    testWidgets('showCoachMark: the action gives next, skip gives skip; from step 2 system back is "Back"', (
      tester,
    ) async {
      await _phone(tester);
      final results = <CoachMarkResult>[];
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: TextButton(
                  onPressed: () async => results.add(
                    await showCoachMark(
                      context,
                      target: _high,
                      text: 'Here',
                      action: 'Next',
                      skip: 'Later',
                      back: 'Back',
                      step: 1,
                      steps: 3,
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> open() async {
        await tester.tap(find.text('open'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1600));
        expect(_coach, findsOneWidget);
      }

      Future<void> closed() async {
        await tester.pumpAndSettle();
        expect(_coach, findsNothing);
      }

      await open();
      // A tap on the scrim does not close it.
      await tester.tapAt(_high.center);
      await tester.pump(const Duration(milliseconds: 300));
      expect(_coach, findsOneWidget);
      await tester.tap(find.text('Next'));
      await closed();
      await open();
      await tester.tap(find.text('Later'));
      await closed();
      await open();
      // System back (Android button, edge swipe) does what "Back" does — one step back, not the end of the tour.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await closed();
      await open();
      await tester.tap(find.text('Back'));
      await closed();
      expect(results, [CoachMarkResult.next, CoachMarkResult.skip, CoachMarkResult.back, CoachMarkResult.back]);
      expect(find.text('open'), findsOneWidget, reason: 'the page under it stays');
      await _end(tester);
    });

    testWidgets('the first step (no "Back"): system back ends the tour (skip)', (tester) async {
      await _phone(tester);
      final results = <CoachMarkResult>[];
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: TextButton(
                  onPressed: () async => results.add(
                    await showCoachMark(context, target: _high, text: 'Here', action: 'Next', skip: 'Later', steps: 3),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(_coach, findsNothing);
      expect(results, [CoachMarkResult.skip]);
      expect(find.text('open'), findsOneWidget);
      await _end(tester);
    });
  });

  group('back button', () {
    // Real fonts: whether "Back" and "Maybe later" fit side by side is measured as on the phone.
    setUpAll(loadPreviewFonts);

    Finder secondary(String label) => find.widgetWithText(TextButton, label);

    testWidgets('from step 2: "Back" on the left and "Maybe later" on the right, in one row under the action; the '
        'last step: "Back" alone across the row; the first: no "Back"', (tester) async {
      await _phone(tester);
      await tester.pumpWidget(
        _app(_view(target: _high, skip: 'Maybe later', back: 'Back', step: 1, steps: 3), reduce: true),
      );
      final next = tester.getRect(find.widgetWithText(FilledButton, 'Next'));
      final back = tester.getRect(secondary('Back'));
      final later = tester.getRect(secondary('Maybe later'));
      expect(back.top, moreOrLessEquals(later.top, epsilon: 0.5), reason: 'one row');
      expect(back.top, greaterThanOrEqualTo(next.bottom), reason: 'under the action button');
      expect(back.right, lessThanOrEqualTo(later.left), reason: 'side by side, apart');
      expect(back.center.dx, lessThan(next.center.dx));
      expect(later.center.dx, greaterThan(next.center.dx));
      for (final r in [back, later]) {
        expect(r.height, greaterThanOrEqualTo(48), reason: 'a 48 pt tap target');
      }
      // A chevron in front of the word — the way back, like the swipe.
      expect(find.descendant(of: secondary('Back'), matching: find.byIcon(AppIcons.chevronLeft)), findsOneWidget);
      expect(back.bottom, lessThanOrEqualTo(_screen.height));

      // The last step (no "Maybe later"): "Back" takes the whole row under the action.
      await tester.pumpWidget(_app(_view(target: _high, back: 'Back', step: 2, steps: 3), reduce: true));
      final alone = tester.getRect(secondary('Back'));
      final action = tester.getRect(find.widgetWithText(FilledButton, 'Next'));
      expect(alone.width, moreOrLessEquals(action.width, epsilon: 0.5));
      expect(alone.top, greaterThanOrEqualTo(action.bottom));
      expect(tester.getCenter(find.text('Back')).dx, greaterThan(action.center.dx - 40), reason: 'centred');

      // The first step: no way back.
      await tester.pumpWidget(_app(_view(target: _high, skip: 'Maybe later', steps: 3), reduce: true));
      expect(secondary('Back'), findsNothing);
      expect(find.byIcon(AppIcons.chevronLeft), findsNothing);
      await _end(tester);
    });

    /// A narrow phone with large text.
    Future<void> small(WidgetTester tester, double scale) async {
      tester.view.physicalSize = const Size(320, 568) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
    }

    /// One line, whole: the paragraph needs no more width than it has.
    void expectOneLine(WidgetTester tester, String label) {
      final p = tester.renderObject<RenderParagraph>(find.text(label));
      expect(p.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5), reason: label);
    }

    testWidgets('larger text (320 pt, text x1.3): the two labels shrink a little, both alike, to stay side by side', (
      tester,
    ) async {
      await small(tester, 1.3);
      await tester.pumpWidget(
        _app(
          _view(
            target: const Rect.fromLTWH(16, 40, 288, 48),
            skip: "Keyin ko'raman",
            back: 'Orqaga',
            step: 1,
            steps: 3,
          ),
          reduce: true,
        ),
      );
      final back = tester.getRect(secondary('Orqaga'));
      final later = tester.getRect(secondary("Keyin ko'raman"));
      expect(back.top, moreOrLessEquals(later.top, epsilon: 0.5), reason: 'one row');
      expect(back.right, lessThanOrEqualTo(later.left));
      double fontOf(String label) => tester.renderObject<RenderParagraph>(find.text(label)).text.style!.fontSize!;
      final base = CoachMarkView.secondaryStyle(Theme.of(tester.element(_coach))).fontSize!;
      expect(fontOf('Orqaga'), fontOf("Keyin ko'raman"), reason: 'the same size');
      expect(
        fontOf('Orqaga') / base,
        inInclusiveRange(CoachMarkView.secondaryMinScale, 0.999),
        reason: 'shrunk a little',
      );
      final icon = tester.widget<Icon>(find.byIcon(AppIcons.chevronLeft));
      expect(icon.size! / (CoachMarkView.backIcon * 1.3), moreOrLessEquals(fontOf('Orqaga') / base, epsilon: 0.001));
      for (final label in ['Orqaga', "Keyin ko'raman"]) {
        expectOneLine(tester, label);
      }
      expect(tester.takeException(), isNull);
      await _end(tester);
    });

    testWidgets('it never takes a row of its own: where "Back" does not fit beside "Maybe later" (320 pt, text x2) '
        'there is no "Back" button — the buttons are as without it', (tester) async {
      await small(tester, 2);
      const target = Rect.fromLTWH(16, 40, 288, 48);
      await tester.pumpWidget(_app(_view(target: target, skip: 'Maybe later', steps: 3, step: 1), reduce: true));
      final without = tester.getRect(secondary('Maybe later'));
      final textWithout = tester.getRect(find.text('Write your situation here'));
      await tester.pumpWidget(
        _app(_view(target: target, skip: 'Maybe later', back: 'Back', step: 1, steps: 3), reduce: true),
      );
      expect(secondary('Back'), findsNothing);
      expect(find.byIcon(AppIcons.chevronLeft), findsNothing);
      expect(tester.getRect(secondary('Maybe later')), without, reason: 'the same row, nothing stacked');
      expect(tester.getRect(find.text('Write your situation here')), textWithout, reason: 'the text keeps its room');
      expectOneLine(tester, 'Maybe later');
      expect(tester.takeException(), isNull);
      await _end(tester);
    });

    // The four languages' labels: ("Orqaga", "Keyin ko'raman", "Keyingisi").
    const labels = {
      'uz': ('Orqaga', "Keyin ko'raman", 'Keyingisi'),
      'uz_Cyrl': ('Орқага', 'Кейин кўраман', 'Кейингиси'),
      'ru': ('Назад', 'Посмотрю позже', 'Далее'),
      'en': ('Back', 'Maybe later', 'Next'),
    };

    testWidgets('320-430 pt x uz/uz_Cyrl/ru/en x text x1/1.3/2: "Back" never makes the bubble taller (the middle steps '
        'and the last); at text x1 it is always there, at x1.3 too (but 320 pt in Russian)', (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      );
      final missing = <String>[];
      for (final width in [320.0, 360.0, 375.0, 393.0, 430.0]) {
        for (final MapEntry(key: lang, value: (back, later, next)) in labels.entries) {
          for (final scale in [1.0, 1.3, 2.0]) {
            final why = '$width pt, $lang, text x$scale';
            final media = MediaQueryData(size: Size(width, 800), textScaler: TextScaler.linear(scale));
            CoachMarkMetrics at({String? skip, String? back, bool button = true}) => CoachMarkMetrics.of(
              ctx,
              media: media,
              text: 'Text',
              action: next,
              skip: skip,
              back: back,
              backButton: button,
              steps: 5,
            );
            final fits = CoachMarkMetrics.backFitsBeside(ctx, media: media, back: back, skip: later);
            // Text x1 — everywhere; x1.3 — everywhere but the 320 pt phone in Russian ("Посмотрю позже").
            if (scale == 1 || (scale == 1.3 && (width > 320 || lang != 'ru'))) expect(fits, isTrue, reason: why);
            if (!fits) missing.add(why);
            final middle = at(skip: later, back: back, button: fits);
            final plain = at(skip: later);
            expect(middle.showBack, fits, reason: why);
            expect(middle.split, fits, reason: why);
            expect(middle.secondaryScale, inInclusiveRange(CoachMarkView.secondaryMinScale, 1), reason: why);
            expect(middle.controls, lessThanOrEqualTo(plain.controls + 0.01), reason: '$why: a middle step');
            final last = at(back: back, button: fits);
            expect(last.showBack, fits, reason: why);
            expect(
              last.controls,
              lessThanOrEqualTo((fits ? plain : at()).controls + 0.01),
              reason: '$why: the last step — no taller than a step with "Maybe later" (or than without "Back")',
            );
            // Without the device-wide answer the view still never stacks it.
            final unchecked = at(skip: later, back: back);
            expect(unchecked.showBack, fits, reason: why);
            expect(unchecked.controls, lessThanOrEqualTo(plain.controls + 0.01), reason: why);
          }
        }
      }
      // ignore: avoid_print
      print('"Back" left out (swipe only): ${missing.length} — $missing');
    });
  });

  group('swipe', () {
    /// The bubble's sideways offset now (text, buttons and companion follow the finger).
    double sideways(WidgetTester tester, String text) => tester
        .widgetList<Transform>(find.ancestor(of: find.text(text), matching: find.byType(Transform)))
        .fold(0.0, (x, t) => x + t.transform.getTranslation().x);

    /// The lowest opacity over [text] (the bubble fades as it is swiped away).
    double faded(WidgetTester tester, String text) => tester
        .widgetList<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)))
        .fold(1.0, (o, w) => o < w.opacity ? o : w.opacity);

    /// A page with an "open" button: [showCoachMark] on step [step] of [steps], its results recorded.
    Future<List<CoachMarkResult>> host(
      WidgetTester tester, {
      String? back = 'Back',
      bool backButton = true,
      int step = 1,
      int steps = 3,
      bool reduce = false,
    }) async {
      await _phone(tester);
      final results = <CoachMarkResult>[];
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: TextButton(
                  onPressed: () async => results.add(
                    await showCoachMark(
                      context,
                      target: _high,
                      text: 'Here',
                      action: 'Next',
                      skip: 'Later',
                      back: back,
                      backButton: backButton,
                      step: step,
                      steps: steps,
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          reduce: reduce,
        ),
      );
      return results;
    }

    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));
      expect(_coach, findsOneWidget);
    }

    Future<void> closed(WidgetTester tester) async {
      await tester.pumpAndSettle();
      expect(_coach, findsNothing);
    }

    testWidgets('to the left — next, to the right — back: dragged far enough or flicked quickly; a swipe that starts '
        'on a button does not press it', (tester) async {
      final results = await host(tester);
      await open(tester);
      await tester.drag(_coach, const Offset(-100, 0));
      await closed(tester);
      await open(tester);
      await tester.drag(_coach, const Offset(100, 0));
      await closed(tester);
      // A short quick flick (under the distance, over the speed).
      await open(tester);
      await tester.fling(_coach, const Offset(-50, 0), 1000);
      await closed(tester);
      await open(tester);
      await tester.fling(_coach, const Offset(50, 0), 1000);
      await closed(tester);
      // Starting on "Next" and swiping to the right goes back — "Next" is not pressed.
      await open(tester);
      await tester.dragFrom(tester.getCenter(find.text('Next')), const Offset(110, 0));
      await closed(tester);
      expect(results, [
        CoachMarkResult.next,
        CoachMarkResult.back,
        CoachMarkResult.next,
        CoachMarkResult.back,
        CoachMarkResult.back,
      ]);
      await _end(tester);
    });

    testWidgets('a short slow drag, a vertical or diagonal one and taps change nothing; the bubble springs back', (
      tester,
    ) async {
      final results = await host(tester);
      await open(tester);
      for (final move in const [Offset(-50, 0), Offset(50, 0), Offset(60, 220), Offset(-30, -260), Offset(-90, 90)]) {
        await tester.drag(_coach, move);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(_coach, findsOneWidget, reason: '$move');
        expect(sideways(tester, 'Here'), 0, reason: '$move: back in place');
      }
      await tester.tapAt(_high.center);
      await tester.tap(find.text('Here'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_coach, findsOneWidget);
      expect(results, isEmpty);
      await _end(tester);
    });

    testWidgets('while dragged, the text, the buttons and the companion follow the finger and fade, the arrow fades; '
        'let go short of the distance — everything glides back', (tester) async {
      await _phone(tester);
      final companion = _Pointer();
      await tester.pumpWidget(
        _app(_view(target: _high, companion: companion, skip: 'Later', back: 'Back', step: 1, steps: 3)),
      );
      await tester.pump(const Duration(milliseconds: 1600));
      const text = 'Write your situation here';
      final robot = tester.getRect(find.byKey(_companionKey));
      final next = tester.getRect(find.text('Next'));
      expect(_arrow(tester).color.a, 1);

      final g = await tester.startGesture(tester.getCenter(_coach));
      await g.moveBy(const Offset(8, 0)); // a finger's jitter: nothing moves
      await tester.pump();
      expect(sideways(tester, text), 0);
      await g.moveBy(const Offset(12, 0)); // past the slop
      await g.moveBy(const Offset(40, 0));
      await tester.pump();
      // It follows from the slop on (no jump): 60 pt moved, the first 18 only "unlock" it.
      const follows = 60 - CoachMarkView.swipeSlop;
      expect(sideways(tester, text), follows);
      expect(tester.getRect(find.byKey(_companionKey)).left, moreOrLessEquals(robot.left + follows, epsilon: 0.01));
      expect(tester.getRect(find.text('Next')).left, moreOrLessEquals(next.left + follows, epsilon: 0.01));
      expect(faded(tester, text), inExclusiveRange(0.5, 1));
      expect(_arrow(tester).color.a, inExclusiveRange(0, 1), reason: 'the arrow fades as the bubble leaves');

      await g.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      expect(sideways(tester, text), inExclusiveRange(0, follows), reason: 'gliding back, not jumping');
      await tester.pump(const Duration(milliseconds: 300));
      expect(sideways(tester, text), 0);
      expect(faded(tester, text), 1);
      expect(_arrow(tester).color.a, 1);
      expect(_coach, findsOneWidget);
      await _end(tester);
    });

    testWidgets('no way there (the first step to the right, the last to the left): a gentle rubber band, then back in '
        'place — no result', (tester) async {
      for (final (step, back, move) in [(0, null, 1.0), (2, 'Back', -1.0)]) {
        final results = await host(tester, step: step, back: back);
        await open(tester);
        final g = await tester.startGesture(tester.getCenter(_coach));
        await g.moveBy(Offset(20 * move, 0));
        await g.moveBy(Offset(160 * move, 0));
        await tester.pump();
        final x = sideways(tester, 'Here');
        expect(x.sign, move, reason: 'step $step: it follows a little');
        expect(x.abs(), inExclusiveRange(4, CoachMarkView.rubber), reason: 'step $step: but not with the finger');
        await g.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(sideways(tester, 'Here'), 0);
        expect(_coach, findsOneWidget, reason: 'step $step');
        // A quick flick that way does nothing either.
        await tester.fling(_coach, Offset(80 * move, 0), 1500);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(_coach, findsOneWidget, reason: 'step $step');
        expect(results, isEmpty, reason: 'step $step');
        await tester.tap(find.text('Later').hitTestable().evaluate().isEmpty ? find.text('Back') : find.text('Later'));
        await closed(tester);
      }
      await _end(tester);
    });

    testWidgets('a swipe that goes: the bubble slides out that way and fades, then the pointer closes; a tap meanwhile '
        'gives no second result', (tester) async {
      final results = await host(tester);
      await open(tester);
      await tester.drag(_coach, const Offset(-100, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_coach, findsOneWidget);
      expect(sideways(tester, 'Here'), lessThan(-100), reason: 'on its way out to the left');
      expect(faded(tester, 'Here'), lessThan(0.7));
      await tester.tap(find.text('Next'), warnIfMissed: false);
      await closed(tester);
      expect(results, [CoachMarkResult.next]);
      await _end(tester);
    });

    testWidgets('system back while a swiped pointer slides out: still one result, nothing else is closed', (
      tester,
    ) async {
      final results = await host(tester);
      await open(tester);
      await tester.drag(_coach, const Offset(-100, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_coach, findsOneWidget, reason: 'still sliding out');
      // Taken by the pointer (it already has its result) — not passed on to close it or the page under it.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pump(const Duration(seconds: 1));
      await closed(tester);
      expect(results, [CoachMarkResult.next]);
      expect(find.text('open'), findsOneWidget, reason: 'the page under it stays');
      expect(tester.takeException(), isNull);
      await _end(tester);
    });

    testWidgets('a screen pushed over a pointer while it slides out (e.g. a call): the pointer goes quietly — no '
        'result, the tour stops — and that screen and the page stay', (tester) async {
      final results = await host(tester);
      await open(tester);
      final navigator = Navigator.of(tester.element(find.text('open')), rootNavigator: true);
      await tester.drag(_coach, const Offset(-100, 0));
      await tester.pump();
      unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('on top')))));
      await tester.pumpAndSettle();
      expect(_coach, findsNothing);
      expect(find.text('on top'), findsOneWidget);
      expect(results, [CoachMarkResult.skip]);
      expect(tester.takeException(), isNull);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget, reason: 'the page is still under it');
      await _end(tester);
    });

    testWidgets('reduce motion: the bubble does not move with the finger, the step changes at once', (tester) async {
      final results = await host(tester, reduce: true);
      await tester.tap(find.text('open'));
      await tester.pump();
      expect(_coach, findsOneWidget);
      final g = await tester.startGesture(tester.getCenter(_coach));
      await g.moveBy(const Offset(20, 0));
      await g.moveBy(const Offset(100, 0));
      await tester.pump();
      expect(sideways(tester, 'Here'), 0);
      expect(faded(tester, 'Here'), 1);
      await g.up();
      await tester.pump();
      await tester.pump();
      expect(_coach, findsNothing, reason: 'closed without a slide or a fade');
      expect(results, [CoachMarkResult.back]);
      await _end(tester);
    });

    testWidgets('a finger that swipes far and then turns back before letting go changes nothing (changed its mind)', (
      tester,
    ) async {
      final results = await host(tester);
      await open(tester);
      // Real timestamps: the release speed is measured from them.
      var t = Duration.zero;
      const frame = Duration(milliseconds: 16);
      for (final way in [1.0, -1.0]) {
        final g = await tester.createGesture();
        await g.down(tester.getCenter(_coach), timeStamp: t);
        for (var i = 0; i < 10; i++) {
          t += frame;
          await g.moveBy(Offset(16 * way, 0), timeStamp: t);
          await tester.pump(frame);
        }
        expect(sideways(tester, 'Here').abs(), greaterThan(CoachMarkView.swipeDistance), reason: 'past the distance');
        // Quickly back towards where it started, still well past the distance.
        for (var i = 0; i < 4; i++) {
          t += frame;
          await g.moveBy(Offset(-12 * way, 0), timeStamp: t);
          await tester.pump(frame);
        }
        await g.up(timeStamp: t + frame);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(_coach, findsOneWidget, reason: 'way $way');
        expect(sideways(tester, 'Here'), 0, reason: 'way $way: back in place');
        t += const Duration(seconds: 1);
      }
      expect(results, isEmpty);
      // The same swipe let go while still moving on — it goes.
      final g = await tester.createGesture();
      await g.down(tester.getCenter(_coach), timeStamp: t);
      for (var i = 0; i < 10; i++) {
        t += frame;
        await g.moveBy(const Offset(16, 0), timeStamp: t);
        await tester.pump(frame);
      }
      await g.up(timeStamp: t + frame);
      await closed(tester);
      expect(results, [CoachMarkResult.back]);
      await _end(tester);
    });

    testWidgets('no "Back" button (backButton: false — no room beside "Later"): a swipe to the right still goes back', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final results = await host(tester, backButton: false);
      await open(tester);
      expect(find.widgetWithText(TextButton, 'Back'), findsNothing);
      expect(find.byIcon(AppIcons.chevronLeft), findsNothing);
      expect(find.widgetWithText(TextButton, 'Later'), findsOneWidget);
      expect(find.semantics.byAction(SemanticsAction.scrollRight), findsOne, reason: 'a screen reader can go back');
      await tester.drag(_coach, const Offset(110, 0));
      await closed(tester);
      expect(results, [CoachMarkResult.back]);
      semantics.dispose();
      await _end(tester);
    });

    testWidgets('screen readers: scroll left / right are next / back, only where there is a step that way', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final results = await host(tester);
      await open(tester);
      tester.semantics.performAction(find.semantics.byAction(SemanticsAction.scrollRight), SemanticsAction.scrollRight);
      await closed(tester);
      await open(tester);
      tester.semantics.performAction(find.semantics.byAction(SemanticsAction.scrollLeft), SemanticsAction.scrollLeft);
      await closed(tester);
      expect(results, [CoachMarkResult.back, CoachMarkResult.next]);

      // The first step: nothing to go back to; the last: nothing ahead.
      await host(tester, step: 0, back: null);
      await open(tester);
      expect(find.semantics.byAction(SemanticsAction.scrollRight), findsNothing);
      expect(find.semantics.byAction(SemanticsAction.scrollLeft), findsOne);
      await tester.tap(find.text('Later'));
      await closed(tester);
      await host(tester, step: 2);
      await open(tester);
      expect(find.semantics.byAction(SemanticsAction.scrollLeft), findsNothing);
      expect(find.semantics.byAction(SemanticsAction.scrollRight), findsOne);
      await tester.tap(find.text('Later'));
      await closed(tester);
      semantics.dispose();
      await _end(tester);
    });
  });
}
