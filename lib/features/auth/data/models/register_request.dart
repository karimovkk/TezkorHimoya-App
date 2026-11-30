import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_role.dart';

/// `POST /auth/register/start` so'rovi. Qayta yuborish ham xuddi shu so'rov.
///
/// Parol faqat xotirada turadi (qayta yuborish uchun) va hech qayerga
/// yozilmaydi, log qilinmaydi.
///
/// Web manbasi: `registerStart` (`law/lib/services/backend.ts`).
class RegisterRequest {
  const RegisterRequest({
    required this.role,
    required this.firstName,
    required this.lastName,
    required this.region,
    required this.phone,
    required this.password,
    required this.channel,
    this.middleName = '',
  });

  final RegisterRole role;
  final String firstName;
  final String lastName;
  final String middleName;

  /// Viloyat kaliti (`tashkent`, `tashkent_region`, … — `UzRegion.wire`).
  final String region;

  /// E.164: `+998901234567`.
  final String phone;
  final String password;
  final OtpChannel channel;

  /// "Ism Familiya Otasining ismi".
  String get name => '$firstName $lastName $middleName'.replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Bo'sh ixtiyoriy maydonlar yuborilmaydi.
  Map<String, dynamic> toJson() {
    return {
      'role': role.wire,
      'name': name,
      'phone': phone,
      'password': password,
      'otp_delivery_method': channel.wire,
      if (region.isNotEmpty) 'region': region,
      if (firstName.isNotEmpty) 'first_name': firstName,
      if (lastName.isNotEmpty) 'last_name': lastName,
      if (middleName.isNotEmpty) 'middle_name': middleName,
    };
  }

  RegisterRequest withChannel(OtpChannel value) => RegisterRequest(
    role: role,
    firstName: firstName,
    lastName: lastName,
    middleName: middleName,
    region: region,
    phone: phone,
    password: password,
    channel: value,
  );

  /// Kod shu ma'lumotlar uchun berilganmi (kanal ham). Biror narsa o'zgarsa
  /// yangi kod kerak; o'zgarmasa amal qilayotgan kod qayta ishlatiladi.
  bool sameIssue(RegisterRequest o) =>
      role == o.role &&
      phone == o.phone &&
      firstName == o.firstName &&
      lastName == o.lastName &&
      middleName == o.middleName &&
      region == o.region &&
      password == o.password &&
      channel == o.channel;

  @override
  String toString() => 'RegisterRequest(${role.wire}, ${channel.wire})';
}
