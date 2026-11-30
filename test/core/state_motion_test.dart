import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/widgets/state_accents.dart';
import 'package:tezkor_himoya_app/core/widgets/state_beat.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/state_pose.dart';

List<double> _values(StatePose p) => [p.dx, p.dy, p.angle, p.scaleX, p.scaleY, p.tiltX, p.tiltY, p.opacity, p.lift];

void main() {
  test('every motion starts and ends at rest (no jump when it stops)', () {
    for (final m in StateMotion.values) {
      expect(m.pose(0).closeTo(StatePose.rest), isTrue, reason: '${m.name} at t = 0: ${m.pose(0)}');
      expect(m.pose(1).closeTo(m.endPose), isTrue, reason: '${m.name} at t = 1: ${m.pose(1)}');
      // Chekkaga yaqin ham tinch holatga yaqin (sekin to'xtaydi yoki to'xtaydigan joyida).
      expect(m.pose(1e-4).closeTo(StatePose.rest, 0.01), isTrue, reason: '${m.name} just after start');
      expect(m.pose(1 - 1e-4).closeTo(m.endPose, 0.01), isTrue, reason: '${m.name} just before the end');
      // Vaqt chegaradan chiqsa ham — qisiladi.
      expect(m.pose(-1), m.pose(0));
      expect(m.pose(2), m.pose(1));
    }
    expect(StateMotion.flip.endPose.angle, closeTo(math.pi, 1e-9), reason: 'the hourglass ends upside down');
  });

  test('poses are finite and bounded for every t', () {
    for (final m in StateMotion.values) {
      for (var i = 0; i <= 2000; i++) {
        final p = m.pose(i / 2000);
        expect(p.isFinite, isTrue, reason: '${m.name} at ${i / 2000}');
        expect(p.dx.abs(), lessThanOrEqualTo(0.2), reason: '${m.name} dx');
        expect(p.dy.abs(), lessThanOrEqualTo(0.2), reason: '${m.name} dy');
        expect(p.angle.abs(), lessThanOrEqualTo(m == StateMotion.flip ? math.pi * 1.12 : 0.35), reason: m.name);
        expect(p.scaleX, inInclusiveRange(0.8, 1.25), reason: '${m.name} scaleX');
        expect(p.scaleY, inInclusiveRange(0.8, 1.25), reason: '${m.name} scaleY');
        expect(p.tiltX.abs(), lessThanOrEqualTo(1.3), reason: '${m.name} tiltX');
        expect(p.tiltY.abs(), lessThanOrEqualTo(0.6), reason: '${m.name} tiltY');
        expect(p.opacity, inInclusiveRange(0.5, 1), reason: '${m.name} opacity');
        expect(p.lift, inInclusiveRange(0, 1), reason: '${m.name} lift');
      }
    }
  });

  test('motion is smooth: no frame-to-frame jumps', () {
    const dt = 1e-3;
    for (final m in StateMotion.values) {
      var prev = _values(m.pose(0));
      for (var i = 1; i <= 1000; i++) {
        final next = _values(m.pose(i * dt));
        for (var k = 0; k < next.length; k++) {
          expect((next[k] - prev[k]).abs(), lessThan(0.05), reason: '${m.name} component $k at ${i * dt}');
        }
        prev = next;
      }
    }
  });

  test('every active part is short enough to leave at least 1 s of rest per beat', () {
    for (final m in StateMotion.values) {
      expect(m.active, lessThanOrEqualTo(StateBeat.period - const Duration(seconds: 1)), reason: m.name);
      expect(m.active, greaterThanOrEqualTo(const Duration(milliseconds: 500)), reason: m.name);
    }
    expect(StateMotion.longest, const Duration(milliseconds: 2600));
  });

  test('search: the magnifier scans a figure-eight (right loop, centre, left loop) and leans into its travel', () {
    const m = StateMotion.search;
    expect(m.pose(0.25).dx, greaterThan(0.08), reason: 'right loop');
    expect(m.pose(0.5).dx.abs(), lessThan(1e-9), reason: 'crosses the centre');
    expect(m.pose(0.75).dx, lessThan(-0.08), reason: 'left loop');
    // Ikkala halqada ham yuqoriga va pastga chiqadi (∞).
    final ys = [for (var i = 0; i <= 100; i++) m.pose(i / 100).dy];
    expect(ys.reduce(math.max), greaterThan(0.05));
    expect(ys.reduce(math.min), lessThan(-0.05));
    // Harakat yo'nalishiga qiyshayadi: o'ngga ketayotganda — soat yo'nalishida.
    expect(m.pose(0.1).angle, greaterThan(0));
    expect(m.pose(0.5).angle, lessThan(0), reason: 'moving left through the centre');
  });

  test('lock rattles within about ±9° and hops up a little', () {
    const m = StateMotion.lock;
    var maxAngle = 0.0, minDy = 0.0;
    for (var i = 0; i <= 1000; i++) {
      final p = m.pose(i / 1000);
      maxAngle = math.max(maxAngle, p.angle.abs());
      minDy = math.min(minDy, p.dy);
    }
    expect(maxAngle * 180 / math.pi, inInclusiveRange(5, 9.5));
    expect(minDy, lessThan(-0.02));
  });

  test('bell swings about its top; hourglass turns over half a turn', () {
    expect(StateMotion.ring.pivotY, lessThan(0.1));
    var maxAngle = 0.0;
    for (var i = 0; i <= 1000; i++) {
      maxAngle = math.max(maxAngle, StateMotion.ring.pose(i / 1000).angle.abs());
    }
    expect(maxAngle * 180 / math.pi, inInclusiveRange(10, 16.5));
    expect(StateMotion.flip.halfTurn, isTrue);
    expect(StateMotion.flip.pose(0.5).angle, greaterThan(math.pi / 2));
  });
  test('clock: the minute hand ticks twice per cycle (0 → 2) with a small overshoot, never jumping', () {
    const m = StateMotion.tick;
    expect(m.carriesOver, isTrue, reason: 'the hands carry on from where they stopped');
    expect(m.ticks(0), 0);
    expect(m.ticks(1), closeTo(2, 1e-9));
    var prev = 0.0;
    var peak = 0.0;
    for (var i = 1; i <= 1000; i++) {
      final v = m.ticks(i / 1000);
      expect((v - prev).abs(), lessThan(0.12), reason: 'crisp but continuous at ${i / 1000}');
      prev = v;
      peak = math.max(peak, v);
    }
    expect(peak, greaterThan(2.05), reason: 'overshoots a little, then settles');
    expect(StateMotion.float.ticks(0.5), 0, reason: 'only the tick motion moves hands');
  });

  test('typing dots bounce in turn and stop smoothly before the bubble closes (no one-frame jump)', () {
    for (var i = 0; i < 3; i++) {
      var prev = StateAccents.typingDot(0, i);
      var top = 0.0;
      for (var k = 1; k <= 2000; k++) {
        final v = StateAccents.typingDot(k / 2000, i);
        expect((v - prev).abs(), lessThan(0.05), reason: 'dot $i at ${k / 2000}');
        prev = v;
        top = math.max(top, v);
      }
      expect(top, greaterThan(0.9), reason: 'dot $i bounces');
      expect(StateAccents.typingDot(0.82, i), 0, reason: 'still before the bubble shrinks away');
    }
  });

  test('calendar tips back (the page lifts away), not towards the viewer', () {
    var maxTilt = 0.0;
    for (var i = 0; i <= 1000; i++) {
      maxTilt = math.max(maxTilt, StateMotion.calendar.pose(i / 1000).tiltX);
    }
    expect(maxTilt, inInclusiveRange(0.4, 0.8));
    expect(StateMotion.calendar.depth, lessThan(StateMotion.float.depth), reason: 'softer perspective — no fish-eye');
  });
}
