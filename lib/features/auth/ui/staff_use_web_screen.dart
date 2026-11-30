import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_page.dart';

/// Xodim roli (admin, call-center, ...): ish joyi faqat veb-saytda.
class StaffUseWebScreen extends ConsumerWidget {
  const StaffUseWebScreen({super.key});

  Future<void> _openWeb(BuildContext context) async {
    final failed = AppLocalizations.of(context).commonLinkFailed;
    final ok = await Links.openHttps(Env.webBase);
    if (!ok && context.mounted) showSnack(context, failed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final host = Uri.tryParse(Env.webBase)?.host ?? '';
    return AuthPage(
      centered: true,
      badge: const IconBadge(icon: AppIcons.duoDesktop, size: 84),
      title: l.commonUseWebTitle,
      subtitle: l.authStaffText,
      children: [
        if (host.isNotEmpty) ...[
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(AppIcons.language, size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(host, style: theme.textTheme.titleSmall),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
        ],
        AppButton(label: l.authStaffOpenWeb, icon: AppIcons.openExternal, onPressed: () => _openWeb(context)),
        const SizedBox(height: 10),
        AppButton(
          kind: AppButtonKind.secondary,
          label: l.authSignOut,
          icon: AppIcons.logout,
          onPressed: () => ref.read(sessionProvider.notifier).signOut(),
        ),
      ],
    );
  }
}
