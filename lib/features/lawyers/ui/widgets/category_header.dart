import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';

import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/category_glyph.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/expandable_text.dart';

/// Tanlangan yo'nalish (kategoriya) boshi: kartadagi belgi (fonsiz, bir
/// rangli), nomi va backenddagi qisqa tavsifi — foydalanuvchi qayerdaligini
/// va bu yo'nalishga nimalar kirishini darhol ko'radi. Tavsif uzun bo'lsa
/// ikki qator, "Batafsil o'qish" bilan ochiladi.
///
/// Matnlar chaqiruvchidan tayyor (backend matni — `serverText` bilan).
class CategoryHeader extends StatelessWidget {
  const CategoryHeader({
    super.key,
    required this.title,
    required this.description,
    required this.image,
    required this.icon,
  });

  final String title;
  final String description;
  final String image;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: CategoryGlyph(image: image, icon: icon, width: 50, height: 40),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  ExpandableText(
                    description,
                    maxLines: 2,
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.45),
                  ),
                ] else
                  const SizedBox(height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
