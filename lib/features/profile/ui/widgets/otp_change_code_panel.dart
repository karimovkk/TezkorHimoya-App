import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_timer.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';
import 'package:tezkor_himoya_app/features/profile/logic/flow_result.dart';
import 'package:tezkor_himoya_app/features/profile/logic/otp_change_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/code_issue_text.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/otp_method_label.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/otp_status_line.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/ticker_builder.dart';

/// Yangi OTP kanalini tasdiqlash (karta): kanal belgisi, kod qayerga
/// yuborilgani, 6 xonali kod, holat qatori, "Tasdiqlash", "Bekor qilish" va
/// qayta yuborish. Muvaffaqiyatdan keyin — yashil belgi va "Tayyor".
/// XAVFSIZLIK: kod faqat maydonda, ID faqat xotirada turadi.
class OtpChangeCodePanel extends ConsumerStatefulWidget {
  const OtpChangeCodePanel({super.key, required this.fallbackPhone});

  /// Sozlamalardagi raqam (server javobida raqam bo'lmasa).
  final String fallbackPhone;

  @override
  ConsumerState<OtpChangeCodePanel> createState() => _OtpChangeCodePanelState();
}

class _OtpChangeCodePanelState extends ConsumerState<OtpChangeCodePanel> {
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
    if (_code.text.isNotEmpty) ref.read(otpChangeProvider.notifier).clearCodeIssue();
    if (mounted) setState(() {});
  }

  Future<void> _verify() async {
    final ctrl = ref.read(otpChangeProvider.notifier);
    final result = await ctrl.verify(_code.text.trim());
    if (!mounted) return;
    final st = ref.read(otpChangeProvider);
    // Ishlatilgan yoki muddati o'tgan kod maydonda qolmaydi.
    if (result is FlowDone || st.needsNewCodeAt(DateTime.now())) _code.clear();
  }

  Future<void> _resend() async {
    final st = ref.read(otpChangeProvider);
    final method = st.pending;
    if (method == null) return;
    final l = AppLocalizations.of(context);
    final result = await ref
        .read(otpChangeProvider.notifier)
        .send(
          method,
          language: otpLanguageOf(ref.read(langCodeProvider)),
          fallbackPhone: widget.fallbackPhone,
          again: true,
        );
    if (!mounted) return;
    if (result is FlowDone) {
      _code.clear();
      showSnack(context, l.profileOtpResent);
    }
  }

  Future<void> _openBot(String link) async {
    final ok = await Links.openTelegram(link);
    if (!ok && mounted) showSnack(context, AppLocalizations.of(context).commonLinkFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final st = ref.watch(otpChangeProvider);
    final ctrl = ref.read(otpChangeProvider.notifier);
    final method = st.pending;
    if (method == null) return const SizedBox.shrink();

    final done = st.done;
    if (done != null) {
      final name = otpMethodName(l, done);
      return AppCard(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: ProcessBadge(size: 88)),
            const SizedBox(height: 16),
            Text(l.profileOtpChannelSuccessTitle, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              l.profileOtpChannelSuccess(name),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            AppButton(label: l.commonDone, onPressed: ctrl.close),
          ],
        ),
      );
    }

    return TickerBuilder(
      builder: (context, now) {
        final needNew = st.needsNewCodeAt(now);
        final blocked = st.blockedAt(now);
        final canConfirm = !st.verifying && !st.resending && !blocked && !needNew && _code.text.trim().length == 6;
        return AppCard(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: IconBadge(icon: otpMethodBadgeIcon(method), size: 72)),
              const SizedBox(height: 14),
              Text(l.profileOtpChannelModalTitle, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                otpSentText(l, method, maskUzPhone(st.phone)),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
              ),
              if (method == OtpDeliveryMethod.telegramBot && st.telegramLink.isNotEmpty && !needNew) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    backgroundColor: cs.primary.withValues(alpha: 0.1),
                    foregroundColor: cs.primary,
                  ),
                  onPressed: () => _openBot(st.telegramLink),
                  icon: const Icon(AppIcons.telegram, size: 20),
                  label: Text(l.profileOtpChannelOpenBot),
                ),
              ],
              if (!st.dead) ...[
                const SizedBox(height: 18),
                Text(l.profileOtpChannelCodeLabel, textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                Center(
                  // Tor ekranda kataklar sig'ishi uchun kichrayadi.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: OtpField(
                      controller: _code,
                      enabled: !st.verifying && !st.resending && !needNew && !blocked,
                      hasError: st.codeIssue != null,
                      onCompleted: (_) => _verify(),
                    ),
                  ),
                ),
              ],
              if (st.codeIssue != null) ...[
                const SizedBox(height: 10),
                Text(
                  codeIssueText(context, st.codeIssue!),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
                ),
              ],
              if (!st.dead) ...[
                const SizedBox(height: 8),
                Center(
                  child: OtpStatusLine(now: now, expiresAt: st.expiresAt, blockedUntil: st.blockedUntil),
                ),
              ],
              const SizedBox(height: 14),
              if (needNew)
                AppButton(
                  label: l.profileOtpNewCode,
                  loading: st.resending,
                  onPressed: st.resending || st.resendWaitAt(now) ? null : _resend,
                )
              else
                AppButton(
                  label: l.profileOtpChannelConfirm,
                  loading: st.verifying,
                  onPressed: canConfirm ? _verify : null,
                ),
              const SizedBox(height: 4),
              // Joy yetmasa (katta shrift, uzun tarjima) taymer keyingi qatorga o'tadi.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(onPressed: st.verifying ? null : ctrl.close, child: Text(l.commonCancel)),
                  if (!needNew)
                    OtpTimer(
                      resendAt: st.resendAt ?? now,
                      onResend: _resend,
                      resendLabel: l.profileOtpResend,
                      waitLabel: l.profileOtpResendIn,
                      busy: st.resending || st.verifying,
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
