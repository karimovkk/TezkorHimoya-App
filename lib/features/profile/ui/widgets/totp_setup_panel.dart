import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/totp_setup.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/code_issue_text.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/flow_feedback.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/qr_image.dart';

/// Authenticator ilovasini ulash (karta): QR (ko'rsatib bo'lsa, oq quti
/// ichida), "ilovada ochish" (`otpauth://`), kalit (nusxa olish) va
/// ilovadagi 6 xonali kod.
/// XAVFSIZLIK: kalit va kod saqlanmaydi, log qilinmaydi.
class TotpSetupPanel extends ConsumerStatefulWidget {
  const TotpSetupPanel({super.key, required this.setup});

  final TotpSetup setup;

  @override
  ConsumerState<TotpSetupPanel> createState() => _TotpSetupPanelState();
}

class _TotpSetupPanelState extends ConsumerState<TotpSetupPanel> {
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
        ref.read(twoFactorProvider.notifier).verifyTotp(_code.text.trim()),
        done: AppLocalizations.of(context).profileTfaEnabled,
      );

  Future<void> _openInApp() async {
    final ok = await Links.openOtpAuth(widget.setup.otpauthUrl);
    if (!ok && mounted) showSnack(context, AppLocalizations.of(context).commonLinkFailed);
  }

  Future<void> _copySecret() async {
    await Clipboard.setData(ClipboardData(text: widget.setup.secret));
    if (mounted) showSnack(context, AppLocalizations.of(context).commonCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final st = ref.watch(twoFactorProvider);
    final setup = widget.setup;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    final canVerify = !st.busy && _code.text.trim().length == 6;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: AppIcons.authenticator, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.profileTfaTotpSetupTitle, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(l.profileTfaScanHint, style: muted),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: QrImage(
              source: setup.qrCode,
              size: 176,
              semanticLabel: l.profileTfaTotpSetupTitle,
              fallback: Text(l.profileTfaQrUnavailable, style: muted, textAlign: TextAlign.center),
              // QR har doim oq fonda (qorong'i temada ham skanerlansin).
              frame: (qr) => DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.light.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: Padding(padding: const EdgeInsets.all(10), child: qr),
              ),
            ),
          ),
          if (setup.otpauthUrl.isNotEmpty) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 46),
                backgroundColor: cs.primary.withValues(alpha: 0.1),
                foregroundColor: cs.primary,
              ),
              onPressed: _openInApp,
              icon: const Icon(AppIcons.openExternal, size: 18),
              label: Text(l.profileTfaOpenInApp),
            ),
          ],
          if (setup.secret.isNotEmpty) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.profileTfaSecretLabel, style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                          const SizedBox(height: 2),
                          SelectableText(
                            setup.secret,
                            style: theme.textTheme.titleMedium?.copyWith(letterSpacing: 1.6),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l.commonCopy,
                      onPressed: _copySecret,
                      icon: Icon(AppIcons.copy, size: 20, color: cs.primary),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(l.profileTfaTotpCodeLabel, textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          Center(
            // Tor ekranda kataklar sig'ishi uchun kichrayadi.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: OtpField(
                controller: _code,
                autofocus: false,
                enabled: !st.busy,
                hasError: st.codeIssue != null,
                onCompleted: (_) => _verify(),
                // Kod autentifikator ilovasidan — SMS kelmaydi.
                smsAutofill: false,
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
          const SizedBox(height: 16),
          AppButton(label: l.profileTfaVerify, loading: st.busy, onPressed: canVerify ? _verify : null),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: st.busy ? null : ref.read(twoFactorProvider.notifier).reset,
              icon: const Icon(AppIcons.chevronLeft, size: 18),
              label: Text(l.commonBack),
            ),
          ),
        ],
      ),
    );
  }
}
