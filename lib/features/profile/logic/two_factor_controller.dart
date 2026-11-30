import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart' show otpExpiry, otpResendAt;

import 'package:tezkor_himoya_app/features/profile/data/models/totp_setup.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';
import 'package:tezkor_himoya_app/features/profile/logic/code_issue.dart';
import 'package:tezkor_himoya_app/features/profile/logic/flow_result.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_status.dart';

enum TwoFactorStage {
  /// Holat va tugmalar.
  idle,

  /// Bir martalik kod kiritilmoqda (OTP kanali orqali yuborilgan).
  code,

  /// Authenticator ilovasini ulash.
  totp,
}

/// 2FA sozlamasi holati. Kod va TOTP kaliti saqlanmaydi, log qilinmaydi.
class TwoFactorState {
  const TwoFactorState({
    this.stage = TwoFactorStage.idle,
    this.verificationId = '',
    this.totp,
    this.expiresAt,
    this.resendAt,
    this.blockedUntil,
    this.busy = false,
    this.resending = false,
    this.codeIssue,
  });

  final TwoFactorStage stage;
  final String verificationId;
  final TotpSetup? totp;
  final DateTime? expiresAt;
  final DateTime? resendAt;
  final DateTime? blockedUntil;

  /// Boshlash / tasdiqlash / o'chirish davom etmoqda.
  final bool busy;
  final bool resending;

  /// Kod maydoni ostidagi xato.
  final CodeIssue? codeIssue;

  bool expiredAt(DateTime now) => expiresAt != null && !expiresAt!.isAfter(now);
  bool blockedAt(DateTime now) => blockedUntil != null && blockedUntil!.isAfter(now);
  bool resendWaitAt(DateTime now) => resendAt != null && resendAt!.isAfter(now);

  static const _keep = Object();

  TwoFactorState copyWith({
    Object? expiresAt = _keep,
    Object? resendAt = _keep,
    Object? blockedUntil = _keep,
    Object? codeIssue = _keep,
    bool? busy,
    bool? resending,
    String? verificationId,
  }) =>
      TwoFactorState(
        stage: stage,
        verificationId: verificationId ?? this.verificationId,
        totp: totp,
        expiresAt: identical(expiresAt, _keep) ? this.expiresAt : expiresAt as DateTime?,
        resendAt: identical(resendAt, _keep) ? this.resendAt : resendAt as DateTime?,
        blockedUntil: identical(blockedUntil, _keep) ? this.blockedUntil : blockedUntil as DateTime?,
        busy: busy ?? this.busy,
        resending: resending ?? this.resending,
        codeIssue: identical(codeIssue, _keep) ? this.codeIssue : codeIssue as CodeIssue?,
      );
}

/// 2FA boshqaruvi (web `TwoFactorCard`): bir martalik kod
/// (`/auth/2fa/start` → `/auth/2fa/verify`) yoki Authenticator
/// (`/auth/2fa/totp/setup` → `/auth/2fa/totp/enable {setup_id, code}`),
/// o'chirish `DELETE /auth/2fa`. Holat `/auth/me` dan olinadi
/// ([twoFactorStatusProvider]); har o'zgarish darhol lokal yoziladi va
/// `/auth/me` qayta o'qiladi.
final twoFactorProvider = NotifierProvider.autoDispose<TwoFactorController, TwoFactorState>(TwoFactorController.new);

class TwoFactorController extends Notifier<TwoFactorState> {
  static final _sixDigits = RegExp(r'^\d{6}$');

  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  @override
  TwoFactorState build() => const TwoFactorState();

  /// Holatga qaytish (kod, ID va TOTP kaliti tashlanadi).
  void reset() {
    state = const TwoFactorState();
  }

  void clearCodeIssue() {
    if (state.codeIssue != null) state = state.copyWith(codeIssue: null);
  }

  /// Bir martalik kod bilan yoqish: kod foydalanuvchining OTP kanaliga yuboriladi.
  Future<FlowResult> startCode() async {
    if (state.busy || state.resendWaitAt(DateTime.now())) return const FlowQuiet();
    state = state.copyWith(busy: true, codeIssue: null);
    try {
      final c = await _repo.start2fa();
      if (!ref.mounted) return const FlowQuiet();
      if (c.verificationId.isEmpty) {
        state = state.copyWith(busy: false);
        return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
      }
      state = TwoFactorState(
        stage: TwoFactorStage.code,
        verificationId: c.verificationId,
        expiresAt: otpExpiry(serverExpiresAt: c.serverExpiresAt, expiresInSec: c.expiresInSec),
        resendAt: otpResendAt(resendAfterSec: c.resendAfterSec, resendAvailableAt: c.resendAvailableAt),
      );
      return const FlowDone();
    } on ApiError catch (e) {
      if (!ref.mounted) return const FlowQuiet();
      state = state.copyWith(busy: false, resendAt: e.isRateLimited ? _after(e) : state.resendAt);
      return FlowToast(_sendIssue(e, CodeIssueKind.startFailed));
    } catch (_) {
      if (ref.mounted) state = state.copyWith(busy: false);
      return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
    }
  }

  /// Qayta yuborish = `/auth/2fa/start` ni qayta chaqirish (eng yangi ID olinadi).
  Future<FlowResult> resendCode() async {
    final now = DateTime.now();
    if (state.busy || state.resending || state.resendWaitAt(now)) return const FlowQuiet();
    state = state.copyWith(resending: true, codeIssue: null);
    try {
      final c = await _repo.start2fa();
      if (!ref.mounted) return const FlowQuiet();
      if (c.verificationId.isEmpty) {
        state = state.copyWith(resending: false);
        return const FlowToast(CodeIssue(CodeIssueKind.resendFailed));
      }
      state = state.copyWith(
        resending: false,
        verificationId: c.verificationId,
        expiresAt: otpExpiry(serverExpiresAt: c.serverExpiresAt, expiresInSec: c.expiresInSec),
        resendAt: otpResendAt(resendAfterSec: c.resendAfterSec, resendAvailableAt: c.resendAvailableAt),
        blockedUntil: null,
      );
      return const FlowDone();
    } on ApiError catch (e) {
      if (!ref.mounted) return const FlowQuiet();
      state = state.copyWith(resending: false, resendAt: e.isRateLimited ? _after(e) : state.resendAt);
      return FlowToast(_sendIssue(e, CodeIssueKind.resendFailed));
    } catch (_) {
      if (ref.mounted) state = state.copyWith(resending: false);
      return const FlowToast(CodeIssue(CodeIssueKind.resendFailed));
    }
  }

  /// Bir martalik kodni tasdiqlaydi. [FlowDone] — 2FA yoqildi.
  Future<FlowResult> verifyCode(String code) async {
    final s = state;
    final now = DateTime.now();
    if (s.stage != TwoFactorStage.code || s.busy || s.resending) return const FlowQuiet();
    if (!_sixDigits.hasMatch(code) || s.expiredAt(now) || s.blockedAt(now)) return const FlowQuiet();
    final session = ref.read(sessionProvider.notifier);
    final patch = ref.read(twoFactorPatchProvider.notifier);
    state = s.copyWith(busy: true, codeIssue: null);
    try {
      await _repo.verify2fa(s.verificationId, code);
      // Backend usulni o'zi yozadi (bot ulangan bo'lsa telegram, bo'lmasa sms).
      _finish(session, patch, enabled: true, method: 'otp');
      return const FlowDone();
    } on ApiError catch (e) {
      if (!ref.mounted) return const FlowQuiet();
      final at = DateTime.now();
      if (e.isRateLimited) {
        state = state.copyWith(
          busy: false,
          blockedUntil: at.add(Duration(seconds: e.retryAfterSec(60))),
          codeIssue: CodeIssue(CodeIssueKind.rateLimited, error: e),
        );
        return const FlowQuiet();
      }
      if (e.isOtpExpired) {
        state = state.copyWith(busy: false, expiresAt: at);
        return const FlowQuiet();
      }
      // Tarmoq yoki server xatosi — bu noto'g'ri kod emas.
      if (isOfflineError(e)) {
        state = state.copyWith(busy: false);
        return const FlowToast(CodeIssue(CodeIssueKind.offline));
      }
      if (e.status >= 500) {
        state = state.copyWith(busy: false);
        return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
      }
      state = state.copyWith(busy: false, codeIssue: const CodeIssue(CodeIssueKind.verifyFailed));
      return const FlowQuiet();
    } catch (_) {
      if (ref.mounted) state = state.copyWith(busy: false);
      return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
    }
  }

  /// Authenticator ilovasini ulashni boshlaydi.
  Future<FlowResult> startTotp() async {
    if (state.busy) return const FlowQuiet();
    state = state.copyWith(busy: true, codeIssue: null);
    try {
      final setup = await _repo.setupTotp();
      if (!ref.mounted) return const FlowQuiet();
      if (!setup.usable) {
        state = state.copyWith(busy: false);
        return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
      }
      state = TwoFactorState(stage: TwoFactorStage.totp, totp: setup);
      return const FlowDone();
    } on ApiError catch (e) {
      if (!ref.mounted) return const FlowQuiet();
      state = state.copyWith(busy: false);
      return FlowToast(
        e.isRateLimited ? CodeIssue(CodeIssueKind.rateLimited, error: e) : const CodeIssue(CodeIssueKind.startFailed),
      );
    } catch (_) {
      if (ref.mounted) state = state.copyWith(busy: false);
      return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
    }
  }

  /// Ilovadagi 6 xonali kod bilan TOTP ni yoqadi. [FlowDone] — 2FA yoqildi.
  Future<FlowResult> verifyTotp(String code) async {
    final s = state;
    final setup = s.totp;
    if (s.stage != TwoFactorStage.totp || setup == null || s.busy || !_sixDigits.hasMatch(code)) {
      return const FlowQuiet();
    }
    final session = ref.read(sessionProvider.notifier);
    final patch = ref.read(twoFactorPatchProvider.notifier);
    state = s.copyWith(busy: true, codeIssue: null);
    try {
      await _repo.enableTotp(setup.setupId, code);
      _finish(session, patch, enabled: true, method: 'totp');
      return const FlowDone();
    } on ApiError catch (e) {
      if (!ref.mounted) return const FlowQuiet();
      if (e.isRateLimited) {
        state = state.copyWith(busy: false, codeIssue: CodeIssue(CodeIssueKind.rateLimited, error: e));
        return const FlowQuiet();
      }
      if (isOfflineError(e)) {
        state = state.copyWith(busy: false);
        return const FlowToast(CodeIssue(CodeIssueKind.offline));
      }
      if (e.status >= 500) {
        state = state.copyWith(busy: false);
        return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
      }
      state = state.copyWith(busy: false, codeIssue: const CodeIssue(CodeIssueKind.verifyFailed));
      return const FlowQuiet();
    } catch (_) {
      if (ref.mounted) state = state.copyWith(busy: false);
      return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
    }
  }

  /// 2FA ni o'chiradi. Majburiy rollarda backend 403 qaytaradi.
  Future<FlowResult> disable() async {
    if (state.busy) return const FlowQuiet();
    final session = ref.read(sessionProvider.notifier);
    final patch = ref.read(twoFactorPatchProvider.notifier);
    state = state.copyWith(busy: true);
    try {
      await _repo.disable2fa();
      _finish(session, patch, enabled: false, method: '');
      return const FlowDone();
    } on ApiError catch (e) {
      if (!ref.mounted) return const FlowQuiet();
      state = state.copyWith(busy: false);
      if (e.status == 403) return const FlowToast(CodeIssue(CodeIssueKind.mandatory));
      if (e.isRateLimited) return FlowToast(CodeIssue(CodeIssueKind.rateLimited, error: e));
      return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
    } catch (_) {
      if (ref.mounted) state = state.copyWith(busy: false);
      return const FlowToast(CodeIssue(CodeIssueKind.startFailed));
    }
  }

  /// Muvaffaqiyat: yangi holat darhol lokal yoziladi ([patch], web `update`
  /// kabi) va oqim boshlang'ich ko'rinishga qaytadi; `/auth/me` orqada qayta
  /// o'qiladi. Natija (va uning xabari) `/auth/me` ni kutmaydi, kech kelgan
  /// javob esa shu orada boshlangan amalni (masalan, Authenticator ulash)
  /// buzmaydi. [session] va [patch] so'rovdan OLDIN olinadi: ekran yopilgan
  /// bo'lsa ham holat yangilansin.
  void _finish(
    SessionController session,
    TwoFactorPatchController patch, {
    required bool enabled,
    required String method,
  }) {
    patch.apply(enabled: enabled, method: method);
    if (ref.mounted) state = const TwoFactorState();
    // Xato (oflayn) bo'lsa lokal holat keyingi muvaffaqiyatli `/auth/me` gacha qoladi.
    unawaited(session.refreshUser().then<void>((_) {}, onError: (_) {}));
  }

  DateTime _after(ApiError e) => DateTime.now().add(Duration(seconds: e.retryAfterSec(60)));

  /// Kod yuborish xatosi (web `enableSms`): 429 — server matni, 503 — kanal
  /// ulanmagan, qolgani — [fallback].
  CodeIssue _sendIssue(ApiError e, CodeIssueKind fallback) {
    if (e.isRateLimited) return CodeIssue(CodeIssueKind.rateLimited, error: e);
    if (e.status == 503) return const CodeIssue(CodeIssueKind.channelDown);
    return CodeIssue(fallback);
  }
}
