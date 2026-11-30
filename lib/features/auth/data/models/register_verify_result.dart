import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/auth_tokens.dart';

/// `POST /auth/register/verify` natijasi.
///
/// Web manbasi: `registerVerify` (`law/lib/services/backend.ts`).
sealed class RegisterVerifyResult {
  const RegisterVerifyResult();

  /// - tokenlar → hisob yaratildi va kirildi (advokat/yurist `pending` holatda);
  /// - token yo'q + `two_factor_required` (top-level yoki `detail`) → hisob
  ///   yaratildi, lekin login + 2FA orqali kirish kerak;
  /// - token yo'q → eski "ariza adminga yuborildi" javobi.
  ///
  /// (428 javobini repository `RegisterLoginRequired` ga aylantiradi.)
  factory RegisterVerifyResult.fromJson(Map<String, dynamic> d) {
    final tokens = AuthTokens.fromJson(d);
    // Server matni; mashina kodi (`pending_review`) foydalanuvchiga ko'rsatilmaydi.
    String text(Object? v) => v is String && !ApiError.isCodeLike(v) ? v : '';
    if (!tokens.hasAccess &&
        (d['two_factor_required'] == true || dict(d['detail'])['two_factor_required'] == true)) {
      return RegisterLoginRequired(message: text(d['message']));
    }
    if (!tokens.hasAccess) {
      return RegisterPending(
        requestId: str(d['request_id']),
        status: str(d['status'], 'pending'),
        role: str(d['role']),
        message: text(d['message']),
      );
    }
    return RegisterSignedIn(tokens);
  }
}

final class RegisterSignedIn extends RegisterVerifyResult {
  const RegisterSignedIn(this.tokens);
  final AuthTokens tokens;
}

/// Hisob yaratildi, roli 2FA talab qiladi: login sahifasi orqali kiriladi.
final class RegisterLoginRequired extends RegisterVerifyResult {
  const RegisterLoginRequired({required this.message});
  final String message;
}

/// Eski (tokensiz) javob: ariza ko'rib chiqilmoqda.
final class RegisterPending extends RegisterVerifyResult {
  const RegisterPending({required this.requestId, required this.status, required this.role, required this.message});
  final String requestId;
  final String status;
  final String role;

  /// Server matni (o'zbekcha; mashina kodi bo'lsa '').
  final String message;
}
