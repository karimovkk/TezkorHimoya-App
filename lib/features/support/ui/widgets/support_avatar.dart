import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Suhbatdosh belgisi: operator ismi bo'lsa — bosh harflar (gradient doira),
/// AI javob berayotgan bo'lsa — robot, aks holda — naushnik.
class SupportAvatar extends StatelessWidget {
  const SupportAvatar({super.key, this.name = '', this.ai = false, this.size = 40});

  final String name;
  final bool ai;
  final double size;

  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2);
    return words.map((w) => w.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final initials = initialsOf(name);
    if (initials.isNotEmpty) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.avatarGradient(cs),
          ),
        ),
        child: Text(
          initials,
          style: theme.textTheme.labelLarge?.copyWith(
            color: cs.onPrimary,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.36,
          ),
        ),
      );
    }
    final dark = theme.brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: dark ? 0.18 : 0.1)),
      child: Icon(ai ? AppIcons.robot : AppIcons.supportFill, size: size * 0.5, color: cs.primary),
    );
  }
}
