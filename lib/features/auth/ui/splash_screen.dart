import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/features/auth/ui/widgets/logo_intro.dart';

/// Ilova ochilganda: oq fonda logo bo'laklardan yig'iladi (kirish
/// animatsiyasi). Animatsiya tugagach router kerakli sahifaga o'tadi. Sessiya
/// hali tiklanmagan bo'lsa — kichik aylana; `/auth/me` ni olib bo'lmasa
/// (internet yo'q) — xato va "Qayta urinish".
///
/// Fon temadan qat'i nazar oq, shuning uchun ekran yorug' temada chiziladi.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final introDone = ref.watch(introDoneProvider);
    final error = ref.watch(sessionProvider.select((s) => s.bootError));
    return Theme(
      data: AppTheme.light(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: AppColors.introBackground,
          body: SafeArea(
            child: Stack(
              children: [
                Center(child: LogoIntro(onFinished: () => ref.read(introDoneProvider.notifier).done())),
                if (introDone)
                  Align(
                    alignment: const Alignment(0, 0.72),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: error == null ? const _Waiting() : _BootError(error: error),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.6));
}

class _BootError extends ConsumerWidget {
  const _BootError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final offline = error is ApiError && (error as ApiError).isNetwork;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Internet yo'q (2026-11-20): sarlavha va telefon interneti haqida tushuntirish ("server"siz).
        if (offline) ...[
          Text(
            AppLocalizations.of(context).commonOfflineTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
        ],
        Text(errorText(context, error), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => ref.read(sessionProvider.notifier).retryBootstrap(),
          child: Text(AppLocalizations.of(context).commonRetry),
        ),
      ],
    );
  }
}
