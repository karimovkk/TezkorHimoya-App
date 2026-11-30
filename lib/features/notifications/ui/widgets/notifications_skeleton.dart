import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Yuklanish: kun sarlavhasi va qatorlar shaklida skelet.
class NotificationsSkeleton extends StatelessWidget {
  const NotificationsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const Padding(padding: EdgeInsets.fromLTRB(4, 2, 4, 10), child: Skeleton(width: 70, height: 14)),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) Divider(height: 1, thickness: 1, indent: 68, color: cs.outlineVariant.withValues(alpha: 0.6)),
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(width: 42, height: 42, radius: 12),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Skeleton(width: 170, height: 14),
                            SizedBox(height: 8),
                            Skeleton(height: 12),
                            SizedBox(height: 6),
                            Skeleton(width: 120, height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
