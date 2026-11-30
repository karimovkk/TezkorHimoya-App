import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Ro'yxat ichidagi bo'sh holat — glifli oq karta (2026-11-24, egasi: "yetim
/// elementlar bo'lmasin" — yolg'iz suzib yurgan matn yoki tugma o'rniga):
/// tepada fonsiz glif ([image] — `assets/images/…png`, yoki [icon]), ixtiyoriy
/// qalin sarlavha ([title]), kulrang izoh ([text]) va bitta amal ([action]).
/// Hech narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi.
class WorkEmptyCard extends StatelessWidget {
  const WorkEmptyCard({super.key, required this.text, this.title, this.image, this.icon, this.action})
    : assert(image != null || icon != null, 'WorkEmptyCard: image yoki icon kerak');

  final String text;
  final String? title;
  final String? image;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final head = title;
    final act = action;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: TintedGlyph(image: image, icon: icon, size: 46),
          ),
          const SizedBox(height: 12),
          if (head != null && head.isNotEmpty) ...[
            Semantics(
              header: true,
              child: FitText(
                head,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 4),
          ],
          FitText(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant, height: 1.4),
          ),
          if (act != null) ...[const SizedBox(height: 16), act],
        ],
      ),
    );
  }
}

/// Ro'yxat ichidagi guruh sarlavhasi: fonsiz glif ([image]; null — glifsiz,
/// kulrang kichik guruh) va "Faol · 3" — son nomga bo'linmas bo'shliq bilan
/// yopishadi (yolg'iz "· 3" qolmaydi).
class WorkGroupHead extends StatelessWidget {
  const WorkGroupHead({super.key, required this.title, required this.count, this.image});

  final String title;
  final int count;
  final String? image;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glyph = image;
    final style = glyph == null
        ? theme.textTheme.titleSmall!.copyWith(color: theme.colorScheme.onSurfaceVariant)
        : theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700);
    return Semantics(
      header: true,
      child: Row(
        children: [
          if (glyph != null) ...[TintedGlyph(image: glyph, size: 20), const SizedBox(width: 8)],
          Expanded(child: FitText('$title · $count', minScale: 0.6, style: style)),
        ],
      ),
    );
  }
}
