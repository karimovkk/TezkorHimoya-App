import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/area_services.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/category_glyph.dart';

/// Yo'nalishdagi bitta xizmat: chapda yo'nalish belgisi (fonsiz, bir rangli),
/// nomi (backend matni — ilova yozuvida; katalogda tarjimasi bo'lsa — u),
/// ostida mutaxassislar soni yoki — hech kim taklif qilmagan katalog
/// xizmatida — "Mutaxassisni Tezkor Himoya tanlaydi" ("0 ta mutaxassis"
/// yozilmaydi), o'ngda o'q. Bosilsa — xizmat sahifasi (faqat ma'lumot). Nom
/// "…" bilan kesilmaydi.
class AreaServiceTile extends StatelessWidget {
  const AreaServiceTile({super.key, required this.item, required this.image, required this.icon, required this.onTap});

  final AreaService item;

  /// Yo'nalish belgisi rasmi va (rasm yuklanmasa) Phosphor belgisi.
  final String image;
  final IconData icon;
  final VoidCallback onTap;

  /// Ko'rsatiladigan nom: katalogdagi tarjima (lotin interfeysda
  /// `title_uz_latn`, kirillda `title_uz_cyrl`, ruschada `title_ru`;
  /// inglizchada — web kabi lotin), bo'lmasa backend nomi — ilova yozuvida.
  static String titleOf(BuildContext context, AreaService item) {
    final c = item.catalog;
    if (c == null) return serverText(context, item.service.title);
    return catalogTitle(Localizations.localeOf(context), c);
  }

  /// [CatalogService] nomi [locale] da (web `serviceTitle` qoidasi).
  static String catalogTitle(Locale locale, CatalogService c) => serverI18nFor(locale, {
    'uz_latn': c.titleUzLatn,
    'uz_cyrl': c.titleUzCyrl,
    'ru': c.titleRu,
    'en': c.titleUzLatn,
  }, c.title);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return Semantics(
      button: true,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        child: Row(
          children: [
            CategoryGlyph(image: image, icon: icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleOf(context, item),
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, height: 1.25),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    key: ValueKey(item.autoPick ? 'service-auto-pick' : 'service-sellers'),
                    children: [
                      Icon(AppIcons.people, size: 14, color: cs.onSurfaceVariant),
                      const SizedBox(width: 4),
                      // Tor ekran va katta matnda uzun so'z ("Мутахассисни",
                      // "Специалистов:") bo'linmaydi — shrift kichrayadi.
                      Flexible(
                        child: FitText(
                          item.autoPick ? l.lawyersCatalogAutoPick : l.lawyersCount(item.sellers),
                          style: muted ?? const TextStyle(),
                          minScale: 0.6,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(AppIcons.chevronRight, size: 20, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
