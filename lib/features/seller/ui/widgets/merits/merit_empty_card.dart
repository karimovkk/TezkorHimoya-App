import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Bo'sh holat kartasi (2026-11-24: "yolg'iz suzib yurgan matn yo'q"): oq
/// karta ichida jonli glif ([IconBadge] — fonsiz, ma'nosiga mos harakat),
/// sarlavha va bir-ikki gap. [compact] — bo'lim ichidagi kichik karta
/// (glif chapda, matn o'ngda). [glyphs] — jonli belgi o'rnida bir qator
/// gliflar (masalan, yutuq qo'shiladigan to'rt bosqich): sahifa boshidagi
/// glif takrorlanmaydi.
class MeritEmptyCard extends StatelessWidget {
  const MeritEmptyCard({
    super.key,
    required this.icon,
    required this.title,
    this.text = '',
    this.compact = false,
    this.glyphs = const [],
  });

  final IconData icon;
  final String title;
  final String text;
  final bool compact;
  final List<String> glyphs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final titleStyle = (compact ? theme.textTheme.titleSmall : theme.textTheme.titleMedium)!.copyWith(
      fontWeight: FontWeight.w700,
    );
    final textStyle = theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant, height: 1.4);
    if (compact) {
      return AppCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(icon: icon, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(title, style: titleStyle),
                  if (text.isNotEmpty) ...[const SizedBox(height: 4), FitText(text, style: textStyle)],
                ],
              ),
            ),
          ],
        ),
      );
    }
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      child: Column(
        children: [
          if (glyphs.isEmpty)
            IconBadge(icon: icon, size: 76)
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final (i, g) in glyphs.indexed) ...[
                    if (i > 0) const SizedBox(width: 18),
                    TintedGlyph(image: g, size: 34),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 10),
          FitText(title, style: titleStyle, textAlign: TextAlign.center),
          if (text.isNotEmpty) ...[
            const SizedBox(height: 6),
            FitText(text, style: textStyle, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
