import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_settings.dart';
import 'package:tezkor_himoya_app/features/profile/logic/otp_change_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/bottom_action_bar.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/choice_card.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/code_issue_text.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/group_caption.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/info_note.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/otp_change_code_panel.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/otp_method_label.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/ticker_builder.dart';

/// OTP kanali: joriy usul kartasi (yashirilgan raqam bilan), mavjud usullar
/// (tanlov doirali kartalar) va pastda "Tasdiqlash kodini yuborish". Faqat
/// `available == true` usullar ko'rsatiladi; tanlov kod tasdiqlanmaguncha
/// lokal o'zgarmaydi.
class OtpChannelBody extends ConsumerWidget {
  const OtpChannelBody({super.key, required this.settings});

  final OtpDeliverySettings settings;

  Future<void> _send(WidgetRef ref, OtpDeliveryMethod method) => ref
      .read(otpChangeProvider.notifier)
      .send(method, language: otpLanguageOf(ref.read(langCodeProvider)), fallbackPhone: settings.phone);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final st = ref.watch(otpChangeProvider);
    final ctrl = ref.read(otpChangeProvider.notifier);

    if (st.isOpen) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) ctrl.close();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [FadeSlideIn(child: OtpChangeCodePanel(fallbackPhone: settings.phone))],
        ),
      );
    }

    final selected = settings.selectedMethod;
    final available = settings.availableMethods;
    final pick = st.pick ?? selected;
    final changing = pick != selected;

    return Column(
      children: [
        Expanded(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              FadeSlideIn(
                child: AppCard(
                  child: Row(
                    children: [
                      IconTile(icon: otpMethodIcon(selected), size: 48, selected: true),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.profileOtpChannelCurrent,
                              style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                            ),
                            const SizedBox(height: 2),
                            Text(otpMethodName(l, selected), style: theme.textTheme.titleSmall),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(AppIcons.phoneField, size: 14, color: cs.onSurfaceVariant),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    settings.phone.isEmpty ? '—' : maskUzPhone(settings.phone),
                                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              FadeSlideIn(
                delay: const Duration(milliseconds: 40),
                child: GroupCaption(title: l.profileOtpChannelChoose, lead: l.profileOtpChannelDesc),
              ),
              if (available.isEmpty)
                FadeSlideIn(
                  delay: const Duration(milliseconds: 80),
                  child: InfoNote(text: l.profileOtpChannelNoOther, tone: AppTone.neutral),
                )
              else
                for (final (i, m) in available.indexed) ...[
                  if (i > 0) const SizedBox(height: 10),
                  FadeSlideIn(
                    delay: Duration(milliseconds: 40 * math.min(i + 2, 6)),
                    child: ChoiceCard(
                      icon: otpMethodIcon(m),
                      title: otpMethodName(l, m),
                      subtitle: otpMethodDesc(l, m),
                      selected: m == pick,
                      badges: [
                        // Joriy — ko'k, standart — kulrang (yashil emas).
                        if (m == selected)
                          StatusChip(label: l.profileOtpChannelCurrentBadge, tone: AppTone.info, wrap: true)
                        else if (m == settings.defaultMethod)
                          StatusChip(label: l.profileOtpChannelDefaultBadge, tone: AppTone.neutral, wrap: true),
                      ],
                      onTap: st.sending ? null : () => ctrl.choose(m),
                    ),
                  ),
                ],
              if (st.cardIssue != null) ...[
                const SizedBox(height: 12),
                InfoNote(text: codeIssueText(context, st.cardIssue!), icon: AppIcons.warning, tone: AppTone.danger),
              ],
            ],
          ),
        ),
        BottomActionBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TickerBuilder(
                builder: (context, now) {
                  final wait = secondsLeft(st.resendAt, now);
                  return AppButton(
                    label: wait > 0 ? l.profileOtpResendIn(formatCountdown(wait)) : l.profileOtpChannelSend,
                    loading: st.sending,
                    onPressed: changing && !st.sending && wait == 0 ? () => _send(ref, pick) : null,
                  );
                },
              ),
              if (!changing && available.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l.profileOtpChannelPickOther,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
