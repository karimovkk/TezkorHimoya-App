import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';

/// Bo'sh holat — glifli oq karta (yolg'iz suzib yurgan matn emas): jonli
/// belgi ([IconBadge]), sarlavha, bir-ikki gap va ixtiyoriy amal.
class ClientsEmptyCard extends StatelessWidget {
  const ClientsEmptyCard({super.key, required this.icon, required this.title, this.text = '', this.action});

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final extra = action;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: IconBadge(icon: icon, size: 72)),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
            ),
          ],
          if (extra != null) ...[const SizedBox(height: 16), extra],
        ],
      ),
    );
  }
}
