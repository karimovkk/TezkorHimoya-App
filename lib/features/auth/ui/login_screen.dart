import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/validators.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_logo.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/phone_field.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_notice_controller.dart';
import 'package:tezkor_himoya_app/features/auth/logic/login_controller.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_feedback_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_message.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/language_switch.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/or_divider.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/ticking_builder.dart';

/// Kirish: telefon + parol. 2FA kerak bo'lsa kod ekrani ochiladi.
///
/// Dizayn (2026-11-14, foydalanuvchi tanlovi — "markazlashgan"): logo va
/// "Tezkor Himoya" yozuvi tepada o'rtada (xush kelibsiz sahifasidan Hero bilan
/// uchib keladi), sarlavha, telefon va parol, til tanlagich + "Parolni
/// unutdingizmi?", asosiy tugma, "yoki" ajratgichi va "Hisob yaratish".
///
/// 2026-11-18: sahifa xush kelibsiz sahifasi ustida ochiladi — tepada
/// "orqaga" tugmasi (tizim "orqaga"si va iOS surishi ham) unga qaytaradi.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  /// Forma ustidagi xato (maydonga tegishli bo'lmagan).
  AuthFeedback? _banner;
  String? _phoneError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _phone.addListener(_clearFieldErrors);
    _password.addListener(_clearFieldErrors);
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _clearFieldErrors() {
    if (_phoneError != null || _passwordError != null) {
      setState(() {
        _phoneError = null;
        _passwordError = null;
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _banner = null;
      _phoneError = null;
      _passwordError = null;
    });
    if (!(_form.currentState?.validate() ?? false)) return;
    ref.read(authNoticeProvider.notifier).clear();
    final feedback = await ref
        .read(loginControllerProvider.notifier)
        .submit(phone: _phone.text, password: _password.text);
    if (!mounted) return;
    if (feedback == null) {
      // 2FA kerak: kod ekrani (challenge controllerda, URL'da emas).
      if (ref.read(loginControllerProvider).challenge != null) context.push(Routes.twoFactor);
      return;
    }
    _show(feedback);
  }

  void _show(AuthFeedback f) {
    final l = AppLocalizations.of(context);
    switch (f.kind) {
      case AuthFeedbackKind.wrongCredentials:
        setState(() => _passwordError = l.authLoginFailed);
      case AuthFeedbackKind.validation:
        final fields = fieldErrorsOf(f.error, Localizations.localeOf(context).languageCode);
        setState(() {
          _phoneError = fields['phone'];
          _passwordError = fields['password'] ?? (fields['phone'] == null ? l.authLoginFailed : null);
        });
      default:
        setState(() => _banner = f);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(loginControllerProvider);
    final notice = ref.watch(authNoticeProvider);
    final noticeText = switch (notice?.kind) {
      AuthNoticeKind.loginRequired => l.authLoginRequired,
      AuthNoticeKind.accountCreated => l.authAccountCreated,
      AuthNoticeKind.phoneExists => l.authPhoneExists,
      _ => null,
    };
    final busy = state.busy;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      // Orqaga — xush kelibsiz sahifasiga (ostida turgan bo'lsa).
      appBar: AppBar(backgroundColor: theme.colorScheme.surface, toolbarHeight: 52),
      body: SafeArea(
        top: false,
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: Hero(tag: BrandHero.mark, child: AppLogo(height: 76))),
                      const SizedBox(height: 12),
                      const Center(child: Hero(tag: BrandHero.wordmark, child: AppLogo.wordmark(height: 20))),
                      const SizedBox(height: 32),
                      Text(l.authLoginHeadline, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      Text(l.authLoginSubtitle, style: muted, textAlign: TextAlign.center),
                      const SizedBox(height: 28),
                      if (noticeText != null) ...[
                        AuthMessage(text: noticeText, error: false),
                        const SizedBox(height: 16),
                      ],
                      if (_banner != null) ...[
                        AuthMessage(text: authFeedbackText(context, _banner!)),
                        const SizedBox(height: 16),
                      ],
                      PhoneField(
                        controller: _phone,
                        errorText: _phoneError,
                        enabled: !busy,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 14),
                      PasswordField(
                        controller: _password,
                        label: l.commonPassword,
                        errorText: _passwordError,
                        validator: (v) => Validators.required(l, v),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                      ),
                      // Chapda til tanlagich, o'ngda "Parolni unutdingizmi?".
                      Row(
                        children: [
                          LanguageSwitch(enabled: !busy),
                          const SizedBox(width: 8),
                          // Joy yetmasa ikki qatorga o'tadi — hech qachon toshmaydi.
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton(
                                onPressed: busy ? null : () => context.push(Routes.forgot),
                                child: Text(l.authForgotPassword, textAlign: TextAlign.end),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      TickingBuilder(
                        active: state.lockLeft(DateTime.now()) > 0,
                        builder: (context, now) {
                          final left = state.lockLeft(now);
                          return AppButton(
                            label: left > 0 ? l.authRetryIn(left) : l.commonContinue,
                            loading: busy,
                            onPressed: left > 0 ? null : _submit,
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      OrDivider(label: l.authOr),
                      const SizedBox(height: 24),
                      AppButton(
                        kind: AppButtonKind.secondary,
                        label: l.authCreateAccount,
                        onPressed: busy ? null : () => context.go(Routes.register),
                      ),
                      const SizedBox(height: 24),
                      Text(l.authLoginNote, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
