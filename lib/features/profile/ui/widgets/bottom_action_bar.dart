import 'package:material_ui/material_ui.dart';

/// Ekran pastiga yopishgan asosiy amal (masalan, "Saqlash", "Qo'shish").
/// Klaviatura ochilsa ham uning ustida turadi; tepada ingichka chiziq.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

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
