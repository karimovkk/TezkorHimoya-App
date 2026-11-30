import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart';

import 'package:tezkor_himoya_app/features/profile/logic/flow_result.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/code_issue_text.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/flow_feedback.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/otp_status_line.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/ticker_builder.dart';

/// Bir martalik kod bilan 2FA ni yoqish (karta): belgi, sarlavha, 6 xonali
/// kod, holat qatori, "Tasdiqlash", "Orqaga" va qayta yuborish. Kod
/// foydalanuvchining OTP kanaliga yuborilgan.
/// XAVFSIZLIK: kod faqat shu maydonda turadi, saqlanmaydi.
class TwoFactorCodePanel extends ConsumerStatefulWidget {
  const TwoFactorCodePanel({super.key});

  @override
  ConsumerState<TwoFactorCodePanel> createState() => _TwoFactorCodePanelState();
}

class _TwoFactorCodePanelState extends ConsumerState<TwoFactorCodePanel> {
  final _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    _code.addListener(_onCode);
  }

  @override
  void dispose() {
    _code
      ..removeListener(_onCode)
      ..dispose();
    super.dispose();
  }

  void _onCode() {
    if (_code.text.isNotEmpty) ref.read(twoFactorProvider.notifier).clearCodeIssue();
    if (mounted) setState(() {});
  }

  /// Muvaffaqiyatda bu panel darhol yopiladi — xabarni [awaitFlowResult] beradi.
  Future<void> _verify() => awaitFlowResult(
        context,
        ref.read(twoFactorProvider.notifier).verifyCode(_code.text.trim()),
        done: AppLocalizations.of(context).profileTfaEnabled,
      );

  Future<void> _resend() async {
    final l = AppLocalizations.of(context);
    final result = await ref.read(twoFactorProvider.notifier).resendCode();
    if (!mounted) return;
    if (result is FlowDone) _code.clear();
    showFlowResult(context, result, done: l.profileOtpResent);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final st = ref.watch(twoFactorProvider);
    final ctrl = ref.read(twoFactorProvider.notifier);
    return TickerBuilder(
      builder: (context, now) {
        final locked = st.expiredAt(now) || st.blockedAt(now);
        final canVerify = !st.busy && !st.resending && !locked && _code.text.trim().length == 6;
        return AppCard(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: IconBadge(icon: AppIcons.duoSms, size: 72)),
              const SizedBox(height: 14),
              Text(l.profileTfaCodeLabel, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
              const SizedBox(height: 18),
              Center(
                // Tor ekranda kataklar sig'ishi uchun kichrayadi.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: OtpField(
                    controller: _code,
                    enabled: !st.busy && !locked,
                    hasError: st.codeIssue != null,
                    onCompleted: (_) => _verify(),
                  ),
                ),
              ),
              if (st.codeIssue != null) ...[
                const SizedBox(height: 10),
                Text(
                  codeIssueText(context, st.codeIssue!),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
                ),
              ],
              const SizedBox(height: 8),
              Center(
                child: OtpStatusLine(now: now, expiresAt: st.expiresAt, blockedUntil: st.blockedUntil, showExpiry: false),
              ),
              const SizedBox(height: 14),
              AppButton(label: l.profileTfaVerify, loading: st.busy, onPressed: canVerify ? _verify : null),
              const SizedBox(height: 4),
              // Joy yetmasa (katta shrift, uzun tarjima) taymer keyingi qatorga o'tadi.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: st.busy ? null : ctrl.reset,
                    icon: const Icon(AppIcons.chevronLeft, size: 18),
                    label: Text(l.commonBack),
                  ),
                  OtpTimer(
                    resendAt: st.resendAt ?? now,
                    onResend: _resend,
                    resendLabel: l.profileOtpResend,
                    waitLabel: l.profileOtpResendIn,
                    busy: st.busy || st.resending,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
