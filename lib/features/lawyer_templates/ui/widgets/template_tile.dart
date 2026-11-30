import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_card.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/ui/widgets/template_labels.dart';

/// Kutubxonadagi shablon: chapda fonsiz hujjat belgisi, nom (ilova yozuvida,
/// o'raladi — "…" yo'q), ostida yo'nalish, til va "DOCX". Karta bosilsa —
/// asl fayl hujjat ko'ruvchisida ("Ulashish" bilan). Ochilayotganda belgi
/// o'rnida aylana.
class TemplateTile extends StatelessWidget {
  const TemplateTile({super.key, required this.card, required this.onOpen, this.opening = false});

  final TemplateCard card;
  final VoidCallback onOpen;
  final bool opening;

  static const glyphSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final meta = [
      if (card.category.isNotEmpty) TemplateLabels.category(l, card.category),
      TemplateLabels.language(l, card.language),
      if (card.hasSourceFile) l.lawyerTemplatesDocx,
    ];
    final glyph = SizedBox.square(
      dimension: glyphSize,
      child: opening
          ? Center(
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4, semanticsLabel: l.lawyerTemplatesOpening),
              ),
            )
          : const IconTile(icon: AppIcons.document, size: glyphSize),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FitText(
          serverText(context, card.title),
          minScale: 0.7,
          style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600, height: 1.3),
        ),
        const SizedBox(height: 4),
        RecMetaText(meta, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );
    return AppCard(
      onTap: opening ? null : onOpen,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      child: LayoutBuilder(
        builder: (context, c) {
          // Tor joyda (katta matn): belgi tepada, matn butun enida — uzun
          // so'z ("Административные") ham bo'linmaydi.
          final textWidth = c.maxWidth - glyphSize - 12;
          final compact = textWidth < 11 * MediaQuery.textScalerOf(context).scale(14);
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [glyph, const SizedBox(height: 6), details],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              glyph,
              const SizedBox(width: 12),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }
}
