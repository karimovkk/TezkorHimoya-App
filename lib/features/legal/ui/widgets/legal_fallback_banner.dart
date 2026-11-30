import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/ui/widgets/legal_doc_label.dart';

/// Ko'ruvchi sarlavhasi ostidagi tinch qator: so'ralgan tilga tarjima hali
/// e'lon qilinmagan — hujjat o'zbek tilida ("Hujjat o'zbek tilida
/// ko'rsatilmoqda: ruscha tarjimasi …"). Sarlavha bilan bir rangda, rangli
/// banner emas; matn o'raladi.
class LegalFallbackBanner extends StatelessWidget {
  const LegalFallbackBanner({super.key, required this.doc});

  final ConsentDoc doc;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: cs.outlineVariant)),
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.6,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(AppIcons.translate, size: 18, color: cs.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.legalFallbackNote(legalFallbackLanguage(l, doc)),
                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
