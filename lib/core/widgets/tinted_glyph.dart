import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_glyphs.dart';
import 'package:tezkor_himoya_app/core/widgets/duo_icon.dart';

/// Bir rangli glif ixtiyoriy rangda (2026-11-20, advokat va yurist
/// sahifalari): ChatGPT'da "Xizmatlar" uslubida yasalgan PNG ([AppGlyphs]),
/// fonsiz. [IconTile] dan farqi — rangi cheklanmagan: ko'k panel ustida oq,
/// holat doirasi ichida oq / kulrang / qizil (u esa doim `primary`).
///
/// [image] berilsa — o'sha rasm (masalan, Tezkor turi
/// `assets/images/services/duty_video.png`); aks holda [icon] ning rasm
/// varianti, u ham bo'lmasa — Phosphor belgisi. Rang — [color] (standart
/// `primary`). Ekran o'quvchidan yashirin (ma'no yonidagi matnda).
class TintedGlyph extends StatelessWidget {
  const TintedGlyph({super.key, this.icon, this.image, this.size = 24, this.color})
    : assert(icon != null || image != null, 'TintedGlyph: icon yoki image kerak');

  final IconData? icon;
  final String? image;

  /// Joy o'lchami (kvadrat).
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final path = image ?? AppGlyphs.of(icon!);
    if (path != null) {
      return Image.asset(
        path,
        width: size,
        height: size,
        fit: BoxFit.contain,
        color: c,
        colorBlendMode: BlendMode.srcIn,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      );
    }
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: DuoIcon(icon!, size: size * 0.9, color: c),
        ),
      ),
    );
  }
}
