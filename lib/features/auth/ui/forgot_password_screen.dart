import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/utils/validators.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart';
import 'package:tezkor_himoya_app/core/widgets/phone_field.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/login_controller.dart';
import 'package:tezkor_himoya_app/features/auth/logic/password_reset_controller.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_art.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_done_view.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_feedback_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_flow_scaffold.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_message.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/flow_header.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_status_line.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/ticking_builder.dart';

/// Parolni tiklash — bitta sahifada 3 qadam (foydalanuvchi ketma-ketligi,
/// 2026-11-14):
///
/// 1. **Telefon** → `POST /auth/password/forgot` (kod yuboriladi).
/// 2. **Kod:** 6 xonali kod. To'liq kiritilsa, o'zi tekshiriladi (`POST
///    /auth/password/verify`, 2026-11-23) va to'g'ri bo'lsa keyingi qadamga
///    o'tadi; noto'g'ri, eskirgan yoki bloklangan kod — shu qadamda xato bilan.
/// 3. **Yangi parol:** ikki maydon (parol va takrori) →
///    `POST /auth/password/reset` (`reset_token` bilan).
///
/// Muvaffaqiyatda qadam pastga tushib ketadi, "Parol yangilandi" chiqadi
/// va ilovaga o'zi kiradi. Javobda token bo'lsa — u bilan, bo'lmasa yangi
/// parol bilan oddiy kirish (2FA bo'lsa — uning sahifasi).
///
/// Eski backendda tekshiruv yo'li bo'lmasa (404/405), kod yangi parol bilan
/// birga tekshiriladi: kod noto'g'ri yoki eskirgan bo'lsa, 2-qadamga xato
/// bilan qaytiladi; yozilgan yangi parol saqlanib qoladi.
///
/// Ma'lum va noma'lum raqamlar uchun ko'rinish bir xil (hisob borligi
/// oshkor qilinmaydi).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

enum _Step { phone, code, password, done }

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  static const _total = 3;

  /// "Parol yangilandi" ko'rinib turadigan vaqt (keyin ilovaga kiriladi).
  static const _doneHold = Duration(milliseconds: 1300);

  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  _Step _step = _Step.phone;
  bool _forward = true;
  int _nav = 0;

  AuthFeedback? _phoneFeedback;
  AuthFeedback? _codeFeedback;
  bool _codeError = false;
  AuthFeedback? _passwordFeedback;
  String? _passwordError;

  /// Yakunda: ilovaga kirilmoqda.
  bool _signingIn = false;

  /// Yakunda kirib bo'lmadi (parol baribir yangilangan).
  AuthFeedback? _signInFeedback;

  @override
  void initState() {
    super.initState();
    // Kutish sanog'i faqat shu raqam uchun — raqam o'zgarsa tugma yangilanadi.
    _phone.addListener(_refresh);
    _code.addListener(_onCodeChanged);
  }

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  /// Oxirgi ko'rilgan kod matni: kursor yoki fokus o'zgarishi (matn o'sha) ruxsatni tashlamasin.
  String _lastCode = '';

  void _onCodeChanged() {
    if (!mounted) return;
    // Faqat kodning matni o'zgarsa — oldingi tekshiruv unga tegishli emas.
    if (_code.text != _lastCode) {
      _lastCode = _code.text;
      ref.read(passwordResetControllerProvider.notifier).codeChanged();
    }
    setState(() {
      if (_code.text.isNotEmpty && _codeError) {
        _codeError = false;
        _codeFeedback = null;
      }
    });
  }

  // ── Navigatsiya

  void _goTo(_Step next, {bool keepFocus = false}) {
    if (!mounted || next == _step) return;
    if (!keepFocus) FocusScope.of(context).unfocus();
    setState(() {
      _forward = next.index > _step.index;
      _step = next;
      _nav++;
    });
  }

  void _back() {
    final s = ref.read(passwordResetControllerProvider);
    if (s.busy || s.resending) return;
    switch (_step) {
      case _Step.phone:
        _leave();
      case _Step.code:
        _goTo(_Step.phone);
      case _Step.password:
        _goTo(_Step.code);
      case _Step.done:
        break;
    }
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.login);
    }
  }

  // ── 1. Telefon

  /// Shu raqam uchun amal qilayotgan kod bormi (orqaga qaytilgan bo'lsa).
  bool _hasActiveCode(PasswordResetState s, DateTime now) =>
      s.requested && s.phone == normUzPhone(_phone.text) && !s.clock.isExpired(now);

  Future<void> _send() async {
    setState(() => _phoneFeedback = null);
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_hasActiveCode(ref.read(passwordResetControllerProvider), DateTime.now())) {
      _goTo(_Step.code, keepFocus: true);
      return;
    }
    final f = await ref.read(passwordResetControllerProvider.notifier).requestCode(_phone.text);
    if (!mounted) return;
    if (f == null) {
      if (!ref.read(passwordResetControllerProvider).requested) return;
      _code.clear();
      setState(() {
        _codeFeedback = null;
        _codeError = false;
      });
      _goTo(_Step.code, keepFocus: true);
      return;
    }
    setState(() => _phoneFeedback = f);
  }

  // ── 2. Kod

  /// Kod tekshiriladi (`password/verify`); to'g'ri bo'lsa — yangi parol qadami.
  Future<void> _toPassword() async {
    if (!Validators.isOtpCode(_code.text) || _step != _Step.code) return;
    final f = await ref.read(passwordResetControllerProvider.notifier).verifyCode(_code.text);
    if (!mounted || _step != _Step.code) return;
    if (f == null) {
      if (!ref.read(passwordResetControllerProvider).codeVerified) return;
      setState(() => _passwordFeedback = null);
      _goTo(_Step.password, keepFocus: true);
      return;
    }
    if (f.clearCode) _code.clear();
    setState(() {
      _codeFeedback = f;
      _codeError = f.clearCode;
    });
  }

  Future<void> _resend() async {
    setState(() {
      _codeFeedback = null;
      _codeError = false;
    });
    final f = await ref.read(passwordResetControllerProvider.notifier).resend();
    if (!mounted || f == null) return;
    if (f.kind == AuthFeedbackKind.resent) _code.clear();
    setState(() => _codeFeedback = f);
  }

  // ── 3. Yangi parol

  Future<void> _submit() async {
    setState(() {
      _passwordFeedback = null;
      _passwordError = null;
    });
    if (!(_form.currentState?.validate() ?? false)) return;
    final ctrl = ref.read(passwordResetControllerProvider.notifier);
    final f = await ctrl.reset(code: _code.text, password: _password.text);
    if (!mounted) return;
    if (f == null) {
      final s = ref.read(passwordResetControllerProvider);
      if (s.done) {
        await _finish();
      } else if (s.clock.isExpired(DateTime.now())) {
        // Kod shu orada eskirgan: yangisini olish uchun kod qadamiga.
        _code.clear();
        setState(() {
          _codeFeedback = const AuthFeedback(AuthFeedbackKind.codeExpired);
          _codeError = true;
        });
        _goTo(_Step.code);
      }
      return;
    }
    switch (f.kind) {
      case AuthFeedbackKind.validation:
        final lang = Localizations.localeOf(context).languageCode;
        setState(() => _passwordError = fieldErrorsOf(f.error, lang)['password'] ?? authFeedbackText(context, f));
      case AuthFeedbackKind.wrongCode || AuthFeedbackKind.codeExpired || AuthFeedbackKind.rateLimited:
        // Kod qabul qilinmadi: kod qadamiga qaytiladi, yangi parol saqlanadi.
        if (f.clearCode) _code.clear();
        setState(() {
          _codeFeedback = f;
          _codeError = f.clearCode;
        });
        _goTo(_Step.code);
      default:
        setState(() => _passwordFeedback = f);
    }
  }

  /// Parol yangilandi: yakun ko'rinadi, keyin ilovaga kiriladi.
  Future<void> _finish() async {
    final password = _password.text;
    final phone = ref.read(passwordResetControllerProvider).phone;
    _code.clear();
    setState(() {
      _signingIn = true;
      _signInFeedback = null;
    });
    _goTo(_Step.done);
    await Future<void>.delayed(_doneHold);
    if (!mounted) return;
    // Javobda token bo'lgan bo'lsa — darhol kiriladi, router o'zi olib boradi.
    if (await ref.read(passwordResetControllerProvider.notifier).completeSignIn()) return;
    if (!mounted) return;
    final login = ref.read(loginControllerProvider.notifier);
    final f = await login.submit(phone: phone, password: password);
    if (!mounted) return;
    _password.clear();
    _repeat.clear();
    if (f == null && ref.read(loginControllerProvider).challenge != null) {
      // Ikki bosqichli tasdiqlash: o'sha sahifada davom etiladi.
      await context.push(Routes.twoFactor);
      if (mounted) setState(() => _signingIn = false);
      return;
    }
    // f == null — kirildi: router o'zi bosh sahifaga olib boradi.
    if (f != null) {
      setState(() {
        _signingIn = false;
        _signInFeedback = f;
      });
    }
  }

  // ── Build

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(passwordResetControllerProvider);
    // Yakundagi avtomatik kirish (va 2FA) uchun kirish oqimi tirik turadi.
    ref.watch(loginControllerProvider);
    final done = _step == _Step.done;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: AuthFlowScaffold(
          stepKey: _nav,
          forward: _forward,
          step: done ? null : _step.index + 1,
          total: _total,
          canPop: _step == _Step.phone,
          onBack: done ? null : _back,
          bottom: switch (_step) {
            _Step.phone => _phoneActions(l, state),
            _Step.code => _codeAction(l, state),
            _Step.password => AppButton(label: l.commonContinue, loading: state.busy, onPressed: _submit),
            _Step.done => null,
          },
          child: switch (_step) {
            _Step.phone => _phoneStep(l, state),
            _Step.code => _codeStep(l, state),
            _Step.password => _passwordStep(l, state),
            _Step.done => _doneStep(l),
          },
        ),
      ),
    );
  }

  Widget _phoneStep(AppLocalizations l, PasswordResetState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FlowHeader(
        // Foydalanuvchi bergan illyustratsiya (2026-11-16).
        badge: const AuthArt(AuthArt.resetPassword),
        title: l.authResetTitle,
        subtitle: l.authResetSubtitle,
      ),
      PhoneField(
        controller: _phone,
        enabled: !state.busy,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _send(),
      ),
      if (_phoneFeedback != null) ...[
        const SizedBox(height: 16),
        AuthMessage(text: authFeedbackText(context, _phoneFeedback!)),
      ],
    ],
  );

  Widget _phoneActions(AppLocalizations l, PasswordResetState state) {
    final samePhone = state.phone.isNotEmpty && state.phone == normUzPhone(_phone.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TickingBuilder(
          active: samePhone,
          builder: (context, now) {
            // Server yangi kodni hozircha rad etgan (429) — shu raqam uchun kutiladi.
            final wait = samePhone && !_hasActiveCode(state, now) ? state.clock.resendIn(now) : 0;
            return AppButton(
              label: wait > 0 ? l.authOtpResendIn(otpClockText(wait)) : l.commonContinue,
              loading: state.busy,
              onPressed: wait > 0 ? null : _send,
            );
          },
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(onPressed: state.busy ? null : _leave, child: Text(l.authResetBackToLogin)),
        ),
      ],
    );
  }

  Widget _codeStep(AppLocalizations l, PasswordResetState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FlowHeader(
        badge: const IconBadge(icon: AppIcons.duoChatText, size: 80),
        title: l.authOtpTitle,
        subtitle: l.authResetCodeSent(maskUzPhone(state.phone)),
      ),
      TickingBuilder(
        builder: (context, now) => OtpField(
          controller: _code,
          enabled: !state.busy && !state.resending && state.clock.blockedIn(now) <= 0 && !state.clock.isExpired(now),
          hasError: _codeError,
          // To'liq kiritilsa — o'zi keyingi qadamga (oxirgi raqam ko'rinib ulgursin).
          onCompleted: (_) => Future<void>.delayed(const Duration(milliseconds: 220), _toPassword),
        ),
      ),
      const SizedBox(height: 14),
      Center(child: OtpStatusLine(clock: state.clock)),
      if (_codeFeedback != null) ...[
        const SizedBox(height: 14),
        AuthMessage(text: authFeedbackText(context, _codeFeedback!), error: _codeFeedback!.isError),
      ],
      const SizedBox(height: 18),
      TickingBuilder(
        builder: (context, now) => Center(
          child: OtpTimer(
            resendAt: state.clock.resendAt ?? now,
            onResend: _resend,
            resendLabel: l.authOtpResend,
            waitLabel: l.authOtpResendIn,
            // Kod holati qatori va kod oynasi bilan bir xil sanoq: 1:00 → 0:59.
            format: otpClockText,
            busy: state.resending || state.busy,
          ),
        ),
      ),
    ],
  );

  Widget _codeAction(AppLocalizations l, PasswordResetState state) => TickingBuilder(
    builder: (context, now) {
      final ready =
          !state.busy &&
          !state.resending &&
          state.clock.blockedIn(now) <= 0 &&
          !state.clock.isExpired(now) &&
          Validators.isOtpCode(_code.text);
      return AppButton(label: l.commonContinue, loading: state.busy, onPressed: ready ? _toPassword : null);
    },
  );

  Widget _passwordStep(AppLocalizations l, PasswordResetState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FlowHeader(
        badge: const IconBadge(icon: AppIcons.duoLockKey, size: 80),
        title: l.authResetPasswordTitle,
        subtitle: l.authResetPasswordSubtitle,
      ),
      PasswordField(
        controller: _password,
        label: l.authResetNewPassword,
        errorText: _passwordError,
        enabled: !state.busy,
        autofocus: true,
        autofillHints: const [AutofillHints.newPassword],
        validator: (v) => Validators.password(l, v),
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: 14),
      PasswordField(
        controller: _repeat,
        label: l.authResetRepeat,
        enabled: !state.busy,
        autofillHints: const [AutofillHints.newPassword],
        validator: (v) => (v ?? '') == _password.text ? null : l.authResetMismatch,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
      ),
      if (_passwordFeedback != null) ...[
        const SizedBox(height: 16),
        AuthMessage(text: authFeedbackText(context, _passwordFeedback!), error: _passwordFeedback!.isError),
      ],
    ],
  );

  Widget _doneStep(AppLocalizations l) {
    final f = _signInFeedback;
    return AuthDoneView(
      title: l.authResetDone,
      subtitle: _signingIn
          ? l.authSigningIn
          : f != null
          ? authFeedbackText(context, f)
          : l.authResetDoneText,
      busy: _signingIn,
      action: _signingIn
          ? null
          : AppButton(label: l.authResetBackToLogin, icon: AppIcons.signIn, onPressed: () => context.go(Routes.login)),
    );
  }
}
