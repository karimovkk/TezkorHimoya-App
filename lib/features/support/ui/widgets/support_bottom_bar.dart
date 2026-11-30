import 'package:material_ui/material_ui.dart';

/// Pastga mahkamlangan amal paneli (asosiy tugma uchun): ekran foni,
/// ustida ingichka chiziq, pastki xavfsiz hudud hisobga olinadi.
class SupportBottomBar extends StatelessWidget {
  const SupportBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7))),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 6), child: child),
      ),
    );
  }
}
