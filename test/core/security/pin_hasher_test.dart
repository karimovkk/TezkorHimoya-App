import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/security/lock_config.dart';
import 'package:tezkor_himoya_app/core/security/lock_policy.dart';
import 'package:tezkor_himoya_app/core/security/pin_hasher.dart';

/// Tez sinov uchun: haqiqiy isolate'lar, lekin takrorlar kam (yozuv
/// tekshiruvining pastki chegarasi — 10 000).
const _hasher = Pbkdf2PinHasher(minIter: 10000, maxIter: 20000, target: Duration(milliseconds: 5), sampleIter: 100);

Uint8List _pin(List<int> d) => Uint8List.fromList(d);

void main() {
  test('calibration: floor, cap, rounding down to 10 000, elapsed ≤ 0', () {
    const t = Duration(milliseconds: 250);
    expect(calibrateIterations(10000, const Duration(seconds: 2), t, 50000, 400000), 50000);
    expect(calibrateIterations(10000, const Duration(microseconds: 10), t, 50000, 400000), 400000);
    expect(calibrateIterations(10000, const Duration(milliseconds: 23), t, 50000, 400000), 100000);
    expect(calibrateIterations(10000, Duration.zero, t, 50000, 400000), 400000);
  });

  test('create → verify true; a wrong PIN → false', () async {
    final record = await _hasher.create(_pin([1, 3, 5, 7]));
    expect(record.alg, PinRecord.algorithm);
    expect(record.len, 4);
    expect(record.iter, inInclusiveRange(10000, 20000));
    expect(await _hasher.verify(_pin([1, 3, 5, 7]), record), isTrue);
    expect(await _hasher.verify(_pin([1, 3, 5, 8]), record), isFalse);
    expect(await _hasher.verify(_pin([1, 3, 5]), record), isFalse);
  });

  test('two creates of the same PIN → different salt and hash', () async {
    final a = await _hasher.create(_pin([2, 4, 6, 9]));
    final b = await _hasher.create(_pin([2, 4, 6, 9]));
    expect(a.salt, isNot(b.salt));
    expect(a.hash, isNot(b.hash));
  });

  test('the caller buffer is left as it was (the caller zeroes it)', () async {
    final pin = _pin([4, 8, 1, 5]);
    await _hasher.create(pin);
    expect(pin, [4, 8, 1, 5]);
  });

  test('record JSON round trip still verifies', () async {
    final record = await _hasher.create(_pin([9, 0, 4, 2]));
    final back = PinRecord.fromJson(jsonDecode(jsonEncode(record.toJson())));
    expect(await _hasher.verify(_pin([9, 0, 4, 2]), back), isTrue);
    expect(back.toString(), isNot(contains(base64.encode(record.hash))));
    expect(back.toString(), isNot(contains(base64.encode(record.salt))));
  });

  group('tampered records → LockRecordException', () {
    late Map<String, Object?> json;
    setUpAll(() async => json = (await _hasher.create(_pin([1, 3, 5, 7]))).toJson());

    Map<String, Object?> with_(String k, Object? v) => {...json, k: v};

    test(
      'algorithm',
      () => expect(() => PinRecord.fromJson(with_('alg', 'sha1')), throwsA(isA<LockRecordException>())),
    );
    test('iterations', () {
      expect(() => PinRecord.fromJson(with_('iter', 5)), throwsA(isA<LockRecordException>()));
      expect(() => PinRecord.fromJson(with_('iter', 3000000)), throwsA(isA<LockRecordException>()));
    });
    test('15-byte salt', () {
      expect(
        () => PinRecord.fromJson(with_('salt', base64.encode(List.filled(15, 1)))),
        throwsA(isA<LockRecordException>()),
      );
    });
    test('31-byte hash', () {
      expect(
        () => PinRecord.fromJson(with_('hash', base64.encode(List.filled(31, 1)))),
        throwsA(isA<LockRecordException>()),
      );
    });
    test('bad base64', () {
      expect(() => PinRecord.fromJson(with_('salt', 'not base64!!')), throwsA(isA<LockRecordException>()));
      expect(() => PinRecord.fromJson(with_('hash', 'AAAA')), throwsA(isA<LockRecordException>()));
    });
    test('verify rejects a tampered in-memory record', () async {
      final r = PinRecord.fromJson(json);
      final bad = PinRecord(iter: 5, len: r.len, salt: r.salt, hash: r.hash, setAt: r.setAt);
      expect(() => _hasher.verify(_pin([1, 3, 5, 7]), bad), throwsA(isA<LockRecordException>()));
    });
  });
}
