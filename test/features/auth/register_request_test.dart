import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_request.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_role.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/uz_region.dart';

void main() {
  const base = RegisterRequest(
    role: RegisterRole.lawyer,
    firstName: 'Aziz',
    lastName: 'Karimov',
    region: 'tashkent',
    phone: '+998901234567',
    password: 'secret-pass',
    channel: OtpChannel.sms,
  );

  test('toJson: backend role, composed name, empty optionals omitted', () {
    expect(base.toJson(), {
      'role': 'yurist',
      'name': 'Aziz Karimov',
      'phone': '+998901234567',
      'password': 'secret-pass',
      'otp_delivery_method': 'sms',
      'region': 'tashkent',
      'first_name': 'Aziz',
      'last_name': 'Karimov',
    });
  });

  test('middle name is sent when present', () {
    const r = RegisterRequest(
      role: RegisterRole.advocate,
      firstName: 'Aziz',
      lastName: 'Karimov',
      middleName: 'Olimovich',
      region: 'samarkand',
      phone: '+998901234567',
      password: 'secret-pass',
      channel: OtpChannel.telegramBot,
    );
    final j = r.toJson();
    expect(j['role'], 'advokat');
    expect(j['name'], 'Aziz Karimov Olimovich');
    expect(j['middle_name'], 'Olimovich');
    expect(j.keys, isNot(contains(startsWith('ref'))), reason: 'nothing but the form is sent');
    expect(j['otp_delivery_method'], 'telegram_bot');
  });

  test('sameIssue depends on the channel and on the form', () {
    expect(base.sameIssue(base.withChannel(OtpChannel.sms)), isTrue);
    expect(base.sameIssue(base.withChannel(OtpChannel.telegramGateway)), isFalse);
    expect(base.toString(), isNot(contains('secret-pass')));
    expect(base.sameIssue(base.withRegion('samarkand')), isFalse);
    expect(base.withRegion('samarkand').sameIssue(base.withRegion('samarkand')), isTrue);
  });

  test('roles and regions map to backend values', () {
    expect(RegisterRole.client.wire, 'client');
    expect(RegisterRole.lawyer.wire, 'yurist');
    expect(RegisterRole.advocate.wire, 'advokat');
    // 14 ta hudud, foydalanuvchi tartibida: Toshkent shahri, keyin alifbo.
    expect(UzRegion.values.map((r) => r.wire), [
      'tashkent',
      'andijan',
      'bukhara',
      'fergana',
      'jizzakh',
      'namangan',
      'navoi',
      'kashkadarya',
      'karakalpakstan',
      'samarkand',
      'syrdarya',
      'surkhandarya',
      'tashkent_region',
      'khorezm',
    ]);
    const tashkentRegion = RegisterRequest(
      role: RegisterRole.client,
      firstName: 'Aziz',
      lastName: 'Karimov',
      region: 'tashkent_region',
      phone: '+998901234567',
      password: 'secret-pass',
      channel: OtpChannel.sms,
    );
    expect(tashkentRegion.toJson()['region'], UzRegion.tashkentRegion.wire);
  });
}

extension on RegisterRequest {
  RegisterRequest withRegion(String value) => RegisterRequest(
    role: role,
    firstName: firstName,
    lastName: lastName,
    middleName: middleName,
    region: value,
    phone: phone,
    password: password,
    channel: channel,
  );
}
