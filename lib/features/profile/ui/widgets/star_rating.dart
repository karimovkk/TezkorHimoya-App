import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/motion.dart';

/// 5 yulduzli baho. [onChanged] bo'lmasa — faqat ko'rsatish. Tanlanganda
/// yulduz yumshoq "sakrab" to'ladi.
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.value, this.onChanged, this.size = 24});

  final int value;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final d = motionOf(context);
    Widget star(int n) {
      final on = n <= value;
      return AnimatedSwitcher(
        duration: d,
        transitionBuilder: (child, a) => ScaleTransition(
          scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
          child: child,
        ),
        child: Icon(
          on ? AppIcons.starFill : AppIcons.star,
          key: ValueKey(on),
          size: size,
          color: on ? AppColors.rating(cs) : cs.outline,
        ),
      );
    }

    if (onChanged == null) {
      return Semantics(
        label: l.profileRatingStar(value),
        excludeSemantics: true,
        child: Row(mainAxisSize: MainAxisSize.min, children: [for (var n = 1; n <= 5; n++) star(n)]),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var n = 1; n <= 5; n++)
          IconButton(
            tooltip: l.profileRatingStar(n),
            onPressed: () => onChanged!(n),
            // Bosish maydoni yulduz o'lchamiga mos (≈1.5 baravar).
            padding: EdgeInsets.zero,
            constraints: BoxConstraints.tightFor(width: size * 1.5, height: size * 1.5),
            icon: star(n),
          ),
      ],
    );
  }
}
