import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';

/// "Fayllarim"dagi bo'sh holat — glifli oq karta (2026-11-24 dizayn
/// qoidasi: yolg'iz suzib yurgan matn yo'q): jonli belgi, sarlavha, bir-ikki
/// gap va kerak bo'lsa bitta amal ("Hammasini ko'rish", "Qidiruvni tozalash").
class WsEmptyCard extends StatelessWidget {
  const WsEmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final label = actionLabel;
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
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
          ),
          if (label != null && onAction != null) ...[
            const SizedBox(height: 16),
            Center(
              child: InlineAction(key: const ValueKey('ws-empty-action'), label: label, onPressed: onAction),
            ),
          ],
        ],
      ),
    );
  }
}
