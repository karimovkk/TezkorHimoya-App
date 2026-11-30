import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Yuklanish: [count] ta karta shaklidagi skelet (belgi, sarlavha, izoh).
class CardListSkeleton extends StatelessWidget {
  const CardListSkeleton({super.key, this.count = 3, this.lead = false});

  final int count;

  /// Ro'yxat tepasida izoh va ko'rsatkichlar qatori.
  final bool lead;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    children: [
      if (lead) ...[
        const Skeleton(width: 260),
        const SizedBox(height: 8),
        const Skeleton(width: 200),
        const SizedBox(height: 16),
        const Row(
          children: [
            Expanded(child: Skeleton(height: 84, radius: 18)),
            SizedBox(width: 10),
            Expanded(child: Skeleton(height: 84, radius: 18)),
            SizedBox(width: 10),
            Expanded(child: Skeleton(height: 84, radius: 18)),
          ],
        ),
        const SizedBox(height: 16),
      ],
      for (var i = 0; i < count; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        const AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 40, height: 40, radius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 180, height: 16),
                    SizedBox(height: 10),
                    Skeleton(width: 120),
                    SizedBox(height: 14),
                    Skeleton(height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

/// Yuklanish: kabinet bosh sahifasi shaklida (asosiy karta va ko'rsatkichlar).
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
    children: const [
      Skeleton(height: 210, radius: 24),
      SizedBox(height: 18),
      Row(
        children: [
          Expanded(child: Skeleton(height: 60, radius: 18)),
          SizedBox(width: 14),
          Expanded(child: Skeleton(height: 60, radius: 18)),
          SizedBox(width: 14),
          Expanded(child: Skeleton(height: 60, radius: 18)),
          SizedBox(width: 14),
          Expanded(child: Skeleton(height: 60, radius: 18)),
        ],
      ),
      SizedBox(height: 26),
      Skeleton(width: 160, height: 18),
      SizedBox(height: 12),
      Skeleton(height: 110, radius: 20),
      SizedBox(height: 12),
      Skeleton(height: 110, radius: 20),
    ],
  );
}

/// Yuklanish: forma shaklida (sarlavhalar va maydonlar).
class FormSkeleton extends StatelessWidget {
  const FormSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    children: [
      for (var i = 0; i < 3; i++) ...[
        const Skeleton(width: 120, height: 12),
        const SizedBox(height: 10),
        const AppCard(
          child: Column(
            children: [Skeleton(height: 54, radius: 14), SizedBox(height: 14), Skeleton(height: 54, radius: 14)],
          ),
        ),
        const SizedBox(height: 22),
      ],
    ],
  );
}
