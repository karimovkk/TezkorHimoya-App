import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart' show otpExpiry, otpResendAt;

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';
import 'package:tezkor_himoya_app/features/profile/logic/code_issue.dart';
import 'package:tezkor_himoya_app/features/profile/logic/flow_result.dart';
import 'package:tezkor_himoya_app/features/profile/logic/otp_delivery_controller.dart';

/// OTP kanalini almashtirish oqimi holati.
///
/// XAVFSIZLIK: kodning o'zi bu yerda saqlanmaydi (u faqat maydonda turadi).
/// [verificationId] bir martalik — muvaffaqiyat, bekor qilish yoki yangi kod
/// bilan tashlanadi.
class OtpChangeState {
  const OtpChangeState({
    this.pick,
    this.pending,
    this.verificationId = '',
    this.phone = '',
    this.telegramLink = '',
    this.expiresAt,
    this.resendAt,
    this.blockedUntil,
    this.dead = false,
    this.done,
    this.sending = false,
    this.resending = false,
    this.verifying = false,
    this.cardIssue,
    this.codeIssue,
    this.wrongCount = 0,
  });

  /// Ro'yxatda belgilangan usul (null — joriy usulga ergashadi).
  final OtpDeliveryMethod? pick;

  /// Kod oynasi ochiq: shu usul tasdiqlanmoqda.
  final OtpDeliveryMethod? pending;
  final String verificationId;

  /// Kod yuborilgan raqam (egasining o'zi; ekranda yashiriladi).
  final String phone;

  /// Telegram bot havolasi (`https://` yoki `tg://`), '' — yo'q.
  final String telegramLink;
  final DateTime? expiresAt;
  final DateTime? resendAt;
  final DateTime? blockedUntil;

  /// 404: tasdiqlash ID si ishlatilgan — faqat yangi kod bilan davom etiladi.
  final bool dead;

  /// Muvaffaqiyat: shu usul endi joriy.
  final OtpDeliveryMethod? done;
  final bool sending;
  final bool resending;
  final bool verifying;

  /// Ro'yxat ostidagi xato (yuborib bo'lmadi).
  final CodeIssue? cardIssue;

  /// Kod maydoni ostidagi xato.
  final CodeIssue? codeIssue;
  final int wrongCount;

  bool get isOpen => pending != null;
  bool expiredAt(DateTime now) => expiresAt != null && !expiresAt!.isAfter(now);
  bool blockedAt(DateTime now) => blockedUntil != null && blockedUntil!.isAfter(now);
  bool resendWaitAt(DateTime now) => resendAt != null && resendAt!.isAfter(now);

  /// Kod endi yaroqsiz: faqat "Yangi kod olish".
  bool needsNewCodeAt(DateTime now) => dead || expiredAt(now);

  static const _keep = Object();

  OtpChangeState copyWith({
    Object? pick = _keep,
    Object? resendAt = _keep,
    Object? blockedUntil = _keep,
    Object? expiresAt = _keep,
    Object? cardIssue = _keep,
    Object? codeIssue = _keep,
    bool? dead,
    bool? sending,
    bool? resending,
    bool? verifying,
    int? wrongCount,
  }) =>
      OtpChangeState(
        pick: identical(pick, _keep) ? this.pick : pick as OtpDeliveryMethod?,
        pending: pending,
        verificationId: verificationId,
        phone: phone,
        telegramLink: telegramLink,
        expiresAt: identical(expiresAt, _keep) ? this.expiresAt : expiresAt as DateTime?,
        resendAt: identical(resendAt, _keep) ? this.resendAt : resendAt as DateTime?,
        blockedUntil: identical(blockedUntil, _keep) ? this.blockedUntil : blockedUntil as DateTime?,
        dead: dead ?? this.dead,
        done: done,
        sending: sending ?? this.sending,
        resending: resending ?? this.resending,
        verifying: verifying ?? this.verifying,
        cardIssue: identical(cardIssue, _keep) ? this.cardIssue : cardIssue as CodeIssue?,
        codeIssue: identical(codeIssue, _keep) ? this.codeIssue : codeIssue as CodeIssue?,
        wrongCount: wrongCount ?? this.wrongCount,
      );
}

/// Kanal almashtirish: avval kod YANGI kanal orqali yuboriladi
/// (`change/start`), keyin tasdiqlanadi (`change/verify`). Tanlangan usul
/// lokal o'zgartirilmaydi — muvaffaqiyatdan keyin sozlamalar qayta o'qiladi.
/// 503 bo'lsa boshqa kanalga jim o'tilmaydi.
final otpChangeProvider = NotifierProvider.autoDispose<OtpChangeController, OtpChangeState>(OtpChangeController.new);

class OtpChangeController extends Notifier<OtpChangeState> {
  static final _sixDigits = RegExp(r'^\d{6}$');

  @override
  OtpChangeState build() => const OtpChangeState();

  void choose(OtpDeliveryMethod method) => state = state.copyWith(pick: method, cardIssue: null);

  /// Maydonga yozilganda xato matni yo'qoladi.
  void clearCodeIssue() {
    if (state.codeIssue != null) state = state.copyWith(codeIssue: null, wrongCount: 0);
  }

  /// Kodni [method] orqali yuboradi. [again] — oynadagi "qayta yuborish"
  /// (asl so'rov qayta yuboriladi, yangi kod eskisini bekor qiladi).
  /// [language] — `uz_latn` | `ru` | `en`.
  Future<FlowResult> send(
    OtpDeliveryMethod method, {
    required String language,
    String fallbackPhone = '',
    bool again = false,
  }) async {
    final s = state;
    if (s.sending || s.resending || s.verifying) return const FlowQuiet();
    if (s.resendWaitAt(DateTime.now()) && (again || s.isOpen)) return const FlowQuiet();
    state = s.copyWith(sending: !again, resending: again, cardIssue: null, codeIssue: null);
    try {
      final c = await ref.read(profileRepositoryProvider).startOtpDeliveryChange(method, language);
      if (!ref.mounted) return const FlowQuiet();
      if (c.verificationId.isEmpty) {
        state = again
            ? state.copyWith(resending: false, codeIssue: const CodeIssue(CodeIssueKind.resendFailed))
            : state.copyWith(sending: false, cardIssue: const CodeIssue(CodeIssueKind.failed));
        return const FlowQuiet();
      }
      // Yangi kod: eng yangi ID, bo'sh maydon, yangi taymerlar.
      state = OtpChangeState(
        pick: state.pick,
        pending: method,
        verificationId: c.verificationId,
        phone: c.phone.isNotEmpty ? c.phone : fallbackPhone,
        telegramLink: c.telegramBotLink,
        expiresAt: otpExpiry(serverExpiresAt: c.serverExpiresAt, expiresInSec: c.expiresInSec),
        resendAt: otpResendAt(resendAfterSec: c.resendAfterSec, resendAvailableAt: c.resendAvailableAt),
      );
      return const FlowDone();
    } on ApiError catch (e) {
      if (!ref.mounted) return const FlowQuiet();
      final issue = _sendIssue(e, method);
      var next = state.copyWith(sending: false, resending: false);
      if (e.isRateLimited) next = next.copyWith(resendAt: DateTime.now().add(Duration(seconds: e.retryAfterSec(60))));
      if (again && e.status == 503) {
        // Yangi kanal ishlamayapti: oyna yopiladi, boshqa usulni tanlash mumkin.
        next = OtpChangeState(pick: next.pick, cardIssue: issue);
      } else if (again) {
        next = next.copyWith(codeIssue: issue);
      } else {
        next = next.copyWith(cardIssue: issue);
      }
      state = next;
      return const FlowQuiet();
    } catch (_) {
      if (!ref.mounted) return const FlowQuiet();
      const issue = CodeIssue(CodeIssueKind.failed);
      state = again
          ? state.copyWith(resending: false, codeIssue: issue)
          : state.copyWith(sending: false, cardIssue: issue);
      return const FlowQuiet();
    }
  }

  /// Kodni tasdiqlaydi. Muvaffaqiyatda sozlamalar qayta o'qiladi.
  Future<FlowResult> verify(String code) async {
    final s = state;
    final method = s.pending;
    final now = DateTime.now();
    if (method == null || s.verifying || s.resending || s.dead) return const FlowQuiet();
    if (s.blockedAt(now) || s.expiredAt(now) || !_sixDigits.hasMatch(code)) return const FlowQuiet();
    state = s.copyWith(verifying: true, codeIssue: null);
    try {
      await ref.read(profileRepositoryProvider).verifyOtpDeliveryChange(s.verificationId, code);
      if (!ref.mounted) return const FlowDone();
      // Bir martalik ID shu zahoti tashlanadi; tanlov yangi joriy usulga ergashadi.
      state = OtpChangeState(pending: method, done: method);
      ref.invalidate(otpDeliverySettingsProvider);
      return const FlowDone();
    } on ApiError catch (e) {
      if (!ref.mounted) return const FlowQuiet();
      final at = DateTime.now();
      var next = state.copyWith(verifying: false);
      if (e.isRateLimited) {
        next = next.copyWith(
          blockedUntil: at.add(Duration(seconds: e.retryAfterSec(60))),
          codeIssue: CodeIssue(CodeIssueKind.rateLimited, error: e),
        );
      } else if (e.status == 404) {
        next = next.copyWith(dead: true, codeIssue: const CodeIssue(CodeIssueKind.notFound));
      } else if (e.isOtpExpired) {
        next = next.copyWith(expiresAt: at);
      } else if (e.status == 401) {
        next = next.copyWith(codeIssue: const CodeIssue(CodeIssueKind.sessionExpired));
      } else if (e.status == 503) {
        next = next.copyWith(codeIssue: CodeIssue(CodeIssueKind.channelDown, method: method));
      } else if (isOfflineError(e)) {
        next = next.copyWith(codeIssue: const CodeIssue(CodeIssueKind.offline));
      } else if (e.status == 400) {
        next = next.copyWith(wrongCount: next.wrongCount + 1, codeIssue: const CodeIssue(CodeIssueKind.incorrect));
      } else {
        next = next.copyWith(codeIssue: CodeIssue(CodeIssueKind.failed, error: e));
      }
      state = next;
      return const FlowQuiet();
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(verifying: false, codeIssue: const CodeIssue(CodeIssueKind.failed));
      }
      return const FlowQuiet();
    }
  }

  /// Oynani yopish (bekor qilish yoki "Tayyor"). Tekshiruv paytida yopilmaydi.
  void close() {
    if (state.verifying) return;
    state = OtpChangeState(pick: state.done == null ? state.pick : null);
  }

  /// Yuborish xatosi (web `sendErrorText`): 429, 503 (kanal nomi bilan), 422,
  /// 401, tarmoq, qolgani — server matni yoki umumiy.
  CodeIssue _sendIssue(ApiError e, OtpDeliveryMethod method) {
    if (e.isRateLimited) return CodeIssue(CodeIssueKind.rateLimited, error: e);
    if (e.status == 503) return CodeIssue(CodeIssueKind.channelDown, method: method);
    if (e.status == 422) return const CodeIssue(CodeIssueKind.invalidMethod);
    if (e.status == 401) return const CodeIssue(CodeIssueKind.sessionExpired);
    if (isOfflineError(e)) return const CodeIssue(CodeIssueKind.offline);
    return CodeIssue(CodeIssueKind.failed, error: e);
  }
}

/// UI tili → backend OTP xabarlari tili (web `otpLanguageOf`).
String otpLanguageOf(String lang) => switch (lang) {
      'ru' => 'ru',
      'en' => 'en',
      _ => 'uz_latn',
    };
