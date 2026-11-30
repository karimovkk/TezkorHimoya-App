import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_option.dart';

/// Foydalanuvchining OTP kanali sozlamalari: `GET /auth/otp-delivery`.
///
/// Web: `getOtpDelivery` (`law/lib/services/backend.ts`). Tanlangan usul
/// faqat yangi usulda kelgan kod tasdiqlangandan keyin o'zgaradi — ilova
/// uni o'zi almashtirmaydi, sozlamalarni qayta o'qiydi.
class OtpDeliverySettings {
  const OtpDeliverySettings({
    required this.selectedMethod,
    required this.defaultMethod,
    required this.language,
    required this.phone,
    required this.options,
  });

  final OtpDeliveryMethod selectedMethod;
  final OtpDeliveryMethod defaultMethod;

  /// OTP xabarlari tili (masalan `uz_latn`).
  final String language;

  /// Egasining o'z raqami.
  final String phone;

  /// Har usul bitta qator, backend tartibida.
  final List<OtpDeliveryOption> options;

  /// Faqat `available == true` usullar.
  List<OtpDeliveryMethod> get availableMethods =>
      [for (final o in options) if (o.available) o.method];

  factory OtpDeliverySettings.fromJson(Map<String, dynamic> j) {
    final seen = <OtpDeliveryMethod>{};
    final options = <OtpDeliveryOption>[];
    for (final raw in listOf(j['options'])) {
      final o = OtpDeliveryOption.maybeFromJson(dict(raw));
      if (o != null && seen.add(o.method)) options.add(o);
    }
    final defaultMethod = OtpDeliveryMethod.parse(j['default_method']);
    return OtpDeliverySettings(
      selectedMethod: OtpDeliveryMethod.parse(j['selected_method']) ?? defaultMethod ?? OtpDeliveryMethod.fallback,
      defaultMethod: defaultMethod ?? OtpDeliveryMethod.fallback,
      language: str(j['language']).trim(),
      phone: str(j['phone']).trim(),
      options: options,
    );
  }
}
