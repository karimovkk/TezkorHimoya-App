import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_provider_line.dart';

/// Xizmat sahifasi yuklanayotganda: bosh (belgi va nom), kim bajarishi,
/// ikkita qator va pastki bo'lim shakli (aylana emas). O'lchamlar
/// sahifanikidek — ma'lumot kelganda kontent sakramaydi.
class ServiceDetailSkeleton extends StatelessWidget {
  const ServiceDetailSkeleton({super.key, this.auto = false});

  /// Mutaxassisni Tezkor Himoya tanlaydi (AI belgisi).
  final bool auto;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
    children: [
      const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(width: 55, height: 44, radius: 12),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(height: 18),
                SizedBox(height: 8),
                Skeleton(width: 170, height: 18),
                SizedBox(height: 10),
                Skeleton(width: 120, height: 12),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          auto
              ? const Skeleton(width: 40, height: 40, radius: 12)
              : const Skeleton(
                  width: ServiceProviderLine.avatarSize,
                  height: ServiceProviderLine.avatarSize,
                  radius: ServiceProviderLine.avatarSize / 2,
                ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Skeleton(width: 80, height: 10), SizedBox(height: 6), Skeleton(width: 150, height: 14)],
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      const Skeleton(height: 64, radius: 20),
      const SizedBox(height: 10),
      const Skeleton(height: 64, radius: 20),
      const SizedBox(height: 32),
      const Skeleton(width: 200, height: 16),
      const SizedBox(height: 12),
      const Skeleton(height: 96, radius: 20),
    ],
  );
}
