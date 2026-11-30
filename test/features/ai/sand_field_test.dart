import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_night/sand_field.dart';

/// AI sahifasidagi qum halqasining yadrosi: uzluksizlik (joy ham, ko'rinish
/// ham sakramaydi), halqaga aniq qaytish, bitta girdob, tez-tez bosishda
/// energiya to'planmasligi, bosish maydoni va "borlik" (nur/yozuv) qiymati.

// AI sahifasidagi kabi (393 × 852, halqa markazi ro'yxat boshidan 311 pt).
const _w = 393.0;
const _h = 852.0;
const _cx = 196.5;
const _cy = 311.0;
const _r = 129.7;

SandField _field({int count = SandField.defaultCount}) {
  final f = SandField(count: count, seed: 7);
  f.setPalette(const [0xFFFFFF, 0xEEF2FF, 0xD0DCFF, 0xA9C0FF, 0x7EA0FF, 0x5585FF], 0xFFFFFF);
  f.layout(_w, _h, _cx, _cy, _r);
  return f;
}

/// Halqadagi nuqta (burchak [a]) — bosish uchun.
(double, double) _onRing(double a) => (_cx + _r * math.cos(a), _cy + _r * math.sin(a));

(Float64List, Float64List) _positions(SandField f, double t) {
  f.evaluate(t);
  return (Float64List.fromList(f.x), Float64List.fromList(f.y));
}

/// Ikki holat orasidagi eng katta siljish (pt).
double _maxShift((Float64List, Float64List) a, (Float64List, Float64List) b) {
  var m = 0.0;
  for (var i = 0; i < a.$1.length; i++) {
    final dx = a.$1[i] - b.$1[i];
    final dy = a.$2[i] - b.$2[i];
    m = math.max(m, math.sqrt(dx * dx + dy * dy));
  }
  return m;
}

/// Hamma zarra halqadagi tirik joyidami (eng katta farq, pt).
double _offRing(SandField f, double t) {
  f.evaluate(t);
  var m = 0.0;
  for (var i = 0; i < f.count; i++) {
    final (tx, ty) = f.targetOf(i, t);
    m = math.max(m, math.sqrt(math.pow(f.x[i] - tx, 2) + math.pow(f.y[i] - ty, 2)));
  }
  return m;
}

/// Har zarraning chizilgan yorug'ligi (alfa × o'lcham² × qator yorqinligi;
/// iz almashayotganda ikkala qatori qo'shiladi). Juda xira zarralar (alfa
/// 8 bitda 24 dan kam — 1/255 qadam o'zi bir necha foiz) — NaN.
Float64List _energy(SandField f) {
  final n = f.count;
  final e = Float64List(n);
  final a8 = Int32List(n);
  double sprite(int j) {
    final a = ((f.colors[j] >> 24) & 0xFF) / 255;
    final s2 = f.transforms[j * 4] * f.transforms[j * 4] + f.transforms[j * 4 + 1] * f.transforms[j * 4 + 1];
    final row = SandField.spriteAspects.indexWhere((k) => (SandField.sprite * k - f.rects[j * 4 + 2]).abs() < 0.01);
    return a * s2 * SandField.rowEnergy[row];
  }

  for (var i = 0; i < n; i++) {
    e[i] = sprite(i);
    a8[i] = (f.colors[i] >> 24) & 0xFF;
  }
  // Ikkinchi qatorlar zarralar tartibida; boshi — zarraning o'zi.
  var j = n;
  for (var i = 0; i < n && j < f.spriteCount; i++) {
    final sc = f.transforms[j * 4];
    final ss = f.transforms[j * 4 + 1];
    final hx = f.rects[j * 4 + 2] - SandField.sprite / 2;
    final px = f.transforms[j * 4 + 2] + sc * hx - ss * SandField.sprite / 2;
    final py = f.transforms[j * 4 + 3] + ss * hx + sc * SandField.sprite / 2;
    if ((px - f.x[i]).abs() < 0.05 && (py - f.y[i]).abs() < 0.05) {
      e[i] += sprite(j);
      a8[i] += (f.colors[j] >> 24) & 0xFF;
      j++;
    }
  }
  expect(j, f.spriteCount, reason: 'every second sprite belongs to a grain');
  for (var i = 0; i < n; i++) {
    if (a8[i] < 24) e[i] = double.nan;
  }
  return e;
}

/// Bir xil vaqtdagi ko'rinish: shaffoflik, o'lcham va rang (birinchi
/// [SandField.count] ta — har zarraning o'zi).
(Int32List, Float32List, int) _look(SandField f, double t) {
  f.evaluate(t);
  final scale = Float32List(f.count);
  for (var i = 0; i < f.count; i++) {
    scale[i] = math.sqrt(f.transforms[i * 4] * f.transforms[i * 4] + f.transforms[i * 4 + 1] * f.transforms[i * 4 + 1]);
  }
  return (Int32List.fromList(f.colors.sublist(0, f.count)), scale, f.spriteCount);
}

/// Qo'shni zarralar bir tomonga uchadimi: 16 pt katakdagi birlik
/// tezliklarning o'rtacha uzunligi (1 — hammasi birga, ~0,2 — tasodifiy).
double _coherence(SandField f) {
  final sx = <int, double>{};
  final sy = <int, double>{};
  final cnt = <int, int>{};
  for (var i = 0; i < f.count; i++) {
    final sp = math.sqrt(f.vx[i] * f.vx[i] + f.vy[i] * f.vy[i]);
    if (sp < 60) continue;
    final key = (f.y[i] / 16).floor() * 1000 + (f.x[i] / 16).floor();
    sx[key] = (sx[key] ?? 0) + f.vx[i] / sp;
    sy[key] = (sy[key] ?? 0) + f.vy[i] / sp;
    cnt[key] = (cnt[key] ?? 0) + 1;
  }
  var sum = 0.0;
  var n = 0;
  for (final k in cnt.keys) {
    if (cnt[k]! < 4) continue;
    sum += math.sqrt(sx[k]! * sx[k]! + sy[k]! * sy[k]!);
    n += cnt[k]!;
  }
  return sum / n;
}

void main() {
  test('defaults: 12 000 grains, entry length matches the widget contract', () {
    final f = SandField();
    expect(f.count, 12000);
    expect(SandField.assembleSeconds, 3.0);
    expect(SandField.rowEnergy, hasLength(SandField.spriteAspects.length));
  });

  test('a ≤4 GB phone (5 000 grains): bigger, brighter grains keep the ring as bright as with 12 000', () {
    // Chizilgan yorug'lik: Σ shaffoflik × o'lcham² (sokin halqada — faqat nuqtalar).
    double light(SandField f, double t) {
      f.evaluate(t);
      expect(f.spriteCount, f.count);
      var sum = 0.0;
      for (var j = 0; j < f.spriteCount; j++) {
        final a = ((f.colors[j] >> 24) & 0xFF) / 255;
        final sc = f.transforms[j * 4];
        final ss = f.transforms[j * 4 + 1];
        sum += a * (sc * sc + ss * ss);
      }
      return sum;
    }

    final full = _field()..assemble(0);
    final lite = _field(count: 5000)..assemble(0);
    expect((full.sizeGain, full.alphaGain), (1.0, 1.0), reason: 'the approved 12 000 are untouched');
    expect(lite.sizeGain, closeTo(1.245, 0.001));
    expect(lite.alphaGain, closeTo(1.549, 0.001));
    for (final t in const [5.0, 8.0, 12.5]) {
      expect(light(lite, t) / light(full, t), inInclusiveRange(0.85, 1.1), reason: 't = $t');
    }
    // Zarralar baribir mayda qum (eng kattasi ~1,6 pt).
    final (tx, ty) = _onRing(0.6);
    expect(lite.burst(tx, ty, 13), isTrue);
    expect(_offRing(lite, lite.settledAt), lessThan(1e-3));
  });

  group('a burst starts exactly where the grains are and how they look (no jump)', () {
    void expectContinuous(SandField f, double t) {
      final (tx, ty) = _onRing(0.6);
      final before = _positions(f, t);
      final (colors, scale, _) = _look(f, t);
      expect(f.burst(tx, ty, t), isTrue);
      final after = _positions(f, t);
      expect(_maxShift(before, after), lessThan(1e-6));
      // Ko'rinish ham: o'lcham, shaffoflik, rang ("toj", chaqnash) bir xil.
      final (colors2, scale2, _) = _look(f, t);
      for (var i = 0; i < f.count; i++) {
        expect(((colors2[i] >> 24) & 0xFF) - ((colors[i] >> 24) & 0xFF), inInclusiveRange(-1, 1), reason: 'alpha $i');
        expect(colors2[i] & 0xFFFFFF, colors[i] & 0xFFFFFF, reason: 'colour $i');
        expect(scale2[i], closeTo(scale[i], scale[i] * 1e-4), reason: 'size $i');
      }
      // Darhol keyin ham — faqat tezlik bilan (1 ms da bir necha pt dan kam).
      expect(_maxShift(after, _positions(f, t + 0.001)), lessThan(5));
    }

    test('from the idle ring', () {
      final f = _field()..assemble(0);
      expectContinuous(f, 5);
    });

    test('mid-assembly (entry)', () {
      final f = _field()..assemble(0);
      expectContinuous(f, 1.3);
    });

    test('mid-scatter and mid-return of an earlier burst', () {
      final f = _field()..assemble(0);
      final (tx, ty) = _onRing(-2.2);
      f.burst(tx, ty, 6);
      expectContinuous(f, 6.25); // hali sochilmoqda (chaqnash so'nmoqda)
      expectContinuous(f, 6.25 + 1.8); // qaytmoqda
    });
  });

  group('every grain lands on its live (rotating) ring slot', () {
    test('after the entry', () {
      final f = _field()..assemble(0);
      expect(f.settledAt, closeTo(SandField.assembleSeconds, 1e-9));
      expect(_offRing(f, SandField.assembleSeconds), lessThan(1e-3));
      expect(_offRing(f, 9.7), lessThan(1e-3));
    });

    test('after a burst, also when tapped again while returning', () {
      final f = _field()..assemble(0);
      final (ax, ay) = _onRing(0.6);
      f.burst(ax, ay, 5);
      final (bx, by) = _onRing(2.4);
      f.burst(bx, by, 6.7);
      expect(f.settledAt, greaterThan(6.7 + 1.9));
      expect(f.settledAt, lessThan(6.7 + 3.5));
      expect(_offRing(f, f.settledAt), lessThan(1e-3));
      expect(_offRing(f, f.settledAt + 3.3), lessThan(1e-3));
    });

    test('per grain: position always follows the velocity (no snap on landing or between phases)', () {
      // Har 0,5 ms da |Δx − v·Δt| — sakrash bo'lsa (masalan, qo'nishda 6 pt)
      // shu yerda ko'rinadi; silliq harakatda faqat tezlanish izi (< 1,2 pt).
      final f = _field(count: 3000)..assemble(0);
      const dt = 0.0005;
      void walk(double from, double to) {
        f.evaluate(from, render: false);
        var px = Float64List.fromList(f.x);
        var py = Float64List.fromList(f.y);
        var worst = 0.0;
        for (var t = from + dt; t < to; t += dt) {
          f.evaluate(t, render: false);
          for (var i = 0; i < f.count; i++) {
            final ex = f.x[i] - px[i] - f.vx[i] * dt;
            final ey = f.y[i] - py[i] - f.vy[i] * dt;
            worst = math.max(worst, math.sqrt(ex * ex + ey * ey));
          }
          px = Float64List.fromList(f.x);
          py = Float64List.fromList(f.y);
        }
        expect(worst, lessThan(1.2), reason: '$from..$to');
      }

      walk(0, SandField.assembleSeconds + 0.05);
      final (tx, ty) = _onRing(0.6);
      f.burst(tx, ty, 5);
      walk(5.0005, f.settledAt + 0.05);
    });
  });

  test('no teleports: consecutive 8 ms samples stay close across every phase boundary', () {
    final f = _field()..assemble(0);
    final bursts = <double, double>{1.2: 0.6, 4.0: 2.0, 4.5: -1.0, 6.3: 3.0, 11.0: -2.4};
    var prev = _positions(f, 0);
    var worst = 0.0;
    for (var k = 1; k <= 1900; k++) {
      final t = k * 0.008;
      for (final e in bursts.entries) {
        if ((e.key - t).abs() < 1e-9) {
          final (tx, ty) = _onRing(e.value);
          expect(f.burst(tx, ty, t), isTrue);
        }
      }
      final next = _positions(f, t);
      worst = math.max(worst, _maxShift(prev, next));
      prev = next;
    }
    // Eng tez zarra ham (zarba turtkisi, ~2 000 pt/s) 8 ms da 20 pt dan kam.
    expect(worst, lessThan(20));
    expect(worst, greaterThan(4)); // portlash haqiqatan bo'ldi
  });

  test('the ring settles smoothly: no snap when the last grains arrive', () {
    final f = _field()..assemble(0);
    var prev = _positions(f, SandField.assembleSeconds - 0.06);
    for (var t = SandField.assembleSeconds - 0.059; t < SandField.assembleSeconds + 0.06; t += 0.001) {
      final next = _positions(f, t);
      // Faqat halqa tezligi (~25 pt/s): 1 ms da < 0,08 pt.
      expect(_maxShift(prev, next), lessThan(0.08));
      prev = next;
    }
  });

  test('the burst flows: neighbouring grains fly together (no crossing "needles")', () {
    final f = _field()..assemble(0);
    final (tx, ty) = _onRing(0.6);
    f.burst(tx, ty, 6);
    // Tasodifiy yo'nalishlarda ~0,2; eski "igna"larda 0,6 atrofida edi.
    for (final (dt, min) in const [(0.1, 0.8), (0.2, 0.8), (0.3, 0.7)]) {
      f.evaluate(6 + dt, render: false);
      expect(_coherence(f), greaterThan(min), reason: '+$dt s');
    }
    // Qum halqa ichini ham to'ldiradi (o'rtada bo'shliq qolmaydi).
    f.evaluate(6.3, render: false);
    var inside = 0;
    for (var i = 0; i < f.count; i++) {
      if (math.sqrt(math.pow(f.x[i] - _cx, 2) + math.pow(f.y[i] - _cy, 2)) < 0.7 * _r) inside++;
    }
    expect(inside / f.count, greaterThan(0.03));
  });

  test('the return is one vortex: grains do not spiral back against the rotation', () {
    final f = _field()..assemble(0);
    final (tx, ty) = _onRing(0.6);
    f.burst(tx, ty, 6);
    var against = 0;
    var samples = 0;
    for (var t = 7.0; t < f.settledAt; t += 0.05) {
      f.evaluate(t, render: false);
      for (var i = 0; i < f.count; i++) {
        final dx = f.x[i] - _cx;
        final dy = f.y[i] - _cy;
        final r2 = dx * dx + dy * dy;
        if (f.vx[i] * f.vx[i] + f.vy[i] * f.vy[i] < 900 || r2 < 100) continue;
        samples++;
        if ((dx * f.vy[i] - dy * f.vx[i]) / r2 < -0.3) against++;
      }
    }
    expect(against / samples, lessThan(0.01));
  });

  test('rapid taps do not pile up energy: the sand stays on screen and comes back calmly', () {
    final f = _field()..assemble(0);
    for (final e in {6.0: 0.6, 6.15: 0.2, 6.3: -0.4, 6.45: 0.9, 6.6: 0.0}.entries) {
      final (tx, ty) = _onRing(e.value);
      expect(f.burst(tx, ty, e.key), isTrue);
    }
    for (final dt in const [0.2, 0.5, 1.0]) {
      f.evaluate(6.6 + dt, render: false);
      var off = 0;
      var far = 0.0;
      var fast = 0.0;
      for (var i = 0; i < f.count; i++) {
        if (f.x[i] < 0 || f.x[i] > _w || f.y[i] < 0 || f.y[i] > _h) off++;
        far = math.max(far, math.sqrt(math.pow(f.x[i] - _cx, 2) + math.pow(f.y[i] - _cy, 2)));
        fast = math.max(fast, math.sqrt(f.vx[i] * f.vx[i] + f.vy[i] * f.vy[i]));
      }
      expect(off / f.count, lessThan(0.25), reason: 'off-screen at +$dt');
      expect(far, lessThan(800), reason: 'farthest grain at +$dt');
      if (dt >= 0.5) expect(fast, lessThan(1500), reason: 'fastest grain at +$dt');
    }
    expect(_offRing(f, f.settledAt), lessThan(1e-3));
  });

  test('motion trails grow and shrink smoothly: no grain brightness pops while the sand returns', () {
    // Qaytishda turtki ham, chaqnash ham yo'q — yorug'lik faqat tezlik bilan
    // silliq o'zgaradi (iz qo'shni ikki atlas qatori orasida almashadi).
    final f = _field()..assemble(0);
    final (tx, ty) = _onRing(0.6);
    f.burst(tx, ty, 6);
    f.evaluate(7.0);
    var prev = _energy(f);
    var worst = 0.0;
    var streaks = 0;
    for (var t = 7.0 + 1 / 120; t < f.settledAt; t += 1 / 120) {
      f.evaluate(t);
      streaks = math.max(streaks, f.spriteCount - f.count);
      final next = _energy(f);
      for (var i = 0; i < f.count; i++) {
        if (prev[i] > 0 && next[i] > 0) worst = math.max(worst, math.max(prev[i] / next[i], next[i] / prev[i]));
      }
      prev = next;
    }
    expect(streaks, greaterThan(1000), reason: 'returning sand does streak');
    expect(worst, lessThan(1.25));
  });

  test('taps count only on the ring area (1.35·R around the centre)', () {
    final f = _field()..assemble(0);
    expect(f.hits(_cx, _cy), isTrue);
    expect(f.hits(_cx + _r * 1.3, _cy), isTrue);
    expect(f.hits(_cx + _r * 1.4, _cy), isFalse);
    expect(f.hits(10, _cy), isFalse);
    expect(f.burst(10, _cy, 5), isFalse);
    expect(f.burstT, double.negativeInfinity);
  });

  test('settle (Reduce Motion): on the ring at once, presence 1, no glow flash', () {
    final f = _field()..settle(0);
    expect(f.settledAt, 0);
    expect(f.presenceAt(0), 1);
    expect(f.igniteAt(0), 0);
    expect(_offRing(f, 0), lessThan(1e-3));
  });

  test('presence: 0 → 1 over the entry, fades on a burst, comes back; always continuous', () {
    final f = _field();
    expect(f.presenceAt(0), 0);
    f.assemble(0);
    expect(f.presenceAt(0.5), 0);
    expect(f.presenceAt(SandField.assembleSeconds), 1);
    final (tx, ty) = _onRing(0.6);
    f.burst(tx, ty, 6);
    expect(f.presenceAt(6), 1);
    expect(f.presenceAt(6.5), lessThan(0.05));
    expect(f.presenceAt(f.settledAt), 1);
    var prev = f.presenceAt(6);
    for (var t = 6.0; t < f.settledAt + 1; t += 0.008) {
      final p = f.presenceAt(t);
      expect((p - prev).abs(), lessThan(0.06));
      prev = p;
    }
  });

  test('the glow flash on assembly does not drop when the ring is tapped again', () {
    final f = _field()..assemble(0);
    const t = SandField.assembleSeconds + 0.2;
    final before = f.igniteAt(t);
    expect(before, greaterThan(0.5));
    final (tx, ty) = _onRing(0.6);
    f.burst(tx, ty, t);
    expect(f.igniteAt(t), closeTo(before, 1e-9));
    var prev = before;
    for (var s = t; s < t + 0.5; s += 0.008) {
      final v = f.igniteAt(s);
      expect((v - prev).abs(), lessThan(0.05));
      prev = v;
    }
  });

  test('replay while scrolled: the sand appears over the visible part of the page', () {
    final f = _field()..assemble(0);
    f.assemble(10, viewTop: 300);
    f.evaluate(10.3, render: false);
    var inView = 0;
    for (var i = 0; i < f.count; i++) {
      if (f.y[i] >= 300 - 0.05 * _h && f.y[i] <= 300 + 1.05 * _h) inView++;
    }
    expect(inView / f.count, greaterThan(0.95));
    // Eski halqaning nuri qum bilan birga yo'qoladi (bo'sh halqa porlamaydi).
    expect(f.presenceAt(10), 0);
  });

  test('visibility: the ring box against the scrolled viewport', () {
    final f = _field()..assemble(0);
    expect(f.ringVisible(0), isTrue);
    expect(f.ringVisible(_cy + _r * 1.95 + 10), isFalse);
    expect(f.ringVisible(_cy - _h - _r * 1.95 - 10), isFalse);
    expect(f.quietAt, greaterThan(f.settledAt));
  });

  test('render buffers: valid atlas rects, every grain coloured, dots only in the idle ring', () {
    final f = _field()..assemble(0);
    for (final t in const [0.2, 1.5, 3.4, 8.0]) {
      f.evaluate(t);
      expect(f.spriteCount, inInclusiveRange(f.count, 2 * f.count));
      for (var j = 0; j < f.spriteCount; j++) {
        final k = j * 4;
        expect(f.rects[k + 2], greaterThan(f.rects[k]));
        expect(f.rects[k + 2], lessThanOrEqualTo(SandField.atlasWidth));
        expect(f.rects[k + 3], lessThanOrEqualTo(SandField.atlasHeight));
        expect(f.transforms[k].isFinite && f.transforms[k + 2].isFinite, isTrue);
      }
    }
    // Sokin halqada hamma zarra ko'rinadi (alfa > 0) va toza nuqta.
    f.evaluate(8);
    expect(f.spriteCount, f.count);
    expect(f.colors.sublist(0, f.count).where((c) => (c >> 24) & 0xFF == 0), isEmpty);
    expect([for (var i = 0; i < f.count; i++) f.rects[i * 4 + 2]].where((w) => w != SandField.sprite), isEmpty);
  });
}
