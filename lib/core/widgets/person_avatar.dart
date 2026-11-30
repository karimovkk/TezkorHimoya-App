import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';

/// Mutaxassis avatari ("Jarayondagi ishlar" kartasidagidek): ism bosh harflari
/// ko'k gradient doirada; ism bo'lmasa (hali tayinlanmagan) — och ko'k doirada
/// qum soat.
///
/// Doira o'lchami sobit — bosh harflar tizim matn kattaligi bilan o'smaydi
/// (×2 matnda ham doiradan chiqmaydi). Qorong'i temada doira brendning asl
/// ko'kidan to'qroqqa (oq harflar bilan kontrast ≥ 5.9:1; temadagi och ko'k
/// gradientda harflar xira ko'rinardi — 2.3–3.2:1).
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, this.size = 38});

  /// Ko'rsatiladigan ism ('' — tayinlanmagan).
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final letters = name.trim().isEmpty ? '' : initials(name.trim());
    final assigned = letters.isNotEmpty;
    final gradient = theme.brightness == Brightness.dark
        ? [AppColors.brandBlue, Color.lerp(AppColors.brandBlue, AppColors.brandInk, 0.2)!]
        : AppColors.avatarGradient(cs);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: assigned ? LinearGradient(colors: gradient) : null,
        color: assigned ? null : cs.primary.withValues(alpha: 0.1),
      ),
      child: assigned
          ? Text(
              letters,
              textScaler: TextScaler.noScaling,
              maxLines: 1,
              style: theme.textTheme.labelLarge?.copyWith(
                color: cs.onPrimary,
                fontWeight: FontWeight.w700,
                fontSize: size * 14 / 38,
              ),
            )
          : Icon(AppIcons.hourglass, size: size * 18 / 38, color: cs.primary),
    );
  }
}
