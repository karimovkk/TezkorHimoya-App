import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';

/// Xato holati: jonli belgi ([IconBadge]; internet yo'q — kulrang Wi-Fi
/// signal izlaydi va "aloqa topilmadi" chizig'i tortiladi, boshqa xato —
/// qizil ogohlantirish silkinadi), matn va "Qayta urinish" tugmasi. Internet
/// yo'q bo'lsa — "Internet aloqasi yo'q" sarlavhasi va telefon interneti
/// haqida tushuntirish ("server" so'zisiz). Yumshoq paydo bo'ladi.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry, this.codes, this.motion});

  final Object? error;
  final VoidCallback? onRetry;

  /// Ekranning o'z xato kodlari tarjimasi.
  final Map<String, String>? codes;

  /// Jadvaldagi harakat o'rniga boshqasi (odatda kerak emas).
  final StateMotion? motion;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offline = error is ApiError && (error as ApiError).isNetwork;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: FadeSlideIn(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBadge(
                icon: offline ? AppIcons.duoOffline : AppIcons.duoWarning,
                color: offline ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.error,
                size: EmptyView.badgeSize,
                motion: motion,
              ),
              const SizedBox(height: EmptyView.badgeGap),
              // Internet yo'q (2026-11-20, foydalanuvchi: "ayb serverda emas — mijozning
              // interneti o'chiq; «server» so'zi ishlatilmasin"): sarlavha va tushuntirish.
              if (offline) ...[
                Text(
                  l.commonOfflineTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
              ],
              Text(
                errorText(context, error, codes: codes),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(AppIcons.refresh, size: 18),
                  label: Text(l.commonRetry),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
