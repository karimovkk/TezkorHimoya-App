import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Ro'yxat yuklanayotganda karta shakli (`SellerCard` bilan bir xil joylashuv).
class SellerCardSkeleton extends StatelessWidget {
  const SellerCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 54, height: 54, radius: 27),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 160, height: 16),
                    SizedBox(height: 8),
                    Skeleton(width: 120, height: 12),
                    SizedBox(height: 10),
                    Skeleton(width: 180, height: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Skeleton(width: 96, height: 26, radius: 13),
              SizedBox(width: 6),
              Skeleton(width: 120, height: 26, radius: 13),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Skeleton(width: 120, height: 16), SizedBox(height: 6), Skeleton(width: 170, height: 12)],
                ),
              ),
              Skeleton(width: 98, height: 38, radius: 12),
            ],
          ),
        ],
      ),
    );
  }
}
