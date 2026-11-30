import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Murojaatlar yuklanayotganda: bo'lim sarlavhasi va kartalar shaklidagi skelet.
class SupportListSkeleton extends StatelessWidget {
  const SupportListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Skeleton(width: 150, height: 18),
        const SizedBox(height: 14),
        for (var i = 0; i < 4; i++) ...[
          const _CardSkeleton(),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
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
                Skeleton(width: 200, height: 15),
                SizedBox(height: 8),
                Skeleton(width: 140, height: 11),
                SizedBox(height: 12),
                Skeleton(height: 11),
                SizedBox(height: 6),
                Skeleton(width: 170, height: 11),
                SizedBox(height: 12),
                Skeleton(width: 118, height: 24, radius: 999),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
