import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Vazifalar yuklanayotganda: qidiruv maydoni, filtr kapsulalari va uchta
/// karta shaklidagi skelet (hammasi bitta umumiy to'lqinda).
class TaskListSkeleton extends StatelessWidget {
  const TaskListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Skeleton(height: 48, radius: 14),
        const SizedBox(height: 14),
        const Row(
          children: [
            Skeleton(width: 90, height: 40, radius: 20),
            SizedBox(width: 8),
            Skeleton(width: 130, height: 40, radius: 20),
            SizedBox(width: 8),
            Expanded(child: Skeleton(height: 40, radius: 20)),
          ],
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < 3; i++) ...[
          const AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 100, height: 11),
                SizedBox(height: 8),
                Skeleton(height: 16),
                SizedBox(height: 10),
                Skeleton(width: 180, height: 12),
                SizedBox(height: 8),
                Skeleton(width: 140, height: 12),
                SizedBox(height: 14),
                Skeleton(height: 44, radius: 12),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
