import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/profile/logic/two_factor_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/app_lock_section.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/group_caption.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/motion.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/totp_setup_panel.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/two_factor_code_panel.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/two_factor_idle_panel.dart';

/// Xavfsizlik: avval ilova qulfi (PIN-kod, Face ID / Touch ID / barmoq izi,
/// avtomatik qulflash — `AppLockSection`, 2026-11-20), keyin ikki bosqichli
/// himoya (2FA; holat `/auth/me` dan — `two_factor_enabled`,
/// `two_factor_method`, alohida GET yo'q), kirish sozlamalari va hisob
/// jurnallari («Xavfsizlik hodisalari», «Hisob faolligi» — 2026-11-23). Ikkala rol
/// uchun umumiy. 2FA bosqichlari (holat → kod → Authenticator) yumshoq
/// almashadi; kod kiritilayotganda qulf guruhi yig'iladi.
class SecurityScreen extends ConsumerWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final st = ref.watch(twoFactorProvider);
    final totp = st.totp;
    final (Object stage, Widget panel) = switch (st.stage) {
      TwoFactorStage.code => (TwoFactorStage.code, const TwoFactorCodePanel()),
      TwoFactorStage.totp when totp != null => (TwoFactorStage.totp, TotpSetupPanel(setup: totp)),
      _ => (TwoFactorStage.idle, const TwoFactorIdlePanel()),
    };
    final idle = stage == TwoFactorStage.idle;
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: Text(l.securityTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // "Harakatni kamaytirish"da AnimatedSize yo'q (nol davomiylikda u o'z joylashuvi ichida qayta chiziladi).
          _Sized(
            duration: motionOf(context, const Duration(milliseconds: 240)),
            child: idle
                ? const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FadeSlideIn(child: AppLockSection()),
                      SizedBox(height: 22),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
          FadeSlideIn(
            delay: const Duration(milliseconds: 60),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GroupCaption(title: l.profileTfaTitle),
                AnimatedSwitcher(
                  duration: motionOf(context, const Duration(milliseconds: 240)),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(a),
                      child: child,
                    ),
                  ),
                  layoutBuilder: (current, previous) =>
                      Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                  child: KeyedSubtree(key: ValueKey(stage), child: panel),
                ),
              ],
            ),
          ),
          if (idle) ...[
            const SizedBox(height: 22),
            FadeSlideIn(
              delay: const Duration(milliseconds: 120),
              child: MenuGroup(
                title: l.profileSecuritySignIn,
                children: [
                  MenuTile(
                    icon: AppIcons.sms,
                    title: l.profileMenuOtpChannel,
                    onTap: () => context.push(Routes.settingsOtpChannel),
                  ),
                  MenuTile(
                    icon: AppIcons.devices,
                    title: l.profileMenuSessions,
                    onTap: () => context.push(Routes.settingsSessions),
                  ),
                ],
              ),
            ),
            // «Hisob tarixi» (Xavfsizlik hodisalari, Hisob faolligi) — egasi, 2026-11-28: "kerak emas, umuman ko'rinmasin".
          ],
        ],
      ),
    );
  }
}

/// Balandlik o'zgarishi silliq; "Harakatni kamaytirish"da — darhol (AnimatedSize'siz).
class _Sized extends StatelessWidget {
  const _Sized({required this.duration, required this.child});

  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => duration == Duration.zero
      ? child
      : AnimatedSize(duration: duration, alignment: Alignment.topCenter, child: child);
}
