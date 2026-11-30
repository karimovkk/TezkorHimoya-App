import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/security/lock_policy.dart';

List<int> _d(String s) => [for (final c in s.codeUnits) c - 0x30];

void main() {
  test('cooldown ladder: 1–4 none, then 30 s, 1, 5, 15, 60 min', () {
    expect([for (var i = 0; i <= 4; i++) cooldownFor(i)], everyElement(Duration.zero));
    expect(cooldownFor(5), const Duration(seconds: 30));
    expect(cooldownFor(6), const Duration(minutes: 1));
    expect(cooldownFor(7), const Duration(minutes: 5));
    expect(cooldownFor(8), const Duration(minutes: 15));
    expect(cooldownFor(9), const Duration(minutes: 60));
    expect(cooldownFor(12), const Duration(minutes: 60));
  });

  group('isWeakPin', () {
    test('every weak class is rejected', () {
      for (final pin in ['0000', '7777', '1234', '6789', '3210', '9876', '1212', '4545', '2580', '0852']) {
        expect(isWeakPin(_d(pin)), isTrue, reason: pin);
      }
    });

    test('each of the top-20 is rejected', () {
      const top = [
        '1234', '1111', '0000', '1212', '7777', '1004', '2000', '4444', '2222', '6969', //
        '9999', '3333', '5555', '6666', '1122', '1313', '8888', '4321', '2001', '1010',
      ];
      for (final pin in top) {
        expect(isWeakPin(_d(pin)), isTrue, reason: pin);
      }
    });

    test('30 ordinary PINs are accepted', () {
      const strong = [
        '1357', '2468', '7391', '5082', '8146', '3071', '9502', '4618', '6293', '1849', //
        '7520', '3946', '8203', '5174', '2739', '6081', '9367', '4152', '7804', '1690', //
        '5928', '3417', '8061', '2593', '6745', '9138', '4806', '7263', '1539', '0472',
      ];
      for (final pin in strong) {
        expect(isWeakPin(_d(pin)), isFalse, reason: pin);
      }
    });
  });

  group('shouldLockOnShow', () {
    bool lock(int delay, Duration wall, {Duration? mono, bool trip = false, bool prompt = false}) =>
        shouldLockOnShow(delaySec: delay, wall: wall, mono: mono ?? wall, trip: trip, promptTrip: prompt);

    test('delay 0 locks on any show', () {
      expect(lock(0, Duration.zero), isTrue);
      expect(lock(0, const Duration(seconds: 1)), isTrue);
    });

    test('delay 60: 59.9 s open, 60 s locked', () {
      expect(lock(60, const Duration(milliseconds: 59900)), isFalse);
      expect(lock(60, const Duration(seconds: 60)), isTrue);
    });

    test('negative wall clock locks, even on a trip', () {
      expect(lock(900, const Duration(seconds: -5), mono: Duration.zero, trip: true), isTrue);
    });

    test('away time is the larger of wall and monotonic', () {
      expect(lock(60, const Duration(seconds: 10), mono: const Duration(seconds: 61)), isTrue);
      expect(lock(60, const Duration(seconds: 61), mono: const Duration(seconds: 10)), isTrue);
      expect(lock(60, const Duration(seconds: 10), mono: const Duration(seconds: 20)), isFalse);
    });

    test('trip with delay 0: 2:59 open, 3:00 locked', () {
      expect(lock(0, const Duration(minutes: 2, seconds: 59), trip: true), isFalse);
      expect(lock(0, const Duration(minutes: 3), trip: true), isTrue);
    });

    test('trip with delay 5 min: 4:59 open, 5:00 locked', () {
      expect(lock(300, const Duration(minutes: 4, seconds: 59), trip: true), isFalse);
      expect(lock(300, const Duration(minutes: 5), trip: true), isTrue);
    });

    test('our own biometric prompt: 30 s open, 31 s locked', () {
      expect(lock(0, const Duration(seconds: 30), prompt: true), isFalse);
      expect(lock(0, const Duration(seconds: 31), prompt: true), isTrue);
    });
  });

  group('calibrateIterations', () {
    const target = Duration(milliseconds: 250);

    test('floor and cap', () {
      // 10 000 takror 1 s → 2 500 → pastki chegara.
      expect(calibrateIterations(10000, const Duration(seconds: 1), target, 50000, 400000), 50000);
      // 10 000 takror 1 ms → 2,5 mln → yuqori chegara.
      expect(calibrateIterations(10000, const Duration(milliseconds: 1), target, 50000, 400000), 400000);
    });

    test('rounds down to 10 000', () {
      // 10 000 × 250 / 17 = 147 058 → 140 000.
      expect(calibrateIterations(10000, const Duration(milliseconds: 17), target, 50000, 400000), 140000);
    });

    test('elapsed ≤ 0 → the cap', () {
      expect(calibrateIterations(10000, Duration.zero, target, 50000, 400000), 400000);
      expect(calibrateIterations(10000, const Duration(milliseconds: -3), target, 50000, 400000), 400000);
    });
  });
}
