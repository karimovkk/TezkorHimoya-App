import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';

/// 5 ta yulduz (to'liq / yarim / bo'sh) "oltin" rangda. Ekran o'quvchiga —
/// raqam bilan.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 16});

  final num rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = ratingColor(cs);
    final r = rating.clamp(0, 5).toDouble();
    return Semantics(
      label: r.toStringAsFixed(1),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              r >= i - 0.25
                  ? AppIcons.starFill
                  : r >= i - 0.75
                  ? AppIcons.starHalf
                  : AppIcons.star,
              size: size,
              color: r >= i - 0.75 ? color : cs.outline,
            ),
        ],
      ),
    );
  }
}
