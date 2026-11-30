import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/security/lock_config.dart';

void main() {
  test('round trip', () {
    const a = LockAttempts(uid: 'u1', failed: 6, until: 1763600060000, at: 1763600000000);
    expect(LockAttempts.parse(a.encode()), a);
  });

  test('defaults: zero has no cooldown', () {
    final z = LockAttempts.zero('u1', DateTime.fromMillisecondsSinceEpoch(1763600000000));
    expect(z.failed, 0);
    expect(z.until, isNull);
    expect(z.at, 1763600000000);
    expect(LockAttempts.parse(z.encode()).untilTime, isNull);
  });

  test('null until is accepted', () {
    final a = LockAttempts.fromJson({'v': 1, 'uid': 'u1', 'failed': 2, 'until': null, 'at': 5});
    expect(a.until, isNull);
    expect(a.failed, 2);
  });

  test('negative failed, text values, missing uid or future version → errors', () {
    Matcher kind(LockRecordKind k) => throwsA(isA<LockRecordException>().having((e) => e.kind, 'kind', k));
    expect(() => LockAttempts.fromJson({'v': 1, 'uid': 'u1', 'failed': -1, 'at': 5}), kind(LockRecordKind.invalid));
    expect(() => LockAttempts.fromJson({'v': 1, 'uid': 'u1', 'failed': '1', 'at': 5}), kind(LockRecordKind.invalid));
    expect(() => LockAttempts.fromJson({'v': 1, 'failed': 1, 'at': 5}), kind(LockRecordKind.invalid));
    expect(
      () => LockAttempts.fromJson({'v': 1, 'uid': 'u1', 'failed': 1, 'until': 'x', 'at': 5}),
      kind(LockRecordKind.invalid),
    );
    expect(() => LockAttempts.fromJson({'v': 2, 'uid': 'u1', 'failed': 1, 'at': 5}), kind(LockRecordKind.unsupported));
    expect(() => LockAttempts.parse(''), kind(LockRecordKind.invalid));
  });

  test('times outside the DateTime range are invalid (no RangeError later)', () {
    Matcher invalid() => throwsA(isA<LockRecordException>().having((e) => e.kind, 'kind', LockRecordKind.invalid));
    expect(() => LockAttempts.parse('{"v":1,"uid":"u1","failed":0,"until":null,"at":9000000000000000}'), invalid());
    expect(() => LockAttempts.parse('{"v":1,"uid":"u1","failed":5,"until":-9000000000000000,"at":5}'), invalid());
    const edge = LockAttempts.maxEpochMs;
    final a = LockAttempts.fromJson({'v': 1, 'uid': 'u1', 'failed': 5, 'until': edge, 'at': -edge});
    expect(a.untilTime, isNotNull);
    expect(a.atTime, isNotNull);
  });
}
