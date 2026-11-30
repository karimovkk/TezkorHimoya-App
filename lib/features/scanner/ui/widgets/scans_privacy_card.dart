import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// "Skanerlarim" tepasidagi maxfiylik eslatmasi ("Uchrashuv yozuvlari"dagi
/// kabi): skanerlar faqat shu telefonda, ilova o'chirilsa yo'qoladi —
/// keraklisini "Ulashish" orqali saqlash.
class ScansPrivacyCard extends StatelessWidget {
  const ScansPrivacyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconTile(icon: AppIcons.lock, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(l.scannerPrivacy, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.35)),
                const SizedBox(height: 4),
                Text(
                  l.scannerPrivacyKeep,
                  style: text.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
