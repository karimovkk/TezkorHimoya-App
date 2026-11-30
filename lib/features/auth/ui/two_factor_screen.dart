import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/utils/validators.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/two_factor_challenge.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/login_controller.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_feedback_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_message.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_page.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_channel_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/otp_status_line.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/ticking_builder.dart';

/// Login 2FA kodi. Challenge `loginControllerProvider` da (URL'da emas).
///
/// - Kod qayerga yuborilgani server aytgan kanal bo'yicha yoziladi, raqam yashirilgan.
/// - "Qayta yuborish" = shu telefon va parol bilan qayta kirish; TOTP uchun yo'q.
/// - Authenticator challenge'i tugasa — faqat "Qaytadan kirish".
/// - Orqaga qaytilsa, amal qilayotgan kod saqlanadi va qayta kirishda ochiladi.
class TwoFactorScreen extends ConsumerStatefulWidget {
  const TwoFactorScreen({super.key});

  @override
  ConsumerState<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends ConsumerState<TwoFactorScreen> {
  final _code = TextEditingController();
  AuthFeedback? _feedback;
  bool _codeError = false;

  @override
  void initState() {
    super.initState();
    _code.addListener(_onCodeChanged);
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _onCodeChanged() {
    if (!mounted) return;
    setState(() {
      // Yozish boshlansa rad etilgan kod xatosi olib tashlanadi.
      if (_code.text.isNotEmpty && _codeError) {
        _codeError = false;
        _feedback = null;
      }
    });
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (!Validators.isOtpCode(code)) return;
    setState(() {
      _feedback = null;
      _codeError = false;
    });
    final f = await ref.read(loginControllerProvider.notifier).verifyCode(code);
    if (!mounted || f == null) return;
    if (f.clearCode) _code.clear();
    setState(() {
      _feedback = f;
      _codeError = f.clearCode;
    });
  }

  Future<void> _resend() async {
    setState(() {
      _feedback = null;
      _codeError = false;
    });
    final f = await ref.read(loginControllerProvider.notifier).resendCode();
    if (!mounted || f == null) return;
    if (f.kind == AuthFeedbackKind.resent) _code.clear();
    setState(() => _feedback = f);
  }

  void _signInAgain() {
    ref.read(loginControllerProvider.notifier).leaveChallenge(park: false);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.login);
    }
  }

  String _subtitle(AppLocalizations l, LoginState s, TwoFactorChallenge c) {
    if (c.isTotp) return l.authTwoFaTotpSubtitle;
    final phone = maskUzPhone(c.otp.phone.isNotEmpty ? c.otp.phone : s.phone);
    final via = c.otp.deliveryMethod;
    if (via != null) return otpSentTo(l, via, phone);
    // Server matni faqat o'zbekcha.
    final lang = Localizations.localeOf(context).languageCode;
    if (lang == 'uz' && c.message.trim().isNotEmpty) return serverText(context, c.message);
    return l.authTwoFaSubtitle(phone);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(loginControllerProvider);
    final challenge = state.challenge;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        // Orqaga: amal qilayotgan yuborilgan kod qayta kirishda ochiladi.
        if (didPop) ref.read(loginControllerProvider.notifier).leaveChallenge(park: true);
      },
      child: challenge == null ? _missing(l) : _form(l, state, challenge),
    );
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.login);
    }
  }

  Widget _missing(AppLocalizations l) {
    return AuthPage(
      onBack: _back,
      children: [
        if (_feedback != null) ...[
          AuthMessage(text: authFeedbackText(context, _feedback!)),
          const SizedBox(height: 16),
        ],
        EmptyView(
          message: l.authTwoFaMissing,
          // "Qaytadan kiring": qulf silkinadi (tasdiq "✓" chaqnashi xato holatga zid).
          icon: AppIcons.duoLock,
          action: FilledButton(onPressed: _signInAgain, child: Text(l.authTwoFaSignInAgain)),
        ),
      ],
    );
  }

  Widget _form(AppLocalizations l, LoginState state, TwoFactorChallenge c) {
    final via = c.isTotp ? null : c.otp.deliveryMethod;
    return AuthPage(
      onBack: _back,
      badge: IconBadge(
        icon: c.isTotp ? AppIcons.duoShieldCheck : (via == null ? AppIcons.duoMobile : otpChannelBadgeIcon(via)),
        size: 84,
        // Kod hali tekshirilmagan: qalqon "tayyor!" deb chaqnamaydi.
        motion: c.isTotp ? StateMotion.float : null,
      ),
      title: l.authTwoFaTitle,
      subtitle: _subtitle(l, state, c),
      // Asosiy tugma pastga mahkamlangan (ro'yxatdan o'tish oqimidagidek).
      bottom: TickingBuilder(
        builder: (context, now) {
          if (c.isTotp && (state.totpExpired || state.clock.isExpired(now))) {
            return AppButton(label: l.authTwoFaSignInAgain, onPressed: _signInAgain);
          }
          final inputOn =
              !state.busy && !state.resending && state.clock.blockedIn(now) <= 0 && !state.clock.isExpired(now);
          return AppButton(
            label: l.authTwoFaVerify,
            loading: state.busy,
            onPressed: inputOn && Validators.isOtpCode(_code.text) ? _verify : null,
          );
        },
      ),
      children: [
        TickingBuilder(
          builder: (context, now) {
            if (c.isTotp && (state.totpExpired || state.clock.isExpired(now))) {
              // Authenticator kodi endi o'tmaydi: faqat qaytadan kirish (pastdagi tugma).
              return AuthMessage(text: l.authTwoFaTimedOut);
            }
            final blocked = state.clock.blockedIn(now) > 0;
            final expired = state.clock.isExpired(now);
            final inputOn = !state.busy && !state.resending && !blocked && !expired;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OtpField(controller: _code, enabled: inputOn, hasError: _codeError, onCompleted: (_) => _verify()),
                const SizedBox(height: 14),
                Center(child: OtpStatusLine(clock: state.clock, showExpiry: false)),
                if (_feedback != null) ...[
                  const SizedBox(height: 12),
                  AuthMessage(text: authFeedbackText(context, _feedback!), error: _feedback!.isError),
                ],
                if (!c.isTotp) ...[
                  const SizedBox(height: 18),
                  Center(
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
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
