import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/category_glyph.dart';

/// Xizmat sahifasining boshi (namuna — `image copy 38.png`): chapda
/// kategoriya belgisi (fonsiz, bir rangli — doira yo'q), o'ngda qalin nom va
/// ostida kategoriya ("· Faqat advokat"). Nom hech qachon kesilmaydi: eng
/// uzun so'z sig'masa (tor ekran, katta matn) shrift biroz kichrayadi.
///
/// Tor ekranda (< 340 pt) yoki katta matnda belgi nom ustiga chiqadi — nom
/// butun enni oladi (aks holda har qatorda bitta so'z qolardi).
///
/// Matnlar chaqiruvchidan tayyor (backend matni — `serverText` bilan). Nom —
/// sahifa nomi ham (ekran o'quvchi sahifa ochilganda o'qiydi).
class ServiceDetailHeader extends StatelessWidget {
  const ServiceDetailHeader({
    super.key,
    required this.title,
    required this.meta,
    required this.image,
    required this.icon,
  });

  final String title;
  final String meta;

  /// Kategoriya belgisi rasmi ('' — [icon]).
  final String image;
  final IconData icon;

  /// Shu endan torroq joyda (yoki matn ×1,15 dan katta) — belgi nom ustida.
  static const stackBelow = 340.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.15;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          namesRoute: true,
          child: FitText(
            title,
            minScale: 0.6,
            style: theme.textTheme.titleLarge!.copyWith(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25),
          ),
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(meta, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, c) {
        if (large || c.maxWidth < stackBelow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: CategoryGlyph(image: image, icon: icon, width: 50, height: 40),
              ),
              const SizedBox(height: 10),
              text,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: CategoryGlyph(image: image, icon: icon, width: 55, height: 44),
            ),
            const SizedBox(width: 14),
            Expanded(child: text),
          ],
        );
      },
    );
  }
}
