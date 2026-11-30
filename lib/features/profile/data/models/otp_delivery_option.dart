import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';

/// `GET /auth/otp-delivery` → `options[]` elementi.
class OtpDeliveryOption {
  const OtpDeliveryOption({
    required this.method,
    required this.title,
    required this.available,
    required this.requiresVerification,
  });

  final OtpDeliveryMethod method;

  /// Server sarlavhasi (ekranda o'z tarjimamiz ishlatiladi).
  final String title;

  /// Standart true. Faqat `available == true` usullar ko'rsatiladi.
  final bool available;

  /// Standart true.
  final bool requiresVerification;

  /// Noma'lum usul bo'lsa null (web ham tashlab yuboradi).
  static OtpDeliveryOption? maybeFromJson(Map<String, dynamic> j) {
    final method = OtpDeliveryMethod.parse(j['method']);
    if (method == null) return null;
    return OtpDeliveryOption(
      method: method,
      title: str(j['title']).trim(),
      available: boolOf(j['available'], true),
      requiresVerification: boolOf(j['requires_verification'], true),
    );
  }
}
