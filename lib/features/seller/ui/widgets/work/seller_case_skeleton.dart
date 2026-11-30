import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Buyurtmalar ro'yxati yuklanayotganda: ish kartalari shaklidagi skelet
/// (filtr kapsulalari sahifada turadi — ular sakramaydi).
class SellerCaseListSkeleton extends StatelessWidget {
  const SellerCaseListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: const [
        SellerCaseSkeleton(),
        SizedBox(height: 12),
        SellerCaseSkeleton(),
        SizedBox(height: 12),
        SellerCaseSkeleton(),
      ],
    );
  }
}

/// Buyurtma (yoki taklif) sahifasi yuklanayotganda: sarlavha, ish kartasi va
/// kapsula qatorlari.
class SellerCaseDetailSkeleton extends StatelessWidget {
  const SellerCaseDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 260, height: 22)),
        const SizedBox(height: 8),
        const Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 170, height: 12)),
        const SizedBox(height: 16),
        const SellerCaseSkeleton(title: false),
        const SizedBox(height: 16),
        for (var i = 0; i < 3; i++) ...[const Skeleton(height: 64, radius: 20), const SizedBox(height: 10)],
      ],
    );
  }
}

/// Bitta ish kartasi skeleti: raqam chapda, mijoz o'ngda, nom
/// ([title]), 4 qadam va holat qatori.
class SellerCaseSkeleton extends StatelessWidget {
  const SellerCaseSkeleton({super.key, this.title = true});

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
                  children: [Skeleton(width: 150, height: 16), SizedBox(height: 8), Skeleton(width: 96, height: 12)],
                ),
              ),
              SizedBox(width: 12),
              Skeleton(width: 90, height: 14),
              SizedBox(width: 10),
              Skeleton(width: 38, height: 38, radius: 19),
            ],
          ),
          if (title) ...[const SizedBox(height: 14), const Skeleton(width: 220, height: 16)],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < CaseStepTrack.steps; i++) const Skeleton(width: node, height: node, radius: node / 2),
            ],
          ),
          const SizedBox(height: 16),
          const Skeleton(height: 56, radius: 14),
        ],
      ),
    );
  }
}
