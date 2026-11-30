import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/security/lock_config.dart';

Map<String, Object?> _json({Object? v = 1}) => {
  'v': v,
  'uid': 'u1',
  'settings': {'enabled': true, 'biometric': false, 'delay_sec': 0, 'updated_at': '2026-11-20T10:00:00.000Z'},
  'pin': {
    'alg': 'pbkdf2-sha256',
    'iter': 150000,
    'len': 4,
    'salt': base64.encode(List.filled(16, 7)),
    'hash': base64.encode(List.filled(32, 9)),
    'set_at': '2026-11-20T10:00:00.000Z',
  },
  'bio': {'token': null},
};

Matcher _throws(LockRecordKind kind) => throwsA(isA<LockRecordException>().having((e) => e.kind, 'kind', kind));

void main() {
  test('round trip', () {
    final c = LockConfig.fromJson(_json());
    final back = LockConfig.parse(c.encode());
    expect(back.uid, 'u1');
    expect(back.settings, c.settings);
    expect(back.pin.iter, 150000);
    expect(back.pin.salt, Uint8List.fromList(List.filled(16, 7)));
    expect(back.bioToken, isNull);
    final withToken = c.copyWith(bioToken: 'd:abc');
    expect(LockConfig.parse(withToken.encode()).bioToken, 'd:abc');
  });

  test('unknown keys are ignored', () {
    final j = _json()
      ..['extra'] = 1
      ..['settings'] = {...(_json()['settings']! as Map), 'future': true};
    expect(LockConfig.fromJson(j).settings.enabled, isTrue);
  });

  test('missing fields → invalid', () {
    for (final key in ['uid', 'settings', 'pin']) {
      expect(() => LockConfig.fromJson(_json()..remove(key)), _throws(LockRecordKind.invalid), reason: key);
    }
    final s = {...(_json()['settings']! as Map)}..remove('enabled');
    expect(() => LockConfig.fromJson(_json()..['settings'] = s), _throws(LockRecordKind.invalid));
  });

  test('version: 2 → unsupported; 0, missing or text → invalid', () {
    expect(() => LockConfig.fromJson(_json(v: 2)), _throws(LockRecordKind.unsupported));
    expect(() => LockConfig.fromJson(_json(v: 0)), _throws(LockRecordKind.invalid));
    expect(() => LockConfig.fromJson(_json(v: null)), _throws(LockRecordKind.invalid));
    expect(() => LockConfig.fromJson(_json(v: '1')), _throws(LockRecordKind.invalid));
  });

  test('empty uid and empty or broken text → invalid', () {
    expect(() => LockConfig.fromJson(_json()..['uid'] = ''), _throws(LockRecordKind.invalid));
    expect(() => LockConfig.parse(''), _throws(LockRecordKind.invalid));
    expect(() => LockConfig.parse('{not json'), _throws(LockRecordKind.invalid));
    expect(() => LockConfig.parse('[]'), _throws(LockRecordKind.invalid));
  });

  test('delay out of 0..3600 → 0; a non-option value in range is kept', () {
    Map<String, Object?> withDelay(Object d) =>
        _json()..['settings'] = {...(_json()['settings']! as Map), 'delay_sec': d};
    expect(LockConfig.fromJson(withDelay(-5)).settings.delaySec, 0);
    expect(LockConfig.fromJson(withDelay(99999)).settings.delaySec, 0);
    expect(LockConfig.fromJson(withDelay(120)).settings.delaySec, 120);
    expect(() => LockConfig.fromJson(withDelay('60')), _throws(LockRecordKind.invalid));
  });

  test('PIN length 3 or 7 → invalid', () {
    for (final len in [3, 7]) {
      final pin = {...(_json()['pin']! as Map), 'len': len};
      expect(() => LockConfig.fromJson(_json()..['pin'] = pin), _throws(LockRecordKind.invalid), reason: '$len');
    }
  });

  test('bio token must be text or null', () {
    expect(() => LockConfig.fromJson(_json()..['bio'] = {'token': 5}), _throws(LockRecordKind.invalid));
    expect(LockConfig.fromJson(_json()..remove('bio')).bioToken, isNull);
  });

  test('toString shows no salt, hash or token', () {
    final c = LockConfig.fromJson(_json()).copyWith(bioToken: 'secret-token');
    final text = '$c ${c.pin} ${c.settings}';
    expect(text, isNot(contains(base64.encode(List.filled(16, 7)))));
    expect(text, isNot(contains(base64.encode(List.filled(32, 9)))));
    expect(text, isNot(contains('secret-token')));
  });
}
