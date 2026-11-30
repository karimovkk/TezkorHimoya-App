import '../l10n/gen/app_localizations.dart';
import 'phone_format.dart';

/// Forma tekshiruvlari. Natija — xato matni yoki null.
abstract final class Validators {
  static String? required(AppLocalizations l, String? v) =>
      (v == null || v.trim().isEmpty) ? l.commonRequired : null;

  /// 9 ta abonent raqami.
  static String? uzPhone(AppLocalizations l, String? v) =>
      isValidUzPhone(v ?? '') ? null : l.commonPhoneInvalid;

  /// Ro'yxatdan o'tish va parolni tiklashda: kamida 8 belgi.
  static String? password(AppLocalizations l, String? v) =>
      (v ?? '').length < 8 ? l.commonPasswordTooShort : null;

  /// OTP kod — aniq 6 raqam.
  static bool isOtpCode(String v) => RegExp(r'^\d{6}$').hasMatch(v.trim());

  static String? minLength(AppLocalizations l, String? v, int min, String message) =>
      (v ?? '').trim().length < min ? message : null;
}
