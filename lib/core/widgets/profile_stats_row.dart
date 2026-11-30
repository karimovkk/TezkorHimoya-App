import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';

/// Profil panelidagi ko'rsatkich: qiymat (qalin) va nomi; [star] — qiymat oldida oltin yulduz (reyting).
class ProfileStat {
  const ProfileStat({required this.value, required this.label, this.star = false});

  final String value;
  final String label;
  final bool star;
}

/// Ko'k profil panelidagi ko'rsatkichlar qatori (2026-11-23, egasi namunasi `design/references/image copy
/// 23.png`: "100 Posts │ 294K Followers │ 10 Following"): teng ustunlar, orasida ingichka oq chiziq; qiymat oq
/// va qalin, nomi xiraroq. Tor joyda nom ikki qatorga o'raladi ("…" yo'q), qiymat bitta qatorda (sig'masa
/// kichrayadi).
class ProfileStatsRow extends StatelessWidget {
  const ProfileStatsRow({super.key, required this.items});

  final List<ProfileStat> items;

  @override
  Widget build(BuildContext context) {
    final on = Theme.of(context).colorScheme.onPrimary;
    final children = <Widget>[];
    for (final (i, s) in items.indexed) {
      if (i > 0) {
        children.add(
          Container(
            width: 1,
            height: 34,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            color: on.withValues(alpha: 0.22),
          ),
        );
      }
      children.add(
        Expanded(
          child: Semantics(
            label: '${s.value} ${s.label}',
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (s.star) ...[
                        Icon(AppIcons.starFill, size: 17, color: AppColors.rating(Theme.of(context).colorScheme)),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        s.value,
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: AppText.display,
                          fontSize: 18,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: on,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    s.label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppText.body,
                      fontSize: 12.5,
                      height: 1.25,
                      color: on.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: children);
  }
}
