import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_option.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_settings.dart';

void main() {
  test('GET /auth/otp-delivery (contract sample)', () {
    final s = OtpDeliverySettings.fromJson({
      'selected_method': 'telegram_bot',
      'language': 'uz_latn',
      'default_method': 'telegram_bot',
      'phone': '+998901234567',
      'options': [
        {'method': 'telegram_bot', 'title': 'LexGo Verification Codes bot', 'available': true, 'requires_verification': true},
        {'method': 'sms', 'title': 'SMS', 'available': true, 'requires_verification': true},
        {'method': 'telegram_gateway', 'title': 'Telegram Verification Codes', 'available': false, 'requires_verification': true},
      ],
    });
    expect(s.selectedMethod, OtpDeliveryMethod.telegramBot);
    expect(s.defaultMethod, OtpDeliveryMethod.telegramBot);
    expect(s.language, 'uz_latn');
    expect(s.phone, '+998901234567');
    expect(s.options, hasLength(3));
    expect(s.options.first.title, 'LexGo Verification Codes bot');
    expect(s.availableMethods, [OtpDeliveryMethod.telegramBot, OtpDeliveryMethod.sms]);
  });

  test('unknown methods dropped, duplicates collapsed, defaults applied', () {
    final s = OtpDeliverySettings.fromJson({
      'default_method': 'sms',
      'options': [
        {'method': 'sms'},
        {'method': 'pigeon', 'available': true},
        {'method': 'SMS', 'available': false},
        {'method': 'eskiz_sms'},
      ],
    });
    expect(s.selectedMethod, OtpDeliveryMethod.sms, reason: 'selected falls back to default_method');
    expect(s.options, hasLength(1));
    expect(s.options.single.available, isTrue, reason: 'available defaults to true');
    expect(s.options.single.requiresVerification, isTrue);
  });

  test('no methods at all: telegram_bot is the backend default', () {
    final s = OtpDeliverySettings.fromJson({});
    expect(s.selectedMethod, OtpDeliveryMethod.telegramBot);
    expect(s.defaultMethod, OtpDeliveryMethod.telegramBot);
    expect(s.options, isEmpty);
  });

  test('method parsing (web otpDeliveryOf)', () {
    expect(OtpDeliveryMethod.parse('telegram_gateway'), OtpDeliveryMethod.telegramGateway);
    expect(OtpDeliveryMethod.parse('gateway'), OtpDeliveryMethod.telegramGateway);
    expect(OtpDeliveryMethod.parse('telegram'), OtpDeliveryMethod.telegramBot);
    expect(OtpDeliveryMethod.parse(' SMS '), OtpDeliveryMethod.sms);
    expect(OtpDeliveryMethod.parse('eskiz'), OtpDeliveryMethod.sms);
    expect(OtpDeliveryMethod.parse('email'), isNull);
    expect(OtpDeliveryMethod.parse(null), isNull);
    expect(OtpDeliveryMethod.sms.wire, 'sms');
  });

  test('option with an unknown method is skipped', () {
    expect(OtpDeliveryOption.maybeFromJson({'method': 'fax'}), isNull);
    final o = OtpDeliveryOption.maybeFromJson({'method': 'sms', 'available': false, 'requires_verification': false})!;
    expect(o.available, isFalse);
    expect(o.requiresVerification, isFalse);
  });
}
