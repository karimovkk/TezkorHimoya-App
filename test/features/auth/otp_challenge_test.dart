import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';

void main() {
  group('OtpChallenge.fromJson', () {
    test('register/start typical response (OTP delivery doc)', () {
      final c = OtpChallenge.fromJson({
        'verification_id': '0b7d6c1e-8a51-4b8e-9d1c-3f0e5a7a2b11',
        'phone': '+998901234567',
        'region': 'Tashkent',
        'expires_at': '2026-11-09T12:00:00+00:00',
        'telegram_bot_link': null,
        'delivery_method': 'sms',
        'delivery_status': 'waiting',
        'message': 'Verification code sent',
      });
      expect(c.verificationId, '0b7d6c1e-8a51-4b8e-9d1c-3f0e5a7a2b11');
      expect(c.phone, '+998901234567');
      expect(c.deliveryMethod, OtpChannel.sms);
      expect(c.serverExpiresAt, DateTime.utc(2026, 11, 9, 12));
      expect(c.expiresInSec, isNull);
      expect(c.hasServerExpiry, isTrue);
      expect(c.message, 'Verification code sent');
      expect(c.telegramBotLink, '');
      expect(c.resendAfterSec, 0);
    });

    test('id may sit in verification, data or detail wrappers and use other names', () {
      expect(OtpChallenge.fromJson({'verification': {'verification_id': 'v1'}}).verificationId, 'v1');
      expect(OtpChallenge.fromJson({'data': {'verificationId': 'v2'}}).verificationId, 'v2');
      expect(OtpChallenge.fromJson({'detail': {'challenge_id': 'v3'}}).verificationId, 'v3');
      expect(OtpChallenge.fromJson({'message': 'x'}).verificationId, '');
    });

    test('428 detail challenge: method names the channel, phone and message from detail', () {
      final c = OtpChallenge.fromJson({
        'detail': {
          'code': 'two_factor_required',
          'method': 'telegram',
          'verification_id': 'abc',
          'phone': '+998901112233',
          'expires_at': '2026-11-09T12:00:00',
          'message': 'Enter the 6-digit verification code',
        },
      });
      expect(c.verificationId, 'abc');
      expect(c.phone, '+998901112233');
      expect(c.deliveryMethod, OtpChannel.telegramBot);
      // Zonasiz vaqt UTC deb o'qiladi.
      expect(c.serverExpiresAt, DateTime.utc(2026, 11, 9, 12));
      expect(c.message, 'Enter the 6-digit verification code');
    });

    test('expiry seconds fallbacks and resend wait keys (capped at 1 hour)', () {
      final a = OtpChallenge.fromJson({'verification_id': 'x', 'expires_in': 120, 'resend_after': 45});
      expect(a.expiresInSec, 120);
      expect(a.resendAfterSec, 45);
      final b = OtpChallenge.fromJson({'verification_id': 'x', 'ttl_seconds': '90', 'resend_available_in': 7200});
      expect(b.expiresInSec, 90);
      expect(b.resendAfterSec, 3600);
      final c = OtpChallenge.fromJson({
        'verification_id': 'x',
        'expires_in_seconds': 60,
        'next_resend_at': '2026-11-09T12:01:00Z',
      });
      expect(c.expiresInSec, 60);
      expect(c.resendAvailableAt, DateTime.utc(2026, 11, 9, 12, 1));
    });

    test('telegram link only for https:// or tg://, with key fallbacks', () {
      expect(
        OtpChallenge.fromJson({'verification_id': 'x', 'telegram_bot_link': 'https://t.me/tezkor_bot?start=abc'})
            .telegramBotLink,
        'https://t.me/tezkor_bot?start=abc',
      );
      expect(OtpChallenge.fromJson({'verification_id': 'x', 'bot_link': 'tg://resolve?domain=bot'}).telegramBotLink,
          'tg://resolve?domain=bot');
      expect(OtpChallenge.fromJson({'verification_id': 'x', 'telegram_url': 'http://t.me/x'}).telegramBotLink, '');
      expect(OtpChallenge.fromJson({'verification_id': 'x', 'telegram_link': 'javascript:alert(1)'}).telegramBotLink,
          '');
    });

    test('delivery method falls back to top level and to method', () {
      expect(
        OtpChallenge.fromJson({'data': {'verification_id': 'x'}, 'delivery_method': 'telegram_gateway'}).deliveryMethod,
        OtpChannel.telegramGateway,
      );
      expect(OtpChallenge.fromJson({'verification_id': 'x', 'method': 'eskiz'}).deliveryMethod, OtpChannel.sms);
      expect(OtpChallenge.fromJson({'verification_id': 'x', 'method': 'totp'}).deliveryMethod, isNull);
    });

    test('withoutId drops the one-time id and keeps the rest', () {
      final c = OtpChallenge.fromJson({'verification_id': 'x', 'phone': '+998901234567', 'delivery_method': 'sms'});
      final d = c.withoutId();
      expect(d.verificationId, '');
      expect(d.phone, '+998901234567');
      expect(d.deliveryMethod, OtpChannel.sms);
    });
  });

  group('OtpChannel.parse', () {
    test('exact values and loose names', () {
      expect(OtpChannel.parse('telegram_bot'), OtpChannel.telegramBot);
      expect(OtpChannel.parse('SMS'), OtpChannel.sms);
      expect(OtpChannel.parse('telegram_gateway'), OtpChannel.telegramGateway);
      expect(OtpChannel.parse('gateway'), OtpChannel.telegramGateway);
      expect(OtpChannel.parse('telegram'), OtpChannel.telegramBot);
      expect(OtpChannel.parse('eskiz'), OtpChannel.sms);
      expect(OtpChannel.parse('totp'), isNull);
      expect(OtpChannel.parse(null), isNull);
      expect(OtpChannel.parse(5), isNull);
      expect(OtpChannel.fallback, OtpChannel.telegramBot);
    });
  });
}
