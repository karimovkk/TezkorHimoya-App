import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/utils/validators.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/auth_tokens.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/otp_clock.dart';

/// Parolni tiklash oqimi holati (telefon → kod → yangi parol).
class PasswordResetState {
  const PasswordResetState({
    this.busy = false,
    this.resending = false,
    this.phone = '',
    this.verificationId,
    this.clock = const OtpClock(),
    this.done = false,
    this.codeVerified = false,
    this.resetToken,
    this.resetTokenExpiresAt,
  });

  final bool busy;
  final bool resending;

  /// Kod so'ralgan telefon (E.164). Ekranda yashirilgan holda.
  final String phone;

  /// null — kod hali so'ralmagan; '' — eski backend "raqam topilmadi" dedi,
  /// lekin ekran xuddi kod yuborilgandek ishlaydi (hisob borligi oshkor qilinmaydi).
  final String? verificationId;
  final OtpClock clock;

  /// Parol yangilandi.
  final bool done;

  /// Kod 2-qadamda qabul qilindi: `POST /auth/password/verify` ruxsat berdi
  /// ([resetToken]) yoki eski backendda bu yo'l yo'q (kod yangi parol bilan
  /// birga tekshiriladi). Kod o'zgarsa — tashlanadi.
  final bool codeVerified;

  /// `reset_token` (10 daqiqa). Faqat xotirada, log qilinmaydi.
  final String? resetToken;
  final DateTime? resetTokenExpiresAt;

  bool get requested => verificationId != null;

  /// [now] da ishlatsa bo'ladigan ruxsat (null — yo'q yoki muddati o'tgan).
  String? tokenAt(DateTime now) {
    final t = resetToken;
    if (t == null || t.isEmpty) return null;
    final until = resetTokenExpiresAt;
    return until == null || now.isBefore(until) ? t : null;
  }

  PasswordResetState copyWith({
    bool? busy,
    bool? resending,
    String? phone,
    OtpClock? clock,
    bool clearVerification = false,
  }) => PasswordResetState(
    busy: busy ?? this.busy,
    resending: resending ?? this.resending,
    phone: phone ?? this.phone,
    verificationId: verificationId,
    clock: clock ?? this.clock,
    done: done,
    codeVerified: !clearVerification && codeVerified,
    resetToken: clearVerification ? null : resetToken,
    resetTokenExpiresAt: clearVerification ? null : resetTokenExpiresAt,
  );

  PasswordResetState _verified({String? token, DateTime? until}) => PasswordResetState(
    phone: phone,
    verificationId: verificationId,
    clock: clock,
    codeVerified: true,
    resetToken: token,
    resetTokenExpiresAt: until,
  );

  @override
  String toString() => 'PasswordResetState(requested: $requested, codeVerified: $codeVerified, done: $done)';
}

/// Parolni tiklash. Ikkala ekran yopilganda holat tashlanadi.
final passwordResetControllerProvider = NotifierProvider.autoDispose<PasswordResetController, PasswordResetState>(
  PasswordResetController.new,
);

/// `POST /auth/password/forgot {phone}` → kod qadamida `POST
/// /auth/password/verify {verification_id, code}` (2026-11-23: kod ishlatilmaydi,
/// `reset_token` qaytadi; noto'g'ri kod shu qadamda qoladi) → `POST
/// /auth/password/reset {verification_id, reset_token, password}`. Eski backendda
/// verify yo'li bo'lmasa (404/405) — avvalgidek `{verification_id, code,
/// password}`. Ma'lum va noma'lum raqamlar uchun ko'rinish bir xil.
///
/// Web manbasi: `law/components/portal/ResetPasswordForm.tsx`.
class PasswordResetController extends Notifier<PasswordResetState> {
  static const _fallbackWaitSec = 60;

  /// `reset_token` muddati (javobda `expires_at` bo'lmasa): 10 daqiqa.
  static const resetTokenTtl = Duration(minutes: 10);

  /// `password/reset` javobidagi tokenlar (backend bersa). Sessiya
  /// [completeSignIn] da ochiladi — ekran avval yakun animatsiyasini ko'rsatadi.
  AuthTokens? _tokens;

  @override
  PasswordResetState build() {
    ref.onDispose(() => _tokens = null);
    return const PasswordResetState();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// "Kod olish". null — kod so'raldi, kod ekrani ochiladi.
  Future<AuthFeedback?> requestCode(String phone) async {
    final e164 = normUzPhone(phone);
    if (state.busy) return null;
    // Qayta yuborish kutishi shu raqam uchun.
    if (e164 == state.phone && state.clock.resendIn(DateTime.now()) > 0) return null;
    state = state.copyWith(busy: true);
    final feedback = await _issue(e164);
    if (ref.mounted && state.busy) state = state.copyWith(busy: false);
    return feedback;
  }

  /// "Kodni qayta yuborish" = `password/forgot` yana.
  Future<AuthFeedback?> resend() async {
    if (!state.requested || state.busy || state.resending || state.clock.resendIn(DateTime.now()) > 0) return null;
    state = state.copyWith(resending: true);
    final feedback = await _issue(state.phone);
    if (!ref.mounted) return null;
    if (state.resending) state = state.copyWith(resending: false);
    return feedback ?? const AuthFeedback(AuthFeedbackKind.resent);
  }

  /// 2-qadam: kodni tekshiradi (`POST /auth/password/verify`, kod ishlatilmaydi).
  /// null va [PasswordResetState.codeVerified] — yangi parol qadamiga o'tiladi;
  /// noto'g'ri, eskirgan yoki bloklangan kod — kod qadamida xato bilan qoladi.
  /// Eski backendda yo'l yo'q (404/405/501) — kod yangi parol bilan birga
  /// tekshiriladi (avvalgidek).
  Future<AuthFeedback?> verifyCode(String code) async {
    final id = state.verificationId;
    final now = DateTime.now();
    if (id == null || state.busy || state.resending) return null;
    if (state.clock.blockedIn(now) > 0 || state.clock.isExpired(now) || !Validators.isOtpCode(code)) return null;
    // Orqaga qaytib, kodni o'zgartirmay yana "Davom etish": ruxsat hali amal qiladi.
    if (state.codeVerified && (state.resetToken == null || state.tokenAt(now) != null)) return null;
    state = state.copyWith(busy: true, clearVerification: true);
    try {
      // Bo'sh ID (noma'lum raqam) bilan ham yuboriladi: ikkala holat bir xil
      // "noto'g'ri kod" bilan tugaydi.
      final check = await _repo.verifyResetCode(verificationId: id, code: code.trim());
      if (!ref.mounted) return null;
      if (!check.usable) {
        state = state.copyWith(busy: false);
        return const AuthFeedback(AuthFeedbackKind.wrongCode, clearCode: true);
      }
      state = state._verified(token: check.resetToken, until: check.expiresAt ?? DateTime.now().add(resetTokenTtl));
      return null;
    } on ApiError catch (e) {
      if (!ref.mounted) return null;
      if (e.isRouteMissing) {
        state = state._verified();
        return null;
      }
      return _codeFailed(e);
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(busy: false);
      return AuthFeedback(AuthFeedbackKind.other, error: e);
    }
  }

  /// Kod o'zgardi — oldingi tekshiruv (ruxsat) endi unga tegishli emas.
  void codeChanged() {
    if (state.codeVerified || state.resetToken != null) state = state.copyWith(clearVerification: true);
  }

  /// Yangi parolni saqlaydi. null — tayyor ([PasswordResetState.done]).
  /// Ruxsat ([PasswordResetState.resetToken]) bo'lsa — u bilan (kod muddati o'tgan
  /// bo'lsa ham, ruxsat 10 daqiqa amal qiladi), bo'lmasa kod bilan.
  Future<AuthFeedback?> reset({required String code, required String password}) async {
    final id = state.verificationId;
    final now = DateTime.now();
    if (id == null || state.busy || state.resending) return null;
    final token = state.tokenAt(now);
    if (token == null) {
      if (state.clock.blockedIn(now) > 0 || state.clock.isExpired(now)) return null;
      if (!Validators.isOtpCode(code)) return null;
    }
    if (password.length < 8) return null;
    state = state.copyWith(busy: true);
    try {
      // Bo'sh ID (noma'lum raqam) bilan ham yuboriladi: ikkala holat bir xil yo'ldan o'tib,
      // bir xil "noto'g'ri kod" bilan tugaydi.
      final tokens = await _repo.resetPassword(
        verificationId: id,
        code: code.trim(),
        password: password,
        resetToken: token,
      );
      if (!ref.mounted) return null;
      _tokens = tokens;
      // ID va ruxsat bir martalik: tashlanadi.
      state = PasswordResetState(phone: state.phone, done: true);
      return null;
    } on ApiError catch (e) {
      if (!ref.mounted) return null;
      return _resetFailed(e);
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(busy: false);
      return AuthFeedback(AuthFeedbackKind.resetFailed, error: e);
    }
  }

  /// Parol yangilangach: javobda tokenlar bo'lgan bo'lsa, sessiya ochiladi
  /// (true). false — token yo'q yoki sessiyani ochib bo'lmadi: ekran yangi
  /// parol bilan oddiy kirishni bajaradi.
  Future<bool> completeSignIn() async {
    final t = _tokens;
    _tokens = null;
    if (t == null || !state.done) return false;
    try {
      await ref
          .read(sessionProvider.notifier)
          .signIn(accessToken: t.accessToken, refreshToken: t.refreshToken, user: t.user);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<AuthFeedback?> _issue(String phone) async {
    try {
      final c = await _repo.forgotPassword(phone: phone);
      if (!ref.mounted) return null;
      final now = DateTime.now();
      state = PasswordResetState(
        phone: phone,
        // Eski 404 ("raqam topilmadi") xuddi yuborilgandek: 2 daqiqalik taymer.
        verificationId: c?.verificationId ?? '',
        clock: c == null
            ? OtpClock.issued(expiresAt: now.add(const Duration(minutes: 2)), resendWaitSec: 0, now: now)
            : OtpClock.forChallenge(c, now: now),
      );
      return null;
    } on ApiError catch (e) {
      if (!ref.mounted) return null;
      if (e.isRateLimited) {
        final now = DateTime.now();
        final wait = e.retryAfterSec(_fallbackWaitSec);
        // Boshqa raqam: oldingi raqamning kodi (ID va muddati) unga o'tmaydi —
        // aks holda "kod bor" deb oldingi raqamning ID'si yuborilardi.
        state = phone == state.phone
            ? state.copyWith(clock: state.clock.cooldown(wait, now))
            : PasswordResetState(
                busy: state.busy,
                resending: state.resending,
                phone: phone,
                clock: const OtpClock().cooldown(wait, now),
              );
        return AuthFeedback(AuthFeedbackKind.rateLimited, error: e, serverText: e.serverText);
      }
      if (e.unreachable) return AuthFeedback(AuthFeedbackKind.offline, error: e);
      return AuthFeedback(AuthFeedbackKind.resetFailed, error: e);
    } catch (e) {
      return AuthFeedback(AuthFeedbackKind.resetFailed, error: e);
    }
  }

  /// Kod tekshiruvi xatosi: kod qadamida qoladi.
  AuthFeedback _codeFailed(ApiError e) {
    final now = DateTime.now();
    if (e.isRateLimited) {
      state = state.copyWith(busy: false, clock: state.clock.block(e.retryAfterSec(_fallbackWaitSec), now));
      return AuthFeedback(AuthFeedbackKind.rateLimited, error: e, serverText: e.serverText, clearCode: true);
    }
    if (e.isOtpExpired) {
      state = state.copyWith(busy: false, clock: state.clock.expire(now));
      return AuthFeedback(AuthFeedbackKind.codeExpired, error: e, clearCode: true);
    }
    state = state.copyWith(busy: false);
    if (e.unreachable) return AuthFeedback(AuthFeedbackKind.offline, error: e);
    if (e.status >= 400 && e.status < 500) return AuthFeedback(AuthFeedbackKind.wrongCode, error: e, clearCode: true);
    return AuthFeedback(AuthFeedbackKind.serverError, error: e);
  }

  AuthFeedback _resetFailed(ApiError e) {
    final now = DateTime.now();
    // Server kodni yoki ruxsatni rad etdi: ruxsat endi ishlatilmaydi, kod qayta
    // tekshiriladi (parol qoidasi xatosi va tarmoq xatosida ruxsat qoladi).
    final passwordRule = e.isValidation && e.fieldErrors.containsKey('password');
    if (e.status >= 400 && e.status < 500 && !passwordRule) state = state.copyWith(clearVerification: true);
    if (e.isRateLimited) {
      state = state.copyWith(busy: false, clock: state.clock.block(e.retryAfterSec(_fallbackWaitSec), now));
      return AuthFeedback(AuthFeedbackKind.rateLimited, error: e, serverText: e.serverText, clearCode: true);
    }
    if (e.isOtpExpired) {
      state = state.copyWith(busy: false, clock: state.clock.expire(now));
      return AuthFeedback(AuthFeedbackKind.codeExpired, error: e, clearCode: true);
    }
    state = state.copyWith(busy: false);
    // Yangi parol qoidaga mos emas (422 `password` maydoni).
    if (e.isValidation && e.fieldErrors.containsKey('password')) {
      return AuthFeedback(AuthFeedbackKind.validation, error: e);
    }
    if (e.status >= 400 && e.status < 500) return AuthFeedback(AuthFeedbackKind.wrongCode, error: e, clearCode: true);
    if (e.unreachable) return AuthFeedback(AuthFeedbackKind.offline, error: e);
    return AuthFeedback(AuthFeedbackKind.resetFailed, error: e);
  }
}
