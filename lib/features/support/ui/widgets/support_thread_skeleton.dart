import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Suhbat yuklanayotganda: sarlavha kartasi va xabar pufakchalari shaklidagi skelet.
class SupportThreadSkeleton extends StatelessWidget {
  const SupportThreadSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bubble({required bool mine, required double width, double height = 44}) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Align(
            alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
            child: Skeleton(width: width, height: height, radius: 18),
          ),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Skeleton(width: 130, height: 24, radius: 999),
                  Spacer(),
                  Skeleton(width: 70, height: 12),
                ],
              ),
              SizedBox(height: 14),
              Skeleton(width: 230, height: 18),
              SizedBox(height: 10),
              Skeleton(width: 180, height: 12),
            ],
          ),
        ),
        const SizedBox(height: 8),
        bubble(mine: true, width: 220),
        bubble(mine: false, width: 250, height: 64),
        bubble(mine: true, width: 160),
        bubble(mine: false, width: 200),
      ],
    );
  }
}
