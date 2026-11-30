import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';

void main() {
  test('subscriber digits strip the country code', () {
    expect(uzSubscriber('+998 90 123 45 67'), '901234567');
    expect(uzSubscriber('998901234567'), '901234567');
    expect(uzSubscriber('90 123-45-67'), '901234567');
    expect(uzSubscriber('99 800 00 00'), '998000000'); // operator 99 raqami saqlanadi
  });

  test('E.164 and display', () {
    expect(normUzPhone('90 123 45 67'), '+998901234567');
    expect(formatUzPhone('901234567'), '+998 90 123 45 67');
    expect(formatUzSubscriber('9012'), '90 12');
    expect(formatUzPhone(''), '+998');
  });

  test('validation', () {
    expect(isValidUzPhone('90 123 45 67'), isTrue);
    expect(isValidUzPhone('90 123 45'), isFalse);
  });

  test('masking', () {
    expect(maskUzPhone('+998901234567'), '+998 90 *** ** 67');
    expect(maskUzPhone('12345'), '•••45'); // to'liq bo'lmagan raqam
    expect(maskUzPhone(''), '');
  });
}
