import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_glyphs.dart';

/// Advokat "Tajriba qo'shish"ni «Hammasi» ko'rinishida bossa — qaysi turni
/// qo'shishini so'raydigan oyna. Natija — [ExperienceItem.categoryKind] yoki
/// [ExperienceItem.preAdvocateKind]; null — yopildi.
Future<String?> showExperienceKindSheet(BuildContext context) =>
    showActionSheet<String>(context, builder: (sheet) => const ExperienceKindSheet());

/// Tur tanlash oynasi (2026-11-24 oyna qoidasi): tepada jonli portfel glifi,
/// sarlavha va bir gap; ikki glifli karta (advokatlik faoliyati / oldingi ish
/// joyi) — bosilgani tanlanadi; pastda "Orqaga".
class ExperienceKindSheet extends StatelessWidget {
  const ExperienceKindSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    void pick(String? kind) => Navigator.of(context).pop(kind);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: IconBadge(icon: AppIcons.duoBriefcase, size: ActionSheet.iconSize),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: FitText(l.sellerMeritsKindTitle, textAlign: TextAlign.center, style: SheetTitle.styleOf(theme)),
          ),
          const SizedBox(height: 8),
          FitText(
            l.sellerMeritsKindLead,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant, height: 1.45),
          ),
          const SizedBox(height: 20),
          _KindTile(
            image: MeritGlyphs.medal,
            title: l.sellerMeritsExpCategorySection,
            text: l.sellerMeritsKindCategoryText,
            onTap: () => pick(ExperienceItem.categoryKind),
          ),
          const SizedBox(height: 10),
          _KindTile(
            image: MeritGlyphs.history,
            title: l.sellerMeritsExpPreSection,
            text: l.sellerMeritsKindPreText,
            onTap: () => pick(ExperienceItem.preAdvocateKind),
          ),
          const SizedBox(height: 20),
          WideButton(label: l.commonBack, kind: WideButtonKind.secondary, onPressed: () => pick(null)),
        ],
      ),
    );
  }
}

class _KindTile extends StatelessWidget {
  const _KindTile({required this.image, required this.title, required this.text, required this.onTap});

  final String image;
  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      button: true,
      label: '$title, $text',
      excludeSemantics: true,
      onTap: onTap,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          children: [
            TintedGlyph(image: image, size: 36),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(title, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  FitText(text, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
