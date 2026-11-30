import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Voqealar yuklanayotganda: [cards] ta voqea kartasi shaklidagi skelet
/// (vaqt ustuni, chiziq, uch qator matn). Hamma skelet bitta umumiy to'lqinda.
class CalendarEventsSkeleton extends StatelessWidget {
  const CalendarEventsSkeleton({super.key, this.cards = 2});

  final int cards;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.fromLTRB(14, 16, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Skeleton(width: 46, height: 16), SizedBox(height: 8), Skeleton(width: 34, height: 11)],
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 3,
                    height: 62,
                    decoration: BoxDecoration(
                      color: cs.outlineVariant.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Skeleton(width: 96, height: 11),
                        SizedBox(height: 9),
                        Skeleton(height: 15),
                        SizedBox(height: 9),
                        Skeleton(width: 150, height: 11),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
