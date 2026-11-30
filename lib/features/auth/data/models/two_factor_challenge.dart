import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';

/// 2FA turi: kod yuborilgan (Telegram yoki SMS) yoki authenticator ilovasi.
enum TwoFactorMethod { telegram, sms, totp, unknown }

/// Login 2FA challenge'i: 428 javobi yoki 200 + `two_factor_required: true`
/// (tokensiz). Ma'lumot `detail` ichida yoki top-level'da keladi.
///
/// Web manbasi: `normChallenge` (`law/lib/services/backend.ts`).
class TwoFactorChallenge {
  const TwoFactorChallenge({required this.otp, required this.method, required this.message});

  final OtpChallenge otp;
  final TwoFactorMethod method;

  /// Server so'zlari (o'zbekcha). Challenge ishlamasa (ID yo'q) shu ko'rsatiladi.
  /// Mashina kodi (`two_factor_required`) bu yerga tushmaydi ('' bo'ladi).
  final String message;

  bool get isTotp => method == TwoFactorMethod.totp;
  String get verificationId => otp.verificationId;

  factory TwoFactorChallenge.fromJson(Map<String, dynamic> j) {
    final dd = j['detail'] is Map ? dict(j['detail']) : const <String, dynamic>{};
    final raw = str(
      pick(dd, const ['method', 'two_factor_method', 'type']) ?? pick(j, const ['method', 'two_factor_method']),
    ).toLowerCase();
    final method = RegExp('totp|authenticator|app').hasMatch(raw)
        ? TwoFactorMethod.totp
        : raw.contains('telegram')
            ? TwoFactorMethod.telegram
            : raw.isNotEmpty
                ? TwoFactorMethod.sms
                : TwoFactorMethod.unknown;
    final otp = OtpChallenge.fromJson(j);
    // Faqat bo'sh bo'lmagan matnlar (obyekt hech qachon matn bo'lib chiqmasin)
    // va mashina kodi emas (u foydalanuvchiga ko'rsatilmaydi).
    String text(Object? x) => x is String && x.trim().isNotEmpty && !ApiError.isCodeLike(x) ? x : '';
    final message = [text(otp.message), text(dd['message']), text(j['detail']), text(j['message']), text(j['error'])]
        .firstWhere((m) => m.trim().isNotEmpty, orElse: () => '');
    return TwoFactorChallenge(otp: otp, method: method, message: message);
  }
}
