import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/regions/region_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/validators.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/auth_tokens.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_request.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/register_verify_result.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_notice_controller.dart';
import 'package:tezkor_himoya_app/features/auth/logic/otp_clock.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_queue.dart';

/// Ro'yxatdan o'tish oqimi holati (forma → kod oynasi → kod).
class RegisterState {
  const RegisterState({
    this.starting = false,
    this.verifying = false,
    this.resending = false,
    this.phone = '',
    this.challenge,
    this.sentVia,
    this.clock = const OtpClock(),
    this.locked = false,
    this.startWaitUntil,
  });

  /// `register/start` (kod oynasidagi "Kod olish") davom etmoqda.
  final bool starting;
  final bool verifying;
  final bool resending;

  /// Kod so'ralgan telefon (E.164). Ekranda yashirilgan holda.
  final String phone;

  /// Eng yangi challenge (URL'da emas, faqat shu yerda).
  final OtpChallenge? challenge;

  /// Kod haqiqatan qaysi kanal orqali ketdi.
  final OtpChannel? sentVia;
  final OtpClock clock;

  /// 3 marta noto'g'ri kod (yoki uzun kutish): kod kiritish yashiriladi,
  /// blok tugagach yangi kod so'raladi.
  final bool locked;

  /// Server yangi kodni hozircha rad etdi (429): shu vaqtgacha "Kod olish" kutadi.
  final DateTime? startWaitUntil;

  String get telegramLink => challenge?.telegramBotLink ?? '';

  int startWaitLeft(DateTime now) {
    final at = startWaitUntil;
    if (at == null) return 0;
    final s = (at.difference(now).inMilliseconds / 1000).ceil();
    return s < 0 ? 0 : s;
  }

  RegisterState copyWith({
    bool? starting,
    bool? verifying,
    bool? resending,
    OtpChallenge? challenge,
    OtpClock? clock,
    bool? locked,
    DateTime? startWaitUntil,
  }) => RegisterState(
    starting: starting ?? this.starting,
    verifying: verifying ?? this.verifying,
    resending: resending ?? this.resending,
    phone: phone,
    challenge: challenge ?? this.challenge,
    sentVia: sentVia,
    clock: clock ?? this.clock,
    locked: locked ?? this.locked,
    startWaitUntil: startWaitUntil ?? this.startWaitUntil,
  );
}

/// Kod tasdiqlangandan keyin qayerga o'tiladi.
enum RegisterNext {
  /// Shu ekranda qolinadi (xato yoki hech narsa bo'lmadi).
  stay,

  /// Kod tasdiqlandi, tokenlar olindi: ekran yakun animatsiyasidan keyin
  /// [RegisterController.completeSignIn] ni chaqiradi, router o'zi bosh
  /// sahifaga olib boradi.
  home,

  /// Kirish sahifasiga (xabar `authNoticeProvider` da).
  login,

  /// Eski "ariza yuborildi" sahifasiga.
  pending,
}

class RegisterVerifyOutcome {
  const RegisterVerifyOutcome(this.next, [this.feedback]) : created = false, formInvalid = false;

  /// Hisob yaratildi, lekin roli 2FA talab qiladi (428): ekran "Hisob
  /// yaratildi"ni ko'rsatib, kirish sahifasiga o'tadi.
  const RegisterVerifyOutcome.created()
    : next = RegisterNext.login,
      feedback = null,
      created = true,
      formInvalid = false;

  /// Forma maydoni xato (422 `region_invalid`): kod noto'g'ri emas — forma
  /// qadamiga qaytiladi va maydon ostida xato ko'rsatiladi. Kiritilgan SMS kod
  /// tozalanmaydi, [feedback] — xato ([AuthFeedbackKind.validation]).
  const RegisterVerifyOutcome.formInvalid(AuthFeedback this.feedback)
    : next = RegisterNext.stay,
      created = false,
      formInvalid = true;

  final RegisterNext next;
  final AuthFeedback? feedback;

  /// [RegisterNext.login] da: hisob yaratilgan (aks holda — raqam band, 409).
  final bool created;

  /// [RegisterNext.stay] da: forma maydoni xato — forma qadamiga qaytish.
  final bool formInvalid;
}

/// Ro'yxatdan o'tish oqimi. Forma, kod oynasi va kod qadami ishlatadi; hammasi
/// yopilganda holat (parol bilan birga) tashlanadi.
final registerControllerProvider = NotifierProvider.autoDispose<RegisterController, RegisterState>(
  RegisterController.new,
);

/// `POST /auth/register/start` → kod → `POST /auth/register/verify`.
///
/// Web manbasi: `law/components/register/RegisterFlow.tsx`.
class RegisterController extends Notifier<RegisterState> {
  /// Kod berilgan ma'lumotlar (parol bilan) — faqat xotirada, qayta yuborish uchun.
  RegisterRequest? _request;

  /// [_request] ga — amal qilayotgan kodga — tegishli forma hujjatlari (haqiqiy
  /// ID'lilar): kod tasdiqlangach navbatga aynan shular yoziladi. Faqat kod
  /// berilganda yoki shu ma'lumotlar bilan forma qayta tasdiqlanganda
  /// almashadi — boshqa ma'lumotlar uchun muvaffaqiyatsiz so'rov (409, 503 …)
  /// ularni almashtirmaydi.
  List<ConsentDoc> _consents = const [];

  /// "Davom etish" bosilgan forma (kanal kod oynasida tanlanadi). Faqat
  /// xotirada: URL yoki `extra` orqali uzatilmaydi (ichida parol bor).
  RegisterRequest? _draft;
  List<ConsentDoc> _draftConsents = const [];

  /// Kod tasdiqlangach olingan tokenlar: sessiya [completeSignIn] da ochiladi.
  AuthTokens? _tokens;

  static const _fallbackWaitSec = 60;

  /// Bundan uzun kutish (masalan kunlik limit) blok sifatida ko'rsatiladi.
  static const _lockAfterSec = 120;

  @override
  RegisterState build() {
    ref.onDispose(() {
      _request = null;
      _consents = const [];
      _draft = null;
      _draftConsents = const [];
      _tokens = null;
    });
    return const RegisterState();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// Kod so'ralgan kanal (oxirgi berilgan kod qaysi kanal orqali so'ralgan).
  OtpChannel? get requestedChannel => _request?.channel;

  /// Kod oynasi uchun forma ma'lumotlari (bo'lmasa — forma to'ldirilmagan).
  RegisterRequest? get draft => _draft;

  /// Forma tekshirildi va rozilik belgilandi: ma'lumotlar saqlanadi, kod hali
  /// so'ralmaydi — kanal kod oynasida tanlanadi.
  void prepare(RegisterRequest draft, {required List<ConsentDoc> consents}) {
    _draft = draft;
    _draftConsents = consents;
    // Shu ma'lumotlarga kod berilgan ("Davom etish" uni so'rovsiz ochadi):
    // tasdiqlashda hozirgi formadagi hujjatlar yoziladi.
    final r = _request;
    if (r != null && r.sameIssue(draft.withChannel(r.channel))) _consents = consents;
  }

  /// [d] ma'lumotlari (kanal hisobga olinmaydi) uchun amal qilayotgan kod bor:
  /// "Davom etish" yangi kod so'ramay kod qadamini ochadi. Kod bloklangan
  /// bo'lsa ham (kod qadami blokni ko'rsatadi).
  bool hasLiveCodeFor(RegisterRequest d, DateTime now) {
    final r = _request;
    final id = state.challenge?.verificationId ?? '';
    return r != null &&
        id.isNotEmpty &&
        r.sameIssue(d.withChannel(r.channel)) &&
        (state.locked || state.clock.expiresIn(now) > 0);
  }

  /// [channel] orqali yangi kodgacha qolgan soniyalar (0 — hozir mumkin):
  /// server rad etgan (429) kutish, shuningdek shu raqamga amal qilayotgan kod
  /// bo'lib, boshqa kanal yoki boshqa ma'lumot (rol, ism, parol…) tanlansa —
  /// qayta yuborish kutishi (60 s). Boshqa raqam — kutishsiz.
  int startWaitFor(OtpChannel channel, DateTime now) {
    final d = _draft;
    final r = _request;
    final id = state.challenge?.verificationId ?? '';
    final fresh =
        d != null && r != null && id.isNotEmpty && d.phone == state.phone && !r.sameIssue(d.withChannel(channel));
    return math.max(state.startWaitLeft(now), fresh ? state.clock.resendIn(now) : 0);
  }

  /// Kod oynasidagi "Kod olish": forma ma'lumotlari + tanlangan kanal.
  Future<AuthFeedback?> startVia(OtpChannel channel) async {
    final d = _draft;
    if (d == null) return const AuthFeedback(AuthFeedbackKind.startFailed);
    return start(d.withChannel(channel), consents: _draftConsents);
  }

  /// "Kod olish". null — kod yuborildi yoki shu ma'lumotlar uchun amal
  /// qilayotgan kod qayta ishlatiladi: kod ekrani ochiladi.
  Future<AuthFeedback?> start(RegisterRequest request, {required List<ConsentDoc> consents}) async {
    final now = DateTime.now();
    if (state.starting || state.verifying) return null;
    final current = _request;
    final c = state.challenge;
    if (current != null &&
        c != null &&
        c.verificationId.isNotEmpty &&
        current.sameIssue(request) &&
        state.clock.expiresIn(now) > 0) {
      // Kutish va kunlik limit behuda sarflanmasin.
      _consents = consents;
      return null;
    }
    if (state.startWaitLeft(now) > 0) return null;
    state = state.copyWith(starting: true);
    try {
      final issued = await _repo.registerStart(request);
      if (!ref.mounted) return null;
      if (issued.verificationId.isEmpty) {
        state = state.copyWith(starting: false);
        return const AuthFeedback(AuthFeedbackKind.startFailed);
      }
      _apply(request, issued, consents);
      return null;
    } on ApiError catch (e) {
      if (!ref.mounted) return null;
      if (e.isRateLimited) {
        final wait = e.retryAfterSec(_fallbackWaitSec);
        state = state.copyWith(starting: false, startWaitUntil: DateTime.now().add(Duration(seconds: wait)));
        return AuthFeedback(AuthFeedbackKind.rateLimited, error: e, serverText: e.serverText);
      }
      state = state.copyWith(starting: false);
      if (e.isConflict) return AuthFeedback(AuthFeedbackKind.phoneExists, error: e);
      // Tanlangan kanal ishlamayapti: boshqasini taklif qilamiz, o'zimiz almashtirmaymiz.
      if (e.isProviderUnavailable) {
        return AuthFeedback(AuthFeedbackKind.channelUnavailable, error: e, channel: request.channel);
      }
      if (e.isValidation) return AuthFeedback(AuthFeedbackKind.validation, error: e);
      if (e.unreachable) return AuthFeedback(AuthFeedbackKind.offline, error: e);
      return AuthFeedback(AuthFeedbackKind.startFailed, error: e);
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(starting: false);
      return AuthFeedback(AuthFeedbackKind.startFailed, error: e);
    }
  }

  /// "Kodni qayta yuborish" = shu ma'lumotlar bilan `register/start` yana.
  /// [via] — "boshqa usulda olish": kanal faqat yangi kod chiqqach almashadi.
  Future<AuthFeedback?> resend({OtpChannel? via}) async {
    final base = _request;
    final now = DateTime.now();
    if (base == null || state.resending || state.verifying || state.clock.resendIn(now) > 0) return null;
    final request = via == null ? base : base.withChannel(via);
    state = state.copyWith(resending: true);
    try {
      final issued = await _repo.registerStart(request);
      if (!ref.mounted) return null;
      if (issued.verificationId.isEmpty) {
        state = state.copyWith(resending: false);
        return const AuthFeedback(AuthFeedbackKind.resendFailed);
      }
      // Shu ma'lumotlar — hujjatlar ham o'sha.
      _apply(request, issued, _consents);
      return const AuthFeedback(AuthFeedbackKind.resent);
    } on ApiError catch (e) {
      if (!ref.mounted) return null;
      if (e.isRateLimited) {
        final wait = e.retryAfterSec(_fallbackWaitSec);
        final t = DateTime.now();
        state = wait > _lockAfterSec
            ? state.copyWith(resending: false, locked: true, clock: state.clock.block(wait, t))
            : state.copyWith(resending: false, clock: state.clock.cooldown(wait, t));
        return AuthFeedback(AuthFeedbackKind.rateLimited, error: e, serverText: e.serverText);
      }
      state = state.copyWith(resending: false);
      if (e.isConflict) return AuthFeedback(AuthFeedbackKind.phoneExists, error: e);
      if (e.isProviderUnavailable) {
        return AuthFeedback(AuthFeedbackKind.channelUnavailable, error: e, channel: request.channel);
      }
      if (e.unreachable) return AuthFeedback(AuthFeedbackKind.offline, error: e);
      return AuthFeedback(AuthFeedbackKind.resendFailed, error: e);
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(resending: false);
      return AuthFeedback(AuthFeedbackKind.resendFailed, error: e);
    }
  }

  /// Kodni tasdiqlaydi va natijaga qarab sessiya ochadi yoki yo'naltiradi.
  Future<RegisterVerifyOutcome> verify(String code) async {
    const stay = RegisterVerifyOutcome(RegisterNext.stay);
    final c = state.challenge;
    final request = _request;
    final now = DateTime.now();
    if (c == null || request == null || c.verificationId.isEmpty || state.verifying || state.resending) return stay;
    if (state.clock.blockedIn(now) > 0 || state.clock.isExpired(now) || !Validators.isOtpCode(code)) return stay;
    final consents = _consents;
    final queue = ref.read(consentQueueProvider);
    final notices = ref.read(authNoticeProvider.notifier);
    state = state.copyWith(verifying: true);
    final RegisterVerifyResult result;
    try {
      result = await _repo.registerVerify(verificationId: c.verificationId, code: code.trim());
    } on ApiError catch (e) {
      if (!ref.mounted) return stay;
      if (e.isConflict) {
        // Raqam allaqachon ro'yxatdan o'tgan: kirish sahifasiga.
        notices.show(const AuthNotice(AuthNoticeKind.phoneExists));
        return const RegisterVerifyOutcome(RegisterNext.login);
      }
      if (isRegionInvalid(e)) {
        // SMS kod emas, viloyat xato: kod va challenge saqlanadi — forma
        // tuzatilgach yangi kod so'raladi (`sameIssue`).
        state = state.copyWith(verifying: false);
        return RegisterVerifyOutcome.formInvalid(AuthFeedback(AuthFeedbackKind.validation, error: e));
      }
      return RegisterVerifyOutcome(RegisterNext.stay, _verifyFailed(e));
    } catch (e) {
      if (!ref.mounted) return stay;
      state = state.copyWith(verifying: false);
      return RegisterVerifyOutcome(RegisterNext.stay, AuthFeedback(AuthFeedbackKind.serverError, error: e));
    }
    // Telefon tasdiqlandi: kod va parol endi kerak emas. Belgilangan hujjatlar
    // navbatga yoziladi va token paydo bo'lgach (darhol yoki 2FA rollari
    // uchun birinchi kirishda) yuboriladi.
    _request = null;
    if (ref.mounted) state = state.copyWith(challenge: c.withoutId());
    await queue.saveRegistration(consents, phone: request.phone);
    switch (result) {
      case RegisterSignedIn(:final tokens):
        // Sessiya darhol ochilmaydi: aks holda router ekranni yakun
        // animatsiyasisiz almashtirib yuboradi (completeSignIn).
        _tokens = tokens;
        return const RegisterVerifyOutcome(RegisterNext.home);
      case RegisterLoginRequired():
        notices.show(const AuthNotice(AuthNoticeKind.loginRequired));
        return const RegisterVerifyOutcome.created();
      case RegisterPending(:final message):
        notices.show(AuthNotice(AuthNoticeKind.pending, message: message));
        return const RegisterVerifyOutcome(RegisterNext.pending);
    }
  }

  /// Kod tasdiqlangach sessiyani ochadi. true — kirildi (router o'zi bosh
  /// sahifaga yoki rozilik oynasiga olib boradi). false — ochib bo'lmadi:
  /// hisob yaratilgan, kirish sahifasiga o'tiladi (xabar `authNoticeProvider` da).
  Future<bool> completeSignIn() async {
    final t = _tokens;
    _tokens = null;
    if (t == null) return false;
    final notices = ref.read(authNoticeProvider.notifier);
    try {
      await ref
          .read(sessionProvider.notifier)
          .signIn(accessToken: t.accessToken, refreshToken: t.refreshToken, user: t.user);
      return true;
    } catch (_) {
      notices.show(const AuthNotice(AuthNoticeKind.accountCreated));
      return false;
    }
  }

  /// Yangi kod: eski ID, kod va taymer birga almashadi; hujjatlar — kod
  /// berilgan ma'lumotlarniki.
  void _apply(RegisterRequest request, OtpChallenge issued, List<ConsentDoc> consents) {
    _request = request;
    _consents = consents;
    state = RegisterState(
      phone: request.phone,
      challenge: issued,
      sentVia: issued.deliveryMethod ?? request.channel,
      clock: OtpClock.forChallenge(issued),
    );
  }

  AuthFeedback _verifyFailed(ApiError e) {
    final now = DateTime.now();
    if (e.isRateLimited) {
      // 3 marta noto'g'ri: raqam ~15 daqiqa bloklanadi, eski kod o'ladi.
      state = state.copyWith(
        verifying: false,
        locked: true,
        clock: state.clock.block(e.retryAfterSec(_fallbackWaitSec), now),
      );
      return AuthFeedback(AuthFeedbackKind.rateLimited, error: e, serverText: e.serverText, clearCode: true);
    }
    if (e.isOtpExpired) {
      state = state.copyWith(verifying: false, challenge: state.challenge?.withoutId(), clock: state.clock.expire(now));
      return AuthFeedback(AuthFeedbackKind.codeExpired, error: e, clearCode: true);
    }
    state = state.copyWith(verifying: false);
    // Kod tekshirilmadi (tarmoq/server): saqlanadi.
    if (e.isNetwork || e.status == 502) return AuthFeedback(AuthFeedbackKind.offline, error: e);
    if (e.isServerError) return AuthFeedback(AuthFeedbackKind.serverError, error: e);
    return AuthFeedback(AuthFeedbackKind.wrongCode, error: e, clearCode: true);
  }
}
