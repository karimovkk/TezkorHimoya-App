import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Ro'yxat yuklanayotganda: bosh (glif, sarlavha, izoh), kapsulalar qatori
/// va ikki karta shaklidagi skelet. Statistika kataklari yo'q.
class MeritSkeleton extends StatelessWidget {
  const MeritSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: const [
      Center(child: Skeleton(width: 64, height: 64, radius: 20)),
      SizedBox(height: 14),
      Center(child: Skeleton(width: 200, height: 22)),
      SizedBox(height: 10),
      Center(child: Skeleton(width: 260)),
      SizedBox(height: 26),
      Row(
        children: [
          Skeleton(width: 104, height: 44, radius: 22),
          SizedBox(width: 8),
          Skeleton(width: 132, height: 44, radius: 22),
        ],
      ),
      SizedBox(height: 16),
      Skeleton(height: 168, radius: 20),
      SizedBox(height: 12),
      Skeleton(height: 168, radius: 20),
    ],
  );
}
