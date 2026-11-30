import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_notice_controller.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/auth_page.dart';

/// Eski (tokensiz) ro'yxatdan o'tish javobi: ariza adminga yuborildi.
/// Hozirgi backend advokat/yuristga ham token beradi va ular cheklangan
/// kabinetga kiradi — bu sahifa faqat eski javob uchun.
class PendingApprovalScreen extends ConsumerWidget {
  const PendingApprovalScreen({super.key});

  void _toLogin(BuildContext context, WidgetRef ref) {
    ref.read(authNoticeProvider.notifier).clear();
    context.go(Routes.login);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notice = ref.watch(authNoticeProvider);
    final lang = Localizations.localeOf(context).languageCode;
    // Server matni faqat o'zbekcha: boshqa tillarda ilovaning o'z matni.
    final serverMessage = notice?.kind == AuthNoticeKind.pending && lang == 'uz'
        ? serverText(context, notice!.message.trim())
        : '';
    return AuthPage(
      centered: true,
      badge: const IconBadge(icon: AppIcons.duoHourglass, size: 84),
      title: l.authPendingTitle,
      subtitle: serverMessage.isNotEmpty ? serverMessage : null,
      children: [
        Text(
          l.authPendingHint,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        AppButton(label: l.authPendingToLogin, icon: AppIcons.signIn, onPressed: () => _toLogin(context, ref)),
      ],
    );
  }
}
