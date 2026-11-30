import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/support/ui/widgets/support_bottom_bar.dart';

/// Suhbat bu foydalanuvchiniki emas: faqat ko'rish (yozish qatori o'rniga).
class SupportReadOnlyBar extends StatelessWidget {
  const SupportReadOnlyBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return SupportBottomBar(
      child: Row(
        children: [
          Icon(AppIcons.lock, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).supportReadOnly,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
