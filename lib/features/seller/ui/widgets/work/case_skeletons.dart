import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Ish kartasi shaklidagi skelet (raqam, nom, 4 qadam, pastki qator).
class CaseCardSkeleton extends StatelessWidget {
  const CaseCardSkeleton({super.key, this.title = true});

  final bool title;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Skeleton(width: 36, height: 10), SizedBox(height: 8), Skeleton(width: 150, height: 14)],
                ),
              ),
              Skeleton(width: 38, height: 38, radius: 19),
            ],
          ),
          if (title) ...[const SizedBox(height: 16), const Skeleton(width: 210, height: 16)],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var i = 0; i < 4; i++) const Skeleton(width: 42, height: 42, radius: 21)],
          ),
          const SizedBox(height: 18),
          const Skeleton(height: 52, radius: 14),
        ],
      ),
    );
  }
}

/// Ro'yxat yuklanayotganda: filtr kapsulalari va ish kartalari shaklida.
class CaseListSkeleton extends StatelessWidget {
  const CaseListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: const [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            Skeleton(width: 96, height: 44, radius: 22),
            Skeleton(width: 74, height: 44, radius: 22),
            Skeleton(width: 110, height: 44, radius: 22),
          ],
        ),
        SizedBox(height: 14),
        CaseCardSkeleton(),
        SizedBox(height: 12),
        CaseCardSkeleton(),
      ],
    );
  }
}

/// Filtr ostidagi ro'yxat yuklanayotganda: ikkita ish kartasi shaklida.
class CaseCardsSkeleton extends StatelessWidget {
  const CaseCardsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: const [CaseCardSkeleton(), SizedBox(height: 12), CaseCardSkeleton()],
    );
  }
}

/// Sahifa yuklanayotganda: nom, ish kartasi va kapsula qatorlari shaklida.
class CaseDetailSkeleton extends StatelessWidget {
  const CaseDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 240, height: 22)),
        const SizedBox(height: 8),
        const Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 150, height: 12)),
        const SizedBox(height: 16),
        const CaseCardSkeleton(title: false),
        const SizedBox(height: 16),
        for (var i = 0; i < 3; i++) ...[const Skeleton(height: 64, radius: 20), const SizedBox(height: 10)],
      ],
    );
  }
}
