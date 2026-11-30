import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// Oynalardagi tanlov kartasi (2026-11-24, "Ulashish", "Sahifa qo'shish"):
/// fonsiz ko'k belgi, nom va izoh; tanlovda tanlangani — ko'k chegara, och
/// ko'k fon va "✓"; amal kartasida ([ScanChoiceCard.selected] = null) — "›".
/// Bosiladigan joy ≥ 64 pt; uzun so'z kichrayadi, "·" yolg'iz qolmaydi.
class ScanChoiceCard extends StatelessWidget {
  const ScanChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// Tanlangan (null — tanlov emas, amal: o'ngda "›").
  final bool? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final motion = reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 200);
    final on = selected ?? false;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: selected != null,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: PressScale(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: motion,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
            decoration: BoxDecoration(
              color: on ? cs.primary.withValues(alpha: 0.07) : cs.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: on ? cs.primary : cs.outlineVariant, width: on ? 2 : 1),
            ),
            child: Row(
              children: [
                Icon(icon, size: 30, color: cs.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Uzun so'z (ruscha "Изображения") katta matnda ham bo'linmaydi.
                      FitText(title, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      // "Bitta fayl · 1.8 MB": qator bo'linsa ham yolg'iz "·" qolmaydi.
                      RecMetaText(
                        subtitle.split(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (selected == null)
                  Icon(AppIcons.chevronRight, size: 22, color: cs.onSurfaceVariant)
                else
                  AnimatedSwitcher(
                    duration: motion,
                    transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                    child: on
                        ? Icon(AppIcons.successFill, key: const ValueKey(true), size: 24, color: cs.primary)
                        : Icon(AppIcons.radioOff, key: const ValueKey(false), size: 24, color: cs.outline),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
