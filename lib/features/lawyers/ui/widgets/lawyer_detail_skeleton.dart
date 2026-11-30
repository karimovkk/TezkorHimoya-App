import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Profil yuklanayotganda: sarlavha kartasi (2×2 ko'rsatkich bilan),
/// "haqida" va xizmatlar shakli.
class LawyerDetailSkeleton extends StatelessWidget {
  const LawyerDetailSkeleton({super.key});

  /// Bo'lim sarlavhasi o'rni (chapga tekislangan).
  static const _title = Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 160, height: 18));

  static const _statsRow = Row(
    children: [
      Expanded(child: Skeleton(height: 60, radius: 14)),
      SizedBox(width: 8),
      Expanded(child: Skeleton(height: 60, radius: 14)),
    ],
  );

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
    physics: NeverScrollableScrollPhysics(),
    padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(
            children: [
              Skeleton(width: 92, height: 92, radius: 46),
              SizedBox(height: 16),
              Skeleton(width: 190, height: 20),
              SizedBox(height: 10),
              Skeleton(width: 150, height: 14),
              SizedBox(height: 12),
              Skeleton(width: 170, height: 14),
              SizedBox(height: 20),
              _statsRow,
              SizedBox(height: 8),
              _statsRow,
            ],
          ),
        ),
        SizedBox(height: 22),
        _title,
        SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(height: 12),
              SizedBox(height: 10),
              Skeleton(height: 12),
              SizedBox(height: 10),
              Skeleton(width: 220, height: 12),
            ],
          ),
        ),
        SizedBox(height: 22),
        _title,
        SizedBox(height: 12),
        AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 40, height: 40, radius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 200, height: 14),
                    SizedBox(height: 8),
                    Skeleton(width: 120, height: 12),
                    SizedBox(height: 14),
                    Skeleton(width: 110, height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
