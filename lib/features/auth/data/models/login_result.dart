import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/auth_tokens.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/two_factor_challenge.dart';

/// `POST /auth/login` natijasi: tokenlar yoki 2FA challenge.
///
/// Web manbasi: `apiLogin` (`law/lib/services/backend.ts`).
sealed class LoginResult {
  const LoginResult();

  /// 200 javobi: token bo'lmasa va `two_factor_required: true` bo'lsa —
  /// challenge, aks holda tokenlar. (428 javobini repository o'zi
  /// challenge'ga aylantiradi.)
  factory LoginResult.fromJson(Map<String, dynamic> body) {
    final tokens = AuthTokens.fromJson(body);
    if (!tokens.hasAccess && boolOf(body['two_factor_required'])) {
      return LoginChallenged(TwoFactorChallenge.fromJson(body));
    }
    return LoginSignedIn(tokens);
  }
}

final class LoginSignedIn extends LoginResult {
  const LoginSignedIn(this.tokens);
  final AuthTokens tokens;
}

final class LoginChallenged extends LoginResult {
  const LoginChallenged(this.challenge);
  final TwoFactorChallenge challenge;
}
