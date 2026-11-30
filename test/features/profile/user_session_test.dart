import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/user_session.dart';

void main() {
  test('session row with canonical keys', () {
    final s = UserSession.fromJson({
      'id': 'sess_1',
      'device_label': 'TezkorHimoya/1.0.0 (iOS 18.1) Mobile',
      'ip': '213.230.64.10',
      'status': 'active',
      'last_used_at': '2026-11-13T08:15:00',
      'expires_at': '2026-12-13T08:15:00Z',
      'current': true,
    });
    expect(s.id, 'sess_1');
    expect(s.deviceLabel, contains('iOS'));
    expect(s.ip, '213.230.64.10');
    expect(s.status, 'active');
    expect(s.lastUsedAt, DateTime.utc(2026, 11, 13, 8, 15));
    expect(s.expiresAt, DateTime.utc(2026, 12, 13, 8, 15));
    expect(s.current, isTrue);
  });

  test('fallback keys: device, ip_address, last_active, is_current / this_device', () {
    final a = UserSession.fromJson({'id': 2, 'device': 'Chrome on Windows', 'ip_address': '10.0.0.1', 'last_active': 1767225600, 'is_current': false});
    expect(a.id, '2');
    expect(a.deviceLabel, 'Chrome on Windows');
    expect(a.ip, '10.0.0.1');
    expect(a.lastUsedAt, isNotNull);
    expect(a.status, 'active', reason: 'status defaults to active');
    expect(a.current, isFalse);
    expect(UserSession.fromJson({'id': 'x', 'this_device': 1}).current, isTrue);
    expect(UserSession.fromJson({'id': 'y', 'is_this_device': true}).current, isTrue);
  });

  test('no current flag at all → null (unknown)', () {
    expect(UserSession.fromJson({'id': 'z'}).current, isNull);
  });
}
