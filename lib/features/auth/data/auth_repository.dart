import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_api.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/auth_tokens.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/login_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_request.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_verify_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/reset_code_check.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/two_factor_challenge.dart';

/// Javobda token yo'q (kutilmagan javob).
class MissingTokenException implements Exception {
  const MissingTokenException();

  @override
  String toString() => 'MissingTokenException';
}

/// Auth so'rovlari: JSON → model. Xatolar `ApiError` sifatida chiqadi.
class AuthRepository {
  const AuthRepository(this._api);

  final AuthApi _api;

  Future<LoginResult> login({required String phone, required String password}) async {
    try {
      return LoginResult.fromJson(dict(await _api.login(phone: phone, password: password)));
    } on ApiError catch (e) {
      // 428: challenge `detail` ichida (yoki top-level'da).
      if (e.isTwoFactorRequired) return LoginChallenged(TwoFactorChallenge.fromJson(e.data));
      rethrow;
    }
  }

  Future<AuthTokens> loginTwoFactor({required String verificationId, required String code}) async {
    final tokens = AuthTokens.fromJson(dict(await _api.loginTwoFactor(verificationId: verificationId, code: code)));
    if (!tokens.hasAccess) throw const MissingTokenException();
    return tokens;
  }

  Future<OtpChallenge> registerStart(RegisterRequest request) async =>
      OtpChallenge.fromJson(dict(await _api.registerStart(request.toJson())));

  Future<RegisterVerifyResult> registerVerify({required String verificationId, required String code}) async {
    try {
      return RegisterVerifyResult.fromJson(dict(await _api.registerVerify(verificationId: verificationId, code: code)));
    } on ApiError catch (e) {
      // 428: hisob yaratildi, roli 2FA bilan kirishni talab qiladi.
      if (e.isTwoFactorRequired) return RegisterLoginRequired(message: e.serverText);
      rethrow;
    }
  }

  /// Kod so'raydi. null — eski backendning "raqam topilmadi" 404 javobi:
  /// ekran xuddi kod yuborilgandek ko'rinadi (hisob borligi oshkor qilinmaydi).
  Future<OtpChallenge?> forgotPassword({required String phone}) async {
    try {
      return OtpChallenge.fromJson(dict(await _api.forgotPassword(phone: phone)));
    } on ApiError catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }

  /// Kodni tekshiradi, lekin ishlatmaydi (`POST /auth/password/verify`).
  /// Noto'g'ri yoki eskirgan kod — avvalgidek [ApiError].
  Future<ResetCodeCheck> verifyResetCode({required String verificationId, required String code}) async =>
      ResetCodeCheck.fromJson(dict(await _api.verifyResetCode(verificationId: verificationId, code: code)));

  /// Yangi parolni saqlaydi: [resetToken] bo'lsa u bilan, bo'lmasa kod bilan
  /// (eski shakl). Javobda tokenlar bo'lsa — ular (darhol kiriladi), bo'lmasa
  /// null: ilova yangi parol bilan o'zi kiradi.
  Future<AuthTokens?> resetPassword({
    required String verificationId,
    required String code,
    required String password,
    String? resetToken,
  }) async {
    final body = await _api.resetPassword(
      verificationId: verificationId,
      code: code,
      password: password,
      resetToken: resetToken,
    );
    final tokens = body is Map ? AuthTokens.fromJson(dict(body)) : null;
    return tokens != null && tokens.hasAccess ? tokens : null;
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(authApiProvider)));
