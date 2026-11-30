import 'dart:async';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/auth_tokens.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/login_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_request.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_verify_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/reset_code_check.dart';

/// Sessiya: `signIn` chaqiruvlarini yozib oladi (tarmoqsiz).
class FakeSession extends SessionController {
  FakeSession([this.initial = const SessionState(status: AuthStatus.signedOut)]);

  final SessionState initial;
  final signIns = <String>[];
  Object? signInError;

  @override
  SessionState build() => initial;

  @override
  Future<void> signIn({required String accessToken, String? refreshToken, Map<String, dynamic>? user}) async {
    signIns.add(accessToken);
    if (signInError != null) throw signInError!;
    state = SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson(user ?? const {'id': 'u'}));
  }

  void set(SessionState s) => state = s;
}

/// Auth repository: navbatdagi javoblarni qaytaradi (`ApiError` bo'lsa tashlaydi).
class FakeAuthRepository implements AuthRepository {
  final logins = <Object>[];
  final twoFactor = <Object>[];
  final starts = <Object>[];
  final verifies = <Object>[];
  final forgots = <Object?>[];
  final resets = <Object?>[];
  final calls = <String>[];

  /// `password/verify` javoblari (ResetCodeCheck yoki ApiError). Bo'sh —
  /// eski backend (404, yo'l yo'q): kod yangi parol bilan birga tekshiriladi.
  final codeChecks = <Object>[];

  /// `password/verify` chaqiruvlari (`calls` ga qo'shilmaydi — eski oqim testlari o'zgarmasin).
  final codeCheckCalls = <String>[];

  /// `password/reset` ga yuborilgan ruxsatlar (null — kod bilan).
  final resetTokens = <String?>[];

  /// `register/start` ga yuborilgan rollar (`client`, `yurist`, `advokat`).
  final startRoles = <String>[];

  /// Berilsa — `register/start` javobi shu tugaguncha kutadi (so'rov
  /// ketayotgan paytni tekshirish uchun).
  Completer<void>? startGate;

  T _next<T>(List<Object?> queue) {
    final v = queue.removeAt(0);
    if (v is ApiError) throw v;
    return v as T;
  }

  @override
  Future<LoginResult> login({required String phone, required String password}) async {
    calls.add('login $phone $password');
    return _next<LoginResult>(logins);
  }

  @override
  Future<AuthTokens> loginTwoFactor({required String verificationId, required String code}) async {
    calls.add('2fa $verificationId $code');
    return _next<AuthTokens>(twoFactor);
  }

  @override
  Future<OtpChallenge> registerStart(RegisterRequest request) async {
    calls.add('start ${request.phone} ${request.channel.wire}');
    startRoles.add(request.role.wire);
    final gate = startGate;
    if (gate != null) await gate.future;
    return _next<OtpChallenge>(starts);
  }

  @override
  Future<RegisterVerifyResult> registerVerify({required String verificationId, required String code}) async {
    calls.add('verify $verificationId $code');
    return _next<RegisterVerifyResult>(verifies);
  }

  @override
  Future<OtpChallenge?> forgotPassword({required String phone}) async {
    calls.add('forgot $phone');
    return _next<OtpChallenge?>(forgots);
  }

  @override
  Future<ResetCodeCheck> verifyResetCode({required String verificationId, required String code}) async {
    codeCheckCalls.add('check $verificationId $code');
    if (codeChecks.isEmpty) throw ApiError(404);
    return _next<ResetCodeCheck>(codeChecks);
  }

  @override
  Future<AuthTokens?> resetPassword({
    required String verificationId,
    required String code,
    required String password,
    String? resetToken,
  }) async {
    calls.add('reset $verificationId $code');
    resetTokens.add(resetToken);
    final v = _next<Object?>(resets);
    return v is AuthTokens ? v : null;
  }
}

AuthTokens tokens([String access = 'acc']) => AuthTokens.fromJson({
  'access_token': access,
  'refresh_token': 'ref',
  'user': {'id': 'u1', 'role': 'client'},
});

OtpChallenge challenge(String id, {String method = 'sms'}) =>
    OtpChallenge.fromJson({'verification_id': id, 'phone': '+998901234567', 'delivery_method': method});
