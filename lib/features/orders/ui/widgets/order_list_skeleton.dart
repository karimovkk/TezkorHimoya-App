import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Ro'yxat yuklanayotganda: filtr kapsulalari va ish kartalari shaklidagi
/// skelet (raqam chapda, mutaxassis o'ngda, nom, 4 qadam).
class OrderListSkeleton extends StatelessWidget {
  const OrderListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: const [
        // Filtr kapsulalari — yuklangan filtrdagidek 375 pt'da bir qatorda (ixcham ichki joy bilan).
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Skeleton(width: 104, height: 44, radius: 999),
            Skeleton(width: 74, height: 44, radius: 999),
            Skeleton(width: 134, height: 44, radius: 999),
          ],
        ),
        SizedBox(height: 14),
        OrderCardSkeleton(),
        SizedBox(height: 12),
        OrderCardSkeleton(),
        SizedBox(height: 12),
        OrderCardSkeleton(),
      ],
    );
  }
}

/// Bitta ish kartasi skeleti ([title] — xizmat nomi qatori bilan).
class OrderCardSkeleton extends StatelessWidget {
  const OrderCardSkeleton({super.key, this.title = true});

  final bool title;

  @override
  Widget build(BuildContext context) {
    const node = CaseStepTrack.nodeSize;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Skeleton(width: 34, height: 11), SizedBox(height: 6), Skeleton(width: 150, height: 16)],
                ),
              ),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [Skeleton(width: 70, height: 11), SizedBox(height: 6), Skeleton(width: 104, height: 15)],
              ),
              SizedBox(width: 10),
              Skeleton(width: 38, height: 38, radius: 999),
            ],
          ),
          if (title) ...[const SizedBox(height: 14), const Skeleton(width: 230, height: 17)],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var i = 0; i < 4; i++) const Skeleton(width: node, height: node, radius: 999)],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var i = 0; i < 4; i++) const Skeleton(width: 48, height: 11)],
          ),
        ],
      ),
    );
  }
}
