import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';

/// Tanlanadigan yumaloq "pill" (yo'nalish, filtrlar, bog'lanish tezligi).
///
/// - Tanlangan: to'liq ko'k (qorong'i temada — ko'k konteyner va ko'k chegara).
/// - [raised]: kulrang fon ustida — oq va yumshoq soyali.
/// - [trailingIcon]: o'ngdagi kichik belgi (masalan, olib tashlash "×").
/// Holat almashishi silliq (≈220 ms).
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.trailingIcon,
    this.raised = false,
    this.dense = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  /// Tanlanmagan holatdagi belgi rangi (standart: `onSurfaceVariant`).
  final Color? iconColor;
  final IconData? trailingIcon;
  final bool raised;

  /// Pastroq (34 px) variant.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final height = dense ? 34.0 : 38.0;
    final bg = selected
        ? (dark ? cs.primaryContainer : cs.primary)
        : raised
        ? raisedColor(theme)
        : (dark ? cs.surfaceContainerHigh : cs.surfaceContainer);
    final fg = selected ? (dark ? cs.onPrimaryContainer : cs.onPrimary) : cs.onSurface;
    final ic = selected ? fg : (iconColor ?? cs.onSurfaceVariant);
    final shadow = dark
        ? const <BoxShadow>[]
        : selected
        ? [BoxShadow(color: cs.primary.withValues(alpha: 0.26), blurRadius: 12, offset: const Offset(0, 4))]
        : raised
        ? [BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 3))]
        : const <BoxShadow>[];
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: motionOf(context),
        curve: Curves.easeOut,
        height: height,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(height / 2),
          // Chegara doim bor (o'lcham sakramasin): odatda fon rangida — ko'rinmaydi.
          border: Border.all(color: selected && dark ? cs.primary : bg),
          boxShadow: shadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.only(left: icon != null ? 12 : 16, right: trailingIcon != null ? 10 : 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 17, color: ic), const SizedBox(width: 6)],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(color: fg, height: 1.1),
                    ),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: 4),
                    Icon(trailingIcon, size: 15, color: selected ? fg : cs.onSurfaceVariant),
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
