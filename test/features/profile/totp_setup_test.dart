import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/totp_setup.dart';

void main() {
  test('setup with secret, otpauth URL and data:image QR', () {
    final s = TotpSetup.fromJson({
      'setup_id': 'ts_1',
      'secret': 'JBSWY3DPEHPK3PXP',
      'otpauth_url': 'otpauth://totp/Tezkor%20Himoya:+998901234567?secret=JBSWY3DPEHPK3PXP&issuer=Tezkor%20Himoya',
      'qr_code': 'data:image/png;base64,iVBORw0KGgo=',
      'expires_at': '2026-11-13T10:10:00Z',
    });
    expect(s.setupId, 'ts_1');
    expect(s.secret, 'JBSWY3DPEHPK3PXP');
    expect(s.otpauthUrl, startsWith('otpauth://totp/'));
    expect(s.qrCode, 'data:image/png;base64,iVBORw0KGgo=');
    expect(s.expiresAt, DateTime.utc(2026, 11, 13, 10, 10));
    expect(s.usable, isTrue);
  });

  test('fallback keys: id, provisioning_uri; secret parsed from the URI', () {
    final s = TotpSetup.fromJson({
      'id': 'ts_2',
      'provisioning_uri': 'otpauth://totp/x?issuer=T&secret=ABC%3D%3D',
      'qr_code_url': 'https://lexgo.api.cognilabs.org/qr/ts_2.png',
    });
    expect(s.setupId, 'ts_2');
    expect(s.secret, 'ABC==');
    expect(s.qrCode, 'https://lexgo.api.cognilabs.org/qr/ts_2.png');
  });

  test('non-otpauth URI is dropped; verification_id as setup id', () {
    final s = TotpSetup.fromJson({'verification_id': 'v9', 'uri': 'https://evil.example/x?secret=AAA'});
    expect(s.setupId, 'v9');
    expect(s.otpauthUrl, '');
    expect(s.secret, '', reason: 'secret is only parsed from an otpauth URI');
    expect(s.usable, isFalse);
  });

  test('QR sources (web qrSrc)', () {
    expect(TotpSetup.qrSource('<svg xmlns="http://www.w3.org/2000/svg"></svg>'), startsWith('data:image/svg+xml'));
    final b64 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
    expect(TotpSetup.qrSource(b64), 'data:image/png;base64,$b64');
    expect(TotpSetup.qrSource('/auth/2fa/totp/qr/ts_1'), '/auth/2fa/totp/qr/ts_1');
    expect(TotpSetup.qrSource('http://insecure/qr.png'), '');
    expect(TotpSetup.qrSource(null), '');
    final s = TotpSetup.fromJson({'setup_id': 's', 'qr_image': '/qr/s.png'});
    expect(s.qrCode, '/qr/s.png');
    expect(s.usable, isTrue);
  });
}
