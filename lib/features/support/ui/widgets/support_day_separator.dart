import 'package:material_ui/material_ui.dart';

/// Yozishmadagi kun ajratgichi ("Bugun", "Kecha", sana): markazda kichik kapsula.
class SupportDaySeparator extends StatelessWidget {
  const SupportDaySeparator({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerHighest.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
