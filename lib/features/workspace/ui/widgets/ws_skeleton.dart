import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Yuklanish: qidiruv, filtr va ro'yxat shaklidagi skelet (bitta umumiy to'lqin).
class WsSkeleton extends StatelessWidget {
  const WsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Skeleton(height: 50, radius: 16),
        const SizedBox(height: 14),
        // Filtr kapsulalari — doim bitta qator (eng tor ekranga ham sig'adi).
        const Row(
          children: [
            Skeleton(width: 84, height: 44, radius: 22),
            SizedBox(width: 8),
            Skeleton(width: 96, height: 44, radius: 22),
            SizedBox(width: 8),
            Expanded(child: Skeleton(height: 44, radius: 22)),
          ],
        ),
        const SizedBox(height: 16),
        const Skeleton(width: 170, height: 12),
        const SizedBox(height: 8),
        const Skeleton(height: 4, radius: 2),
        const SizedBox(height: 18),
        for (var i = 0; i < 5; i++) ...[
          AppCard(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
            child: Row(
              children: [
                const Skeleton(width: 40, height: 40, radius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(width: i.isEven ? 180 : 140, height: 14),
                      const SizedBox(height: 8),
                      const Skeleton(width: 110, height: 11),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
