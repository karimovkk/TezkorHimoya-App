import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';

import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_card.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_icons.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_labels.dart';

/// Katalogdagi shablon qatori (2026-11-20, soddalashtirilgan): chapda
/// yo'nalishning fonsiz, bir rangli belgisi; nom (2 qatorgacha — sig'masa
/// shrift biroz kichrayadi, baribir sig'masa uchinchi qatorga o'tadi, "…"
/// yo'q) va ostida bitta sokin qator — yo'nalish · til. Rangli chiplar
/// yo'q. Butun karta bosiladi.
class DocTemplateTile extends StatelessWidget {
  const DocTemplateTile({super.key, required this.card, required this.onTap});

  final DocTemplateCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final meta = [
      if (card.category.isNotEmpty) docCategoryLabel(l, card.category),
      if (card.language.isNotEmpty) docLanguageLabel(l, card.language),
    ].join(' · ');
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: docCategoryIcon(card.category), size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Shablon nomi — backend matni, ilova yozuvida.
                LineFitText(
                  serverText(context, card.title),
                  // Uzun nom deyarli o'z o'lchamida qoladi — kerak bo'lsa uchinchi qatorga o'tadi.
                  minScale: 0.92,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, height: 1.3),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  // Eng uzun so'z ham sig'adi ("Административные", ×2 matn) — so'z bo'linmaydi.
                  FitText(meta, minScale: 0.6, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
