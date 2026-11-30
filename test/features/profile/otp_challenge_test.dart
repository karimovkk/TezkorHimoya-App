import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';

void main() {
  test('change/start response (contract sample)', () {
    final c = OtpChallenge.fromJson({
      'verification_id': 'b7e3c1a0-1111-4c3e-9e0f-1f2e3d4c5b6a',
      'phone': '+998901234567',
      'expires_at': '2026-11-09T12:00:00+00:00',
      'purpose': 'otp_delivery_change',
      'delivery_method': 'sms',
      'delivery_status': 'waiting',
      'message': 'Verification code sent',
    });
    expect(c.verificationId, 'b7e3c1a0-1111-4c3e-9e0f-1f2e3d4c5b6a');
    expect(c.phone, '+998901234567');
    expect(c.serverExpiresAt, DateTime.utc(2026, 11, 9, 12));
    expect(c.deliveryMethod, OtpDeliveryMethod.sms);
    expect(c.message, 'Verification code sent');
    expect(c.telegramBotLink, '');
    expect(c.resendAfterSec, isNull);
  });

  test('id inside detail / verification / data wrappers, alternate key names', () {
    final a = OtpChallenge.fromJson({
      'message': 'top',
      'detail': {'verificationId': 'v-1', 'method': 'telegram', 'expires_in': 120},
    });
    expect(a.verificationId, 'v-1');
    expect(a.deliveryMethod, OtpDeliveryMethod.telegramBot);
    expect(a.expiresInSec, 120);
    expect(a.message, 'top');

    final b = OtpChallenge.fromJson({
      'phone': '+998935550000',
      'verification': {'challenge_id': 'v-2', 'ttl_seconds': '90', 'message': 'inner'},
    });
    expect(b.verificationId, 'v-2');
    expect(b.phone, '+998935550000', reason: 'phone falls back to the top level');
    expect(b.expiresInSec, 90);
    expect(b.message, 'inner');

    final c = OtpChallenge.fromJson({'data': {'verification_id': 'v-3', 'expires_in_seconds': 60}});
    expect(c.verificationId, 'v-3');
    expect(c.expiresInSec, 60);
  });

  test('resend wait keys and cap', () {
    expect(OtpChallenge.fromJson({'verification_id': 'v', 'resend_after': 45}).resendAfterSec, 45);
    expect(OtpChallenge.fromJson({'verification_id': 'v', 'resend_in': '30'}).resendAfterSec, 30);
    expect(OtpChallenge.fromJson({'verification_id': 'v', 'resend_after_seconds': 99999}).resendAfterSec, 3600);
    expect(OtpChallenge.fromJson({'verification_id': 'v', 'resend_available_in': 0}).resendAfterSec, isNull);
    final at = OtpChallenge.fromJson({'verification_id': 'v', 'next_resend_at': '2026-11-13T10:00:00Z'});
    expect(at.resendAvailableAt, DateTime.utc(2026, 11, 13, 10));
  });

  test('telegram bot link: only https:// or tg://', () {
    expect(
      OtpChallenge.fromJson({'verification_id': 'v', 'telegram_bot_link': 'https://t.me/TezkorHimoyaBot?start=abc'})
          .telegramBotLink,
      'https://t.me/TezkorHimoyaBot?start=abc',
    );
    expect(OtpChallenge.fromJson({'verification_id': 'v', 'bot_link': 'tg://resolve?domain=x'}).telegramBotLink,
        'tg://resolve?domain=x');
    expect(OtpChallenge.fromJson({'verification_id': 'v', 'telegram_link': 'http://t.me/x'}).telegramBotLink, '');
    expect(OtpChallenge.fromJson({'verification_id': 'v', 'telegram_url': 'javascript:alert(1)'}).telegramBotLink, '');
  });

  test('no challenge id: empty verificationId', () {
    final c = OtpChallenge.fromJson({'message': 'Xatolik'});
    expect(c.verificationId, '');
    expect(c.deliveryMethod, isNull);
  });
}
