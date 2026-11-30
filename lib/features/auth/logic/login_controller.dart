import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/utils/validators.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/auth_tokens.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/login_result.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/two_factor_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/otp_clock.dart';

/// Kirish oqimi holati: telefon + parol, kerak bo'lsa 2FA kodi.
class LoginState {
  const LoginState({
    this.busy = false,
    this.resending = false,
    this.signingIn = false,
    this.lockUntil,
    this.wrongRun = 0,
    this.phone = '',
    this.challenge,
    this.clock = const OtpClock(),
    this.totpExpired = false,
  });

  /// Kirish yoki kod tekshiruvi davom etmoqda.
  final bool busy;

  /// 2FA kodi qayta so'ralmoqda.
  final bool resending;

  /// Tokenlar olindi, sessiya ochilmoqda.
  final bool signingIn;

  /// Shu vaqtgacha "Davom etish" bosilmaydi (429 yoki ketma-ket noto'g'ri parol).
  final DateTime? lockUntil;

  /// Ketma-ket noto'g'ri parollar soni.
  final int wrongRun;

  /// Kirilayotgan telefon (E.164). Ekranda faqat yashirilgan holda.
  final String phone;

  /// Joriy 2FA challenge'i (URL'da emas, faqat shu yerda).
  final TwoFactorChallenge? challenge;
  final OtpClock clock;

  /// Authenticator challenge'i tugadi: faqat qaytadan kirish mumkin.
  final bool totpExpired;

  int lockLeft(DateTime now) {
    final at = lockUntil;
    if (at == null) return 0;
    final s = (at.difference(now).inMilliseconds / 1000).ceil();
    return s < 0 ? 0 : s;
  }

  LoginState copyWith({
    bool? busy,
    bool? resending,
    bool? signingIn,
    DateTime? lockUntil,
    int? wrongRun,
    String? phone,
    TwoFactorChallenge? challenge,
    bool clearChallenge = false,
    OtpClock? clock,
    bool? totpExpired,
  }) =>
      LoginState(
        busy: busy ?? this.busy,
        resending: resending ?? this.resending,
        signingIn: signingIn ?? this.signingIn,
        lockUntil: lockUntil ?? this.lockUntil,
        wrongRun: wrongRun ?? this.wrongRun,
        phone: phone ?? this.phone,
        challenge: clearChallenge ? null : (challenge ?? this.challenge),
        clock: clock ?? this.clock,
        totpExpired: totpExpired ?? this.totpExpired,
      );
}

/// Orqaga qaytilgan, hali amal qilayotgan SMS/Telegram challenge'i: shu
/// telefon va parol bilan qayta "Davom etish" bosilsa, yangi kod so'ralmay
/// qayta ochiladi (60 soniyalik kutish va eski kod saqlanadi).
class _Parked {
  const _Parked({required this.challenge, required this.phone, required this.password, required this.clock});

  final TwoFactorChallenge challenge;
  final String phone;
  final String password;
  final OtpClock clock;
}

/// Kirish oqimi. Login va 2FA ekranlari ishlatadi; ikkalasi yopilganda holat
/// (parol bilan birga) tashlanadi.
final loginControllerProvider = NotifierProvider.autoDispose<LoginController, LoginState>(LoginController.new);

/// Kirish: `POST /auth/login`, kerak bo'lsa `POST /auth/login/2fa`, oxirida
/// `sessionProvider.notifier.signIn(...)`.
///
/// Web manbasi: `law/components/portal/LoginForm.tsx`.
class LoginController extends Notifier<LoginState> {
  /// Faqat shu oqim davomida xotirada: 2FA kodini qayta so'rash = shu telefon
  /// va parol bilan qayta kirish. Muvaffaqiyat yoki oqimdan chiqishda tashlanadi.
  String? _password;
  _Parked? _parked;

  static const _fallbackWaitSec = 60;

  @override
  LoginState build() {
    ref.onDispose(() {
      _password = null;
      _parked = null;
    });
    return const LoginState();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// "Davom etish". null — muvaffaqiyat: kirildi yoki 2FA challenge ochildi
  /// (`state.challenge`).
  Future<AuthFeedback?> submit({required String phone, required String password}) async {
    final now = DateTime.now();
    if (state.busy || state.signingIn || state.lockLeft(now) > 0) return null;
    final e164 = normUzPhone(phone);
    final parked = _parked;
    _parked = null;
    if (parked != null &&
        parked.phone == e164 &&
        parked.password == password &&
        parked.clock.expiresIn(now) > 0) {
      // O'sha challenge, qolgan muddat, kutish va blok bilan.
      _password = password;
      state = state.copyWith(challenge: parked.challenge, phone: e164, clock: parked.clock, totpExpired: false);
      return null;
    }
    state = state.copyWith(busy: true);
    try {
      final result = await _repo.login(phone: e164, password: password);
      if (!ref.mounted) return null;
      switch (result) {
        case LoginSignedIn(:final tokens):
          state = state.copyWith(wrongRun: 0);
          return await _signIn(tokens);
        case LoginChallenged(:final challenge):
          state = state.copyWith(busy: false, wrongRun: 0);
          return _openChallenge(challenge, e164, password);
      }
    } on ApiError catch (e) {
      if (!ref.mounted) return null;
      return _loginFailed(e);
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(busy: false);
      return AuthFeedback(AuthFeedbackKind.serverError, error: e);
    }
  }

  /// 2FA kodini tekshiradi. null — kod qabul qilindi (sessiya ochilmoqda).
  Future<AuthFeedback?> verifyCode(String code) async {
    final c = state.challenge;
    final now = DateTime.now();
    if (c == null || state.busy || state.resending || state.signingIn || state.totpExpired) return null;
    if (state.clock.blockedIn(now) > 0 || state.clock.isExpired(now) || !Validators.isOtpCode(code)) return null;
    state = state.copyWith(busy: true);
    final AuthTokens tokens;
    try {
      tokens = await _repo.loginTwoFactor(verificationId: c.verificationId, code: code.trim());
    } on ApiError catch (e) {
      if (!ref.mounted) return null;
      return _codeFailed(e, c);
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(busy: false);
      return AuthFeedback(AuthFeedbackKind.serverError, error: e);
    }
    if (!ref.mounted) return null;
    // Kod ishlatildi: parol va challenge endi kerak emas.
    _password = null;
    _parked = null;
    return _signIn(tokens);
  }

  /// 2FA kodini qayta so'rash = shu telefon va parol bilan qayta kirish.
  /// Yangi kod eskisini bekor qiladi. TOTP uchun qayta yuborish yo'q.
  Future<AuthFeedback?> resendCode() async {
    final c = state.challenge;
    final password = _password;
    final now = DateTime.now();
    if (c == null || c.isTotp || password == null) return null;
    if (state.busy || state.resending || state.signingIn || state.clock.resendIn(now) > 0) return null;
    state = state.copyWith(resending: true);
    try {
      final result = await _repo.login(phone: state.phone, password: password);
      if (!ref.mounted) return null;
      state = state.copyWith(resending: false);
      switch (result) {
        case LoginSignedIn(:final tokens):
          // 2FA shu orada o'chirilgan: to'g'ridan-to'g'ri kirildi.
          _password = null;
          return await _signIn(tokens);
        case LoginChallenged(:final challenge):
          return _openChallenge(challenge, state.phone, password) ?? const AuthFeedback(AuthFeedbackKind.resent);
      }
    } on ApiError catch (e) {
      if (!ref.mounted) return null;
      if (e.isRateLimited) {
        state = state.copyWith(
          resending: false,
          clock: state.clock.cooldown(e.retryAfterSec(_fallbackWaitSec), DateTime.now()),
        );
        return AuthFeedback(AuthFeedbackKind.rateLimited, error: e, serverText: e.serverText);
      }
      state = state.copyWith(resending: false);
      if (e.isProviderUnavailable) return AuthFeedback(AuthFeedbackKind.channelUnavailable, error: e);
      if (e.unreachable) return AuthFeedback(AuthFeedbackKind.offline, error: e);
      return AuthFeedback(AuthFeedbackKind.resendFailed, error: e);
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(resending: false);
      return AuthFeedback(AuthFeedbackKind.resendFailed, error: e);
    }
  }

  /// 2FA ekranidan chiqish. [park] — amal qilayotgan yuborilgan kod
  /// saqlanadi va shu ma'lumotlar bilan qayta kirilganda qayta ochiladi.
  void leaveChallenge({required bool park}) {
    final c = state.challenge;
    if (c == null || state.signingIn) return;
    final now = DateTime.now();
    final password = _password;
    _parked = park && !c.isTotp && password != null && state.clock.expiresIn(now) > 0
        ? _Parked(challenge: c, phone: state.phone, password: password, clock: state.clock)
        : null;
    _password = null;
    state = state.copyWith(clearChallenge: true, clock: const OtpClock(), totpExpired: false);
  }

  AuthFeedback? _openChallenge(TwoFactorChallenge c, String phone, String password) {
    if (c.verificationId.isEmpty) {
      // Kod bosqichi hech qachon tasdiqlanmaydi: login formasida server matni.
      _password = null;
      state = state.copyWith(clearChallenge: true, clock: const OtpClock(), totpExpired: false);
      return AuthFeedback(AuthFeedbackKind.noChallenge, serverText: c.message);
    }
    _password = password;
    state = state.copyWith(
      phone: phone,
      challenge: c,
      clock: OtpClock.forChallenge(c.otp, totp: c.isTotp),
      totpExpired: false,
    );
    return null;
  }

  Future<AuthFeedback?> _signIn(AuthTokens tokens) async {
    if (!tokens.hasAccess) {
      state = state.copyWith(busy: false);
      return const AuthFeedback(AuthFeedbackKind.serverError);
    }
    state = state.copyWith(busy: true, signingIn: true);
    final session = ref.read(sessionProvider.notifier);
    try {
      await session.signIn(accessToken: tokens.accessToken, refreshToken: tokens.refreshToken, user: tokens.user);
      return null;
    } catch (e) {
      if (!ref.mounted) return null;
      // Kod ishlatib bo'lingan: qaytadan kirish kerak.
      _password = null;
      state = state.copyWith(busy: false, signingIn: false, clearChallenge: true, clock: const OtpClock());
      return AuthFeedback(
        e is ApiError && e.unreachable ? AuthFeedbackKind.offline : AuthFeedbackKind.serverError,
        error: e,
      );
    }
  }

  AuthFeedback _loginFailed(ApiError e) {
    final now = DateTime.now();
    if (e.isRateLimited) {
      state = state.copyWith(
        busy: false,
        lockUntil: now.add(Duration(seconds: e.retryAfterSec(_fallbackWaitSec))),
      );
      return AuthFeedback(AuthFeedbackKind.rateLimited, error: e, serverText: e.serverText);
    }
    state = state.copyWith(busy: false);
    if (e.isProviderUnavailable) return AuthFeedback(AuthFeedbackKind.channelUnavailable, error: e);
    if (e.unreachable) return AuthFeedback(AuthFeedbackKind.offline, error: e);
    if (e.isServerError) return AuthFeedback(AuthFeedbackKind.serverError, error: e);
    if (e.isValidation) return AuthFeedback(AuthFeedbackKind.validation, error: e);
    if (e.isForbidden) return AuthFeedback(AuthFeedbackKind.other, error: e);
    // Noto'g'ri telefon/parol: 3-xatodan boshlab mahalliy pauza 5, 10, 20, 40, 60 s.
    final wrong = e.status == 400 || e.isUnauthorized || e.isNotFound;
    final run = wrong ? state.wrongRun + 1 : state.wrongRun;
    final pause = run >= 3 ? math.min(60, 5 << math.min(run - 3, 4)) : 0;
    state = state.copyWith(
      wrongRun: run,
      lockUntil: pause > 0 ? now.add(Duration(seconds: pause)) : null,
    );
    return AuthFeedback(AuthFeedbackKind.wrongCredentials, error: e);
  }

  AuthFeedback _codeFailed(ApiError e, TwoFactorChallenge c) {
    final now = DateTime.now();
    if (e.isRateLimited) {
      // 3 marta noto'g'ri → blok (~15 daqiqa): server aytgan vaqt sanaladi.
      state = state.copyWith(busy: false, clock: state.clock.block(e.retryAfterSec(_fallbackWaitSec), now));
      return AuthFeedback(AuthFeedbackKind.rateLimited, error: e, serverText: e.serverText, clearCode: true);
    }
    if (e.isOtpExpired && c.isTotp) {
      // Authenticator challenge'i o'lik: faqat qaytadan kirish.
      state = state.copyWith(busy: false, totpExpired: true);
      return AuthFeedback(AuthFeedbackKind.totpExpired, error: e, clearCode: true);
    }
    if (e.isOtpExpired) {
      state = state.copyWith(
        busy: false,
        challenge: TwoFactorChallenge(otp: c.otp.withoutId(), method: c.method, message: c.message),
        clock: state.clock.expire(now),
      );
      return AuthFeedback(AuthFeedbackKind.codeExpired, error: e, clearCode: true);
    }
    state = state.copyWith(busy: false);
    // Tarmoq yoki server xatosi: kod tekshirilmadi, saqlanadi.
    if (e.unreachable || e.isProviderUnavailable) return AuthFeedback(AuthFeedbackKind.offline, error: e);
    if (e.isServerError) return AuthFeedback(AuthFeedbackKind.serverError, error: e);
    return AuthFeedback(AuthFeedbackKind.wrongCode, error: e, clearCode: true);
  }
}
