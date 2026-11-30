import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Uchrashuvlar yuklanayotganda: tugma, filtr kapsulalari va kartalar shaklida
/// (barcha qutilar bitta umumiy to'lqinda — [Skeleton]).
class MeetingListSkeleton extends StatelessWidget {
  const MeetingListSkeleton({super.key, this.button = true});

  /// «Yangi uchrashuv» tugmasi joyi.
  final bool button;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (button) ...[const Skeleton(height: 52, radius: 14), const SizedBox(height: 16)],
        const Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            Skeleton(width: 78, height: 44, radius: 22),
            Skeleton(width: 140, height: 44, radius: 22),
            Skeleton(width: 92, height: 44, radius: 22),
          ],
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < 2; i++) ...[const _CardSkeleton(), const SizedBox(height: 12)],
      ],
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) => const AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(width: 40, height: 40, radius: 12),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: 190, height: 16),
                  SizedBox(height: 8),
                  Skeleton(width: 130, height: 12),
                  SizedBox(height: 6),
                  Skeleton(width: 90, height: 12),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 14),
        Skeleton(height: 54, radius: 14),
        SizedBox(height: 12),
        Skeleton(height: 52, radius: 14),
      ],
    ),
  );
}
