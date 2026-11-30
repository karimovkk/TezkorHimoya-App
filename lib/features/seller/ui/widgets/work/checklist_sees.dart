import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Mijoz ko'radimi: ko'z belgisi va "Mijozga ko'rinadi" / "Faqat siz
/// ko'rasiz" (kulrang, kichik) — yoki "Mijozga: «…»" (band nomi). Nazorat
/// ro'yxati qatorlarida va band tahriri oynasida bir xil (web `ClientSees`).
class ChecklistSees extends StatelessWidget {
  const ChecklistSees({super.key, required this.text, required this.shown});

  factory ChecklistSees.of(AppLocalizations l, bool shown) =>
      ChecklistSees(text: shown ? l.sellerOrdersSeesYes : l.sellerOrdersSeesNo, shown: shown);

  final String text;
  final bool shown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: TintedGlyph(
            icon: shown ? AppIcons.visibility : AppIcons.visibilityOff,
            size: 14,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
        ),
      ],
    );
  }
}
