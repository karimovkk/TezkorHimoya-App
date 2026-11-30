import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/two_factor_challenge.dart';

void main() {
  group('TwoFactorChallenge.fromJson', () {
    test('428 body from the OTP delivery doc', () {
      final c = TwoFactorChallenge.fromJson({
        'detail': {
          'code': 'two_factor_required',
          'method': 'sms',
          'verification_id': 'uuid-1',
          'phone': '+998901234567',
          'expires_at': '2026-11-09T12:00:00+00:00',
          'message': 'Enter the 6-digit verification code',
        },
      });
      expect(c.method, TwoFactorMethod.sms);
      expect(c.isTotp, isFalse);
      expect(c.verificationId, 'uuid-1');
      expect(c.otp.deliveryMethod, OtpChannel.sms);
      expect(c.otp.phone, '+998901234567');
      expect(c.message, 'Enter the 6-digit verification code');
    });

    test('200 + two_factor_required at the top level with a telegram method', () {
      final c = TwoFactorChallenge.fromJson({
        'two_factor_required': true,
        'two_factor_method': 'telegram',
        'verification': {'verificationId': 'v-9', 'expires_in': 120},
      });
      expect(c.method, TwoFactorMethod.telegram);
      expect(c.verificationId, 'v-9');
      expect(c.otp.expiresInSec, 120);
    });

    test('authenticator challenges are TOTP (type or method wording)', () {
      expect(TwoFactorChallenge.fromJson({'detail': {'type': 'totp', 'verification_id': 'a'}}).isTotp, isTrue);
      expect(
        TwoFactorChallenge.fromJson({'detail': {'method': 'authenticator', 'verification_id': 'a'}}).isTotp,
        isTrue,
      );
      final t = TwoFactorChallenge.fromJson({'detail': {'method': 'totp', 'verification_id': 'a'}});
      expect(t.otp.deliveryMethod, isNull);
      expect(t.otp.hasServerExpiry, isFalse);
    });

    test('no method → unknown; message falls back to detail text, message and error', () {
      final a = TwoFactorChallenge.fromJson({'detail': '2FA kodini kiriting'});
      expect(a.method, TwoFactorMethod.unknown);
      expect(a.verificationId, '');
      expect(a.message, '2FA kodini kiriting');
      expect(TwoFactorChallenge.fromJson({'error': 'Tasdiqlash kerak'}).message, 'Tasdiqlash kerak');
      expect(
        TwoFactorChallenge.fromJson({'detail': {'message': 'Kod yuborildi', 'verification_id': 'x'}}).message,
        'Kod yuborildi',
      );
      // Obyekt hech qachon matn bo'lib chiqmaydi.
      expect(TwoFactorChallenge.fromJson({'message': {'uz': 'x'}}).message, '');
    });

    test('a machine code is never kept as the message', () {
      expect(TwoFactorChallenge.fromJson({'detail': 'two_factor_required'}).message, '');
      expect(TwoFactorChallenge.fromJson({'detail': {'message': 'otp.delivery_failed'}}).message, '');
      // Kod o'tkazib yuboriladi, keyingi odam o'qiydigan matn olinadi.
      expect(
        TwoFactorChallenge.fromJson({'message': 'two_factor_required', 'error': 'Kodni yuborib bo\'lmadi'}).message,
        "Kodni yuborib bo'lmadi",
      );
    });
  });
}
