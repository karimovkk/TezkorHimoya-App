import 'package:material_ui/material_ui.dart';

/// Ekran pastiga yopishgan amallar ("Mijoz qo'shish", "Saqlash",
/// "Tekshirish"). Klaviatura ochilsa uning ustida turadi; tepada ingichka
/// chiziq; pastda xavfsiz hudud.
class ClientBottomBar extends StatelessWidget {
  const ClientBottomBar({super.key, required this.child});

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
