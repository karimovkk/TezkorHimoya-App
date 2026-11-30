import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// Ilova kartasi: och kulrang fonda oq, burchagi 20, yumshoq soya (qorong'i
/// temada — ingichka chegara). [onTap] berilsa bosiladi va bosilganda biroz
/// kichrayadi.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.radius = 20,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final shape = BorderRadius.circular(radius);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? (dark ? cs.surfaceContainerLow : cs.surface),
        borderRadius: shape,
        border: dark ? Border.all(color: cs.outlineVariant) : null,
        boxShadow: dark
            ? null
            : [
                BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6)),
                BoxShadow(color: cs.shadow.withValues(alpha: 0.03), blurRadius: 3, offset: const Offset(0, 1)),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? Padding(padding: padding, child: child) : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
    return onTap == null ? card : PressScale(child: card);
  }
}
