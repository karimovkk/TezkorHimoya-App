import 'package:material_ui/material_ui.dart';

/// Guruh sarlavhasi (`MenuGroup` sarlavhasi uslubida: kichik, katta harflar
/// bilan) va ixtiyoriy qisqa izoh. Karta ichida bo'lmagan ro'yxatlar uchun.
class GroupCaption extends StatelessWidget {
  const GroupCaption({super.key, required this.title, this.lead});

  final String title;
  final String? lead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(color: muted, letterSpacing: 0.6),
          ),
          if (lead != null && lead!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(lead!, style: theme.textTheme.bodySmall?.copyWith(color: muted, height: 1.35)),
          ],
        ],
      ),
    );
  }
}
