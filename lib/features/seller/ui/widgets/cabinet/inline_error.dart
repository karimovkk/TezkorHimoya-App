import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';

/// Karta ichidagi ixcham xato holati: belgi, matn va "Qayta urinish".
class InlineError extends StatelessWidget {
  const InlineError({super.key, required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      children: [
        Icon(AppIcons.warning, size: 20, color: cs.error),
        const SizedBox(width: 10),
        Expanded(
          child: Text(errorText(context, error), style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
        ),
        TextButton(onPressed: onRetry, child: Text(AppLocalizations.of(context).commonRetry)),
      ],
    );
  }
}
