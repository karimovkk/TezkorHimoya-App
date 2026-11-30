import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Bo'lim boshi (tajriba turlari): fonsiz glif, sarlavha va soni
/// ("Advokatlik faoliyati · 2" — son oxirgi so'zga bo'linmas bo'shliq bilan
/// yopishadi), ostida bir-ikki gap izoh. Ekran o'quvchida — sarlavha.
class MeritSectionHeader extends StatelessWidget {
  const MeritSectionHeader({super.key, required this.image, required this.title, this.count, this.caption = ''});

  final String image;
  final String title;
  final int? count;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final n = count;
    final head = n == null ? title : '$title · $n';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: TintedGlyph(image: image, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: FitText(
                    head,
                    style: theme.textTheme.titleMedium!.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                if (caption.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  FitText(caption, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.4)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
