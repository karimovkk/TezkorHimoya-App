import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_glyphs.dart';
import 'package:tezkor_himoya_app/core/widgets/duo_icon.dart';

/// Ro'yxat qatori, menyu va kartadagi belgi — **fonsiz** (foydalanuvchi talabi,
/// 2026-11-16: "to'rtburchak backgroundli bo'lmasin umuman").
///
/// Belgining rasm varianti bo'lsa ([AppGlyphs] — ChatGPT'da "Xizmatlar"
/// belgilari uslubida yasalgan bir rangli PNG), o'sha ko'rsatiladi va [color]
/// ga bo'yaladi; bo'lmasa — Phosphor belgisi. Joy o'lchami ([size] × [size])
/// avvalgidek — sahifalar joylashuvi o'zgarmaydi.
///
/// [selected] — tanlangan variant: belgi to'liq rangda; tanlanmagani biroz
/// xiraroq (tanlov ro'yxatlarida farq ko'rinsin).
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.size = 44, this.selected, this.color});

  final IconData icon;
  final double size;

  /// null — oddiy belgi (tanlov emas).
  final bool? selected;

  /// Faqat `error` (qizil) va `onSurfaceVariant`/`outline` (kulrang) hisobga
  /// olinadi; boshqa ohanglar — `primary` (bir rangli belgilar).
  final Color? color;

  static const _duration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Bir rangli (foydalanuvchi talabi: rang-barang bo'lmasin, "Xizmatlar"dek):
    // har qanday ohang — brend ko'ki; faqat xato/chiqish (qizil) va nofaol
    // (kulrang) o'z rangida qoladi.
    final keep = color == cs.error || color == cs.onSurfaceVariant || color == cs.outline;
    final base = keep ? color! : cs.primary;
    final fg = selected == false ? base.withValues(alpha: 0.55) : base;
    final image = AppGlyphs.of(icon);
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: fg),
          duration: _duration,
          builder: (context, c, _) => image != null
              ? Image.asset(
                  image,
                  width: size * 0.8,
                  height: size * 0.8,
                  color: c,
                  colorBlendMode: BlendMode.srcIn,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                )
              : DuoIcon(icon, size: size * 0.7, color: c),
        ),
      ),
    );
  }
}
