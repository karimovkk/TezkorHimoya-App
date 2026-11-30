import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

/// Oyna ichidagi tanlov variantlari ([ChoicePills]) uchun bitta variant.
class ChoiceOption<T> {
  const ChoiceOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Oyna ichidagi bitta tanlov (2026-11-23 — pastki oynalarda yagona uslub:
/// rad etish sabablari, ish holati, nazorat bandi holati, javob muddati):
/// kapsulalar keyingi qatorga o'raladi (oraliq 8, qatorlar orasi 4),
/// tanlangani — och ko'k fon, ko'k chegara va "✓". [value] null — hech biri
/// tanlanmagan. [onChanged] null — tanlov qulf (so'rov ketmoqda).
///
/// Ro'yxat filtrlari uchun emas: ular — `CapsuleFilterBar` (to'liq ko'k).
class ChoicePills<T> extends StatelessWidget {
  const ChoicePills({super.key, required this.options, required this.value, required this.onChanged});

  final List<ChoiceOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final changed = onChanged;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final o in options)
          ChoicePill(
            label: o.label,
            selected: o.value == value,
            onTap: changed == null ? null : () => changed(o.value),
          ),
      ],
    );
  }
}

/// Bitta tanlov kapsulasi: tanlangani — och ko'k fon, ko'k chegara (2 pt) va
/// "✓"; qolgani — oq, ingichka chegara. Kapsula 44 pt, bosiladigan joy 48 pt;
/// nom o'raladi (hech qachon "…" bilan kesilmaydi). "✓" chiqqanda kapsula
/// silliq kengayadi ("Harakatni kamaytirish"da — darhol).
class ChoicePill extends StatelessWidget {
  const ChoicePill({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;

  /// null — bosilmaydi (tanlov qulf).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final duration = motionDurationOf(context, const Duration(milliseconds: 200));
    // Tanlanganda chegara 2 pt — ichki joy 1 pt kamayadi (kapsula o'lchami o'zgarmaydi).
    final extra = selected ? 1.0 : 0.0;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 44),
              padding: EdgeInsets.symmetric(horizontal: 16 - extra, vertical: 8 - extra),
              decoration: BoxDecoration(
                color: selected
                    ? cs.primary.withValues(alpha: dark ? 0.2 : 0.08)
                    : (dark ? cs.surfaceContainerLow : cs.surface),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: selected ? blue : cs.outlineVariant, width: 1 + extra),
              ),
              child: MotionSize(
                duration: duration,
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (selected) ...[Icon(AppIcons.check, size: 16, color: blue), const SizedBox(width: 6)],
                    Flexible(
                      child: Text(
                        label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: selected ? blue : cs.onSurface,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
