import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

import 'package:tezkor_himoya_app/features/profile/logic/flow_result.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_controller.dart';
import 'package:tezkor_himoya_app/features/profile/logic/two_factor_status.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/choice_card.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/flow_feedback.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/group_caption.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/info_note.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/ticker_builder.dart';

enum _Action { totp, code, disable }

/// 2FA holati (katta belgi va holat belgisi — ko'k / kulrang) va amallar: yoqilgan bo'lsa —
/// joriy usul va o'chirish (yoki Authenticator'ga o'tish), o'chiq bo'lsa —
/// ikki usul kartasi. Majburiy rollarda o'chirish yo'q, lekin bir martalik
/// koddan TOTP'ga o'tish mumkin.
class TwoFactorIdlePanel extends ConsumerStatefulWidget {
  const TwoFactorIdlePanel({super.key});

  @override
  ConsumerState<TwoFactorIdlePanel> createState() => _TwoFactorIdlePanelState();
}

class _TwoFactorIdlePanelState extends ConsumerState<TwoFactorIdlePanel> {
  _Action? _running;

  Future<void> _run(_Action action) async {
    if (_running != null) return;
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(twoFactorProvider.notifier);
    if (action == _Action.disable) {
      // Pastki oyna (ilova uslubi), qizil ogohlantirish va tugma.
      final ok = await confirmDialog(
        context,
        title: l.profileTfaDisableTitle,
        message: l.profileTfaDisableText,
        confirmLabel: l.profileTfaDisable,
        danger: true,
      );
      if (!ok || !mounted) return;
    }
    setState(() => _running = action);
    final FlowResult result = switch (action) {
      _Action.totp => await ctrl.startTotp(),
      _Action.code => await ctrl.startCode(),
      _Action.disable => await ctrl.disable(),
    };
    if (!mounted) return;
    setState(() => _running = null);
    showFlowResult(context, result, done: action == _Action.disable ? l.profileTfaDisabled : null);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final status = ref.watch(twoFactorStatusProvider);
    final st = ref.watch(twoFactorProvider);
    if (user == null || status == null) return const SizedBox.shrink();

    final on = status.enabled;
    final isTotp = status.method == 'totp';
    // Faqat rolga qarab (core, web `requiresTwoFactor`); `two_factor_required` ga ishonilmaydi.
    final mandatory = user.twoFactorMandatory;
    final busy = _running != null || st.busy;
    const spinner = SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatusHero(on: on),
        if (on) ...[
          const SizedBox(height: 22),
          GroupCaption(title: l.profileTfaCurrentMethod),
          MenuGroup(
            children: [
              MenuTile(
                icon: isTotp ? AppIcons.authenticator : AppIcons.sms,
                title: isTotp ? l.profileTfaMethodTotp : l.profileTfaMethodCode,
                subtitle: isTotp ? l.profileTfaMethodTotpText : l.profileTfaMethodCodeText,
              ),
              if (!mandatory)
                MenuTile(
                  icon: AppIcons.shieldWarning,
                  title: l.profileTfaDisable,
                  destructive: true,
                  trailing: _running == _Action.disable ? spinner : null,
                  onTap: busy ? null : () => _run(_Action.disable),
                )
              else if (!isTotp)
                MenuTile(
                  icon: AppIcons.authenticator,
                  title: l.profileTfaSwitchToTotp,
                  trailing: _running == _Action.totp ? spinner : null,
                  onTap: busy ? null : () => _run(_Action.totp),
                ),
            ],
          ),
          if (mandatory) ...[const SizedBox(height: 12), InfoNote(text: l.profileTfaMandatory, icon: AppIcons.lock)],
        ] else ...[
          if (mandatory) ...[
            const SizedBox(height: 12),
            InfoNote(text: l.profileTfaMandatoryEnable, icon: AppIcons.warning, tone: AppTone.info),
          ],
          const SizedBox(height: 22),
          GroupCaption(title: l.profileTfaChooseMethod),
          ChoiceCard(
            icon: AppIcons.authenticator,
            title: l.profileTfaMethodTotp,
            subtitle: l.profileTfaMethodTotpText,
            badges: [StatusChip(label: l.profileTfaRecommended, tone: AppTone.info, wrap: true)],
            action: true,
            busy: _running == _Action.totp,
            onTap: busy ? null : () => _run(_Action.totp),
          ),
          const SizedBox(height: 10),
          TickerBuilder(
            builder: (context, now) {
              final wait = secondsLeft(st.resendAt, now);
              return ChoiceCard(
                icon: AppIcons.sms,
                title: l.profileTfaMethodCode,
                subtitle: wait > 0 ? l.profileOtpResendIn(formatCountdown(wait)) : l.profileTfaMethodCodeText,
                action: true,
                busy: _running == _Action.code,
                onTap: busy || wait > 0 ? null : () => _run(_Action.code),
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Holat kartasi: katta qalqon belgisi, "Yoqilgan" / "O'chirilgan" va izoh.
class _StatusHero extends StatelessWidget {
  const _StatusHero({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        children: [
          IconBadge(icon: on ? AppIcons.duoShieldCheck : AppIcons.duoLockKey),
          const SizedBox(height: 14),
          // Yoqilgan — ko'k, o'chiq — kulrang (yashil emas).
          StatusChip(
            label: on ? l.profileTfaEnabledBadge : l.profileTfaOff,
            tone: on ? AppTone.info : AppTone.neutral,
            icon: on ? AppIcons.check : null,
            wrap: true,
          ),
          const SizedBox(height: 10),
          Text(
            l.profileTfaDesc,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
}
