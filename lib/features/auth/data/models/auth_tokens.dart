import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Muvaffaqiyatli kirish javobi: tokenlar va foydalanuvchi (`user` ichida
/// yoki top-level'da). Tokenlar faqat `SessionController.signIn` ga beriladi
/// va hech qachon log qilinmaydi.
///
/// Web manbasi: `normAuth` (`law/lib/services/backend.ts`).
class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken, required this.user});

  final String accessToken;

  /// Bo'sh bo'lishi mumkin (backend bermasa).
  final String refreshToken;

  /// `/auth/me` o'qib bo'lmasa ishlatiladigan foydalanuvchi ma'lumoti
  /// (tokenlar olib tashlangan).
  final Map<String, dynamic> user;

  bool get hasAccess => accessToken.isNotEmpty;

  static const _secretKeys = {'access_token', 'token', 'refresh_token', 'refreshToken', 'token_type'};

  factory AuthTokens.fromJson(Map<String, dynamic> j) => AuthTokens(
        accessToken: str(pick(j, const ['access_token', 'token'])).trim(),
        refreshToken: str(pick(j, const ['refresh_token', 'refreshToken'])).trim(),
        user: j['user'] is Map
            ? dict(j['user'])
            : {
                for (final e in j.entries)
                  if (!_secretKeys.contains(e.key)) e.key: e.value,
              },
      );

  @override
  String toString() => 'AuthTokens(hasAccess: $hasAccess)';
}
