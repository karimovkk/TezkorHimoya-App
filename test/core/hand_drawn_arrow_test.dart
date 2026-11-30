import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/widgets/hand_drawn_arrow.dart';

const _from = Offset(60, 620);
const _to = Offset(300, 300);
const _ink = Colors.white;

HandDrawnArrowPainter _arrow({
  double progress = 1,
  Offset from = _from,
  Offset to = _to,
  double bend = 0.3,
  Offset? leave,
  Offset? arrive,
  Color color = _ink,
  double width = 3.2,
}) => HandDrawnArrowPainter(
  from: from,
  to: to,
  progress: progress,
  color: color,
  bend: bend,
  width: width,
  leave: leave,
  arrive: arrive,
);

/// What one `paint` call drew: the stroke (`drawPath`) and the head (`drawLine`).
class _Drawn {
  _Drawn(List<RecordedInvocation> recorded) : calls = [for (final r in recorded) r.invocation];

  final List<Invocation> calls;

  List<List<Object?>> _args(Symbol name) => [
    for (final c in calls)
      if (c.memberName == name) c.positionalArguments,
  ];

  List<List<Object?>> get paths => _args(#drawPath);
  List<List<Object?>> get lines => _args(#drawLine);

  /// The stroke as one measurable contour.
  PathMetric get stroke => (paths.single[0]! as Path).computeMetrics().single;
  Paint get strokePaint => paths.single[1]! as Paint;

  /// Wing vectors (from the tip outwards).
  List<Offset> get wings => [for (final l in lines) (l[1]! as Offset) - (l[0]! as Offset)];
}

_Drawn _paint(HandDrawnArrowPainter p) {
  final canvas = TestRecordingCanvas();
  p.paint(canvas, const Size(400, 800));
  return _Drawn(canvas.invocations);
}

Offset _at(PathMetric m, double distance) => m.getTangentForOffset(distance)!.position;

double _cross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

/// Distance of [p] from the straight line through [a] and [b].
double _offChord(Offset p, Offset a, Offset b) => _cross(b - a, p - a).abs() / (b - a).distance;

void main() {
  test('before the stroke starts (progress 0 or below) nothing is drawn', () {
    for (final p in [0.0, -0.3]) {
      expect(_paint(_arrow(progress: p)).calls, isEmpty, reason: 'progress $p');
    }
  });

  test('the stroke is drawn from its start: its length follows progress up to strokeEnd, the head waits', () {
    final full = _paint(_arrow()).stroke.length;
    expect(full, greaterThan((_to - _from).distance), reason: 'a curve, longer than the chord');
    for (final p in [0.1, 0.3, 0.5, 0.8]) {
      final d = _paint(_arrow(progress: p));
      expect(d.paths, hasLength(1), reason: 'progress $p');
      expect(d.lines, isEmpty, reason: 'no head yet at $p');
      expect(d.stroke.length, closeTo(full * p / HandDrawnArrowPainter.strokeEnd, full * 0.01), reason: 'progress $p');
      expect(_at(d.stroke, 0), offsetMoreOrLessEquals(_from, epsilon: 0.01));
    }
    // Half drawn: the line has not reached the target yet.
    final half = _paint(_arrow(progress: 0.5)).stroke;
    expect((_at(half, half.length) - _to).distance, greaterThan(100));
  });

  test('the head shoots out at the very end of the stroke and opens to full size', () {
    double wing(double p) {
      final d = _paint(_arrow(progress: p));
      expect(d.lines, hasLength(2), reason: 'progress $p');
      final ws = d.wings.map((w) => w.distance).toList();
      expect(ws[0], closeTo(ws[1], 0.001), reason: 'both wings alike');
      return ws[0];
    }

    expect(_paint(_arrow(progress: 0.82)).lines, isEmpty);
    // The head never shows before the stroke has reached the target.
    for (var p = 0.0; p <= 1.0; p += 0.01) {
      final d = _paint(_arrow(progress: p));
      if (d.lines.isEmpty) continue;
      expect(_at(d.stroke, d.stroke.length), offsetMoreOrLessEquals(_to, epsilon: 0.01), reason: 'head at $p');
    }
    // At strokeEnd the line is complete and the head has not opened yet.
    final complete = _paint(_arrow(progress: HandDrawnArrowPainter.strokeEnd));
    expect(_at(complete.stroke, complete.stroke.length), offsetMoreOrLessEquals(_to, epsilon: 0.01));
    expect(complete.lines, isEmpty);
    final opening = wing(0.85);
    expect(opening, inExclusiveRange(0, HandDrawnArrowPainter.wing));
    expect(wing(1), closeTo(HandDrawnArrowPainter.wing, 0.001));
  });

  test('complete: the line runs exactly from `from` to `to`, the head sits on `to` and points back along it', () {
    final d = _paint(_arrow());
    final m = d.stroke;
    expect(_at(m, 0), offsetMoreOrLessEquals(_from, epsilon: 0.01));
    expect(_at(m, m.length), offsetMoreOrLessEquals(_to, epsilon: 0.01));
    for (final l in d.lines) {
      expect(l[0], offsetMoreOrLessEquals(_to, epsilon: 0.01), reason: 'the wings start at the tip');
    }
    // Direction of travel at the tip; the wings open backwards, one on each side, symmetrically.
    final travel = _to - _at(m, m.length - 14);
    final back = -travel / travel.distance;
    final [a, b] = d.wings;
    expect(_dot(a, back), greaterThan(0));
    expect(_dot(b, back), greaterThan(0));
    expect(_cross(back, a).sign, isNot(_cross(back, b).sign));
    double angle(Offset w) => math.acos((_dot(w, back) / w.distance).clamp(-1.0, 1.0));
    expect(angle(a), closeTo(angle(b), 0.001));
    expect(angle(a), inInclusiveRange(0.3, 0.7));
  });

  test('drawn with a round stroke pen of the given colour and width (the head too)', () {
    void check(_Drawn d, Color color, double width) {
      final pens = [d.strokePaint, for (final l in d.lines) l[2]! as Paint];
      for (final pen in pens) {
        expect(pen.style, PaintingStyle.stroke);
        expect(pen.strokeCap, StrokeCap.round);
        expect(pen.strokeJoin, StrokeJoin.round);
        expect(pen.color, isSameColorAs(color));
        expect(pen.strokeWidth, closeTo(width, 1e-5)); // stored as float32
      }
    }

    check(_paint(_arrow()), _ink, 3.2);
    check(_paint(_arrow(color: Colors.indigo, width: 5)), Colors.indigo, 5);
  });

  test('shouldRepaint only when something changed', () {
    final base = _arrow(progress: 0.5, leave: const Offset(0, -1), arrive: const Offset(0, -1));
    expect(base.shouldRepaint(_arrow(progress: 0.5, leave: const Offset(0, -1), arrive: const Offset(0, -1))), isFalse);
    final changed = {
      'progress': _arrow(progress: 0.6, leave: const Offset(0, -1), arrive: const Offset(0, -1)),
      'from': _arrow(
        progress: 0.5,
        from: const Offset(61, 620),
        leave: const Offset(0, -1),
        arrive: const Offset(0, -1),
      ),
      'to': _arrow(progress: 0.5, to: const Offset(300, 301), leave: const Offset(0, -1), arrive: const Offset(0, -1)),
      'color': _arrow(progress: 0.5, color: Colors.black, leave: const Offset(0, -1), arrive: const Offset(0, -1)),
      'bend': _arrow(progress: 0.5, bend: -0.3, leave: const Offset(0, -1), arrive: const Offset(0, -1)),
      'width': _arrow(progress: 0.5, width: 4, leave: const Offset(0, -1), arrive: const Offset(0, -1)),
      'leave': _arrow(progress: 0.5, leave: const Offset(1, 0), arrive: const Offset(0, -1)),
      'arrive': _arrow(progress: 0.5, leave: const Offset(0, -1)),
    };
    for (final MapEntry(key: what, value: other) in changed.entries) {
      expect(base.shouldRepaint(other), isTrue, reason: what);
    }
  });

  test('"leave" sets the way out of the start and "arrive" the way into the target', () {
    // Default (no directions): this chord starts out to the right.
    final plain = _paint(_arrow()).stroke;
    final out = _at(plain, 12);
    expect(out.dx - _from.dx, greaterThan(8));

    // Out upwards and into the target from below — like a pointer under its target.
    final up = _paint(_arrow(leave: const Offset(0, -1), arrive: const Offset(0, -1)));
    final m = up.stroke;
    final start = _at(m, 12);
    expect(_from.dy - start.dy, greaterThan(10));
    expect((start.dx - _from.dx).abs(), lessThan(3));
    final end = _at(m, m.length - 12);
    expect(end.dy - _to.dy, greaterThan(10));
    expect((end.dx - _to.dx).abs(), lessThan(3));
    // The head points up at the target: both wings hang below the tip.
    for (final w in up.wings) {
      expect(w.dy, greaterThan(0));
    }

    // Into the target moving right: the line comes from its left.
    final right = _paint(_arrow(arrive: const Offset(1, 0))).stroke;
    final last = _at(right, right.length - 12);
    expect(_to.dx - last.dx, greaterThan(10));
    expect((last.dy - _to.dy).abs(), lessThan(3));
  });

  test('bend chooses the side the curve bulges to; 0 is a straight line', () {
    Offset middle(double bend) {
      final m = _paint(_arrow(bend: bend)).stroke;
      return _at(m, m.length / 2);
    }

    final chord = _to - _from;
    final left = _cross(chord, middle(0.3) - _from);
    final right = _cross(chord, middle(-0.3) - _from);
    expect(left.sign, isNot(right.sign));
    expect(_offChord(middle(0.3), _from, _to), greaterThan(30));
    expect(_offChord(middle(-0.3), _from, _to), greaterThan(30));
    expect(_offChord(middle(0), _from, _to), lessThan(2));
  });

  test('hand-drawn: the line wavers a little in the middle, but its ends are exact', () {
    // A straight chord (bend 0) makes the waver measurable.
    final m = _paint(_arrow(bend: 0)).stroke;
    var middle = 0.0;
    var anywhere = 0.0;
    for (var s = 0.0; s <= m.length; s += 1) {
      final off = _offChord(_at(m, s), _from, _to);
      anywhere = math.max(anywhere, off);
      if (s > m.length * 0.3 && s < m.length * 0.7) middle = math.max(middle, off);
    }
    expect(middle, greaterThan(0.3), reason: 'not a ruler line');
    expect(anywhere, lessThan(2), reason: 'only a slight waver');
    expect(_offChord(_at(m, 1), _from, _to), lessThan(0.1));
    expect(_offChord(_at(m, m.length - 1), _from, _to), lessThan(0.1));
  });

  test('a zero-length arrow (target on the start) draws nothing', () {
    expect(_paint(_arrow(to: _from)).calls, isEmpty);
    expect(_paint(_arrow(to: _from + const Offset(1, 1))).calls, isEmpty);
  });

  test('progress above 1 draws the same as 1', () {
    final one = _paint(_arrow());
    final more = _paint(_arrow(progress: 1.4));
    expect(more.stroke.length, closeTo(one.stroke.length, 0.001));
    expect(more.wings, one.wings);
  });

  testWidgets('in a CustomPaint it repaints as progress grows: drawn, then the head', (tester) async {
    Widget at(double p) => Directionality(
      textDirection: TextDirection.ltr,
      child: CustomPaint(
        painter: _arrow(progress: p),
        size: const Size(400, 800),
      ),
    );
    await tester.pumpWidget(at(0));
    expect(find.byType(CustomPaint), paintsNothing);
    await tester.pumpWidget(at(0.5));
    expect(find.byType(CustomPaint), paints..path());
    expect(find.byType(CustomPaint), paintsExactlyCountTimes(#drawLine, 0));
    await tester.pumpWidget(at(1));
    expect(
      find.byType(CustomPaint),
      paints
        ..path()
        ..line()
        ..line(),
    );
    await tester.pumpWidget(const SizedBox());
  });
}
