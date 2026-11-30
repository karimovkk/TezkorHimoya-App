import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_notice_box.dart';

/// Savolga javob olinmadi (tarmoq yoki server xatosi) — "Qayta urinish".
class AiFailureTile extends StatelessWidget {
  const AiFailureTile({super.key, required this.error, required this.onRetry});

  final Object? error;

  /// null — boshqa savol yuborilayotgan paytda.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final fg = AppTone.danger.colors(theme.colorScheme).$2;
    final detail = errorText(context, error);
    return AiNoticeBox(
      tone: AppTone.danger,
      icon: AppIcons.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.aiNotSent, style: theme.textTheme.titleSmall?.copyWith(color: fg)),
          if (detail.isNotEmpty) ...[const SizedBox(height: 2), Text(detail)],
          const SizedBox(height: 6),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: fg,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 36),
            ),
            onPressed: onRetry,
            icon: const Icon(AppIcons.refresh, size: 18),
            label: Text(l.commonRetry),
          ),
        ],
      ),
    );
  }
}
