import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Bitta yo'nalish kapsulasi: qiymat, nom va son (null — sonsiz).
typedef TemplateAreaPill = ({String value, String label, int? count});

/// Yo'nalish kapsulalari — ro'yxat filtrlari uslubida (`CapsuleFilterBar`):
/// tanlangani to'liq ko'k, oq yozuv; qolgani — oq, ingichka chegara; nom
/// yonida son. Sig'masa keyingi qatorga o'tadi; uzun bitta so'z
/// ("Административные", katta matn) kapsulaga sig'masa — shrift kichrayadi,
/// so'z o'rtasidan bo'linmaydi. Kapsula 44 pt, bosiladigan joy 48 pt.
class TemplateAreaPills extends StatelessWidget {
  const TemplateAreaPills({super.key, required this.items, required this.value, required this.onChanged, this.label});

  final List<TemplateAreaPill> items;
  final String value;
  final ValueChanged<String> onChanged;

  /// Guruh nomi (ekran o'quvchi uchun).
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    explicitChildNodes: true,
    child: Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final i in items)
          _Pill(
            key: ValueKey('tpl-area-${i.value}'),
            label: i.label,
            count: i.count,
            selected: i.value == value,
            onTap: () => onChanged(i.value),
          ),
      ],
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.label, required this.count, required this.selected, required this.onTap});

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final duration = motionDurationOf(context, const Duration(milliseconds: 200));
    // Tanlangan kapsula foni: qorong'i temada ham brendning asl ko'ki (oq matn kontrasti yetarli).
    final fill = dark ? AppColors.brandBlue : cs.primary;
    final fg = selected ? cs.onPrimary : cs.onSurface;
    final style = theme.textTheme.labelLarge!.copyWith(
      color: fg,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
    );
    final n = count;
    return Semantics(
      button: true,
      selected: selected,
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? fill : (dark ? cs.surfaceContainerLow : cs.surface),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: selected ? fill : cs.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: FitText(label, minScale: 0.6, textAlign: TextAlign.center, style: style),
                  ),
                  if (n != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '$n',
                      style: style.copyWith(
                        color: selected ? cs.onPrimary.withValues(alpha: 0.8) : cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
