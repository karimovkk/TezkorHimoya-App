import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';

import 'package:tezkor_himoya_app/features/notifications/data/models/notification_item.dart';
import 'package:tezkor_himoya_app/features/notifications/ui/widgets/notification_tile.dart';

/// Bir kunlik bildirishnomalar: sarlavha ("Bugun", "Kecha", sana) va bitta
/// karta ichida qatorlar (orasida ingichka chiziq).
class NotificationDayGroup extends StatelessWidget {
  const NotificationDayGroup({super.key, required this.label, required this.items, required this.onOpen});

  final String label;
  final List<NotificationItem> items;
  final ValueChanged<NotificationItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(label, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, item) in items.indexed)
                NotificationTile(key: ValueKey(item.id), item: item, divider: i > 0, onTap: () => onOpen(item)),
            ],
          ),
        ),
      ],
    );
  }
}
