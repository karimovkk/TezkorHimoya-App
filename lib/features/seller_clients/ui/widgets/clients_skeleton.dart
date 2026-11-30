import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Yuklanmoqda: ro'yxat ([detail] = false — qidiruv, filtr va kartalar) yoki
/// mijoz kartasi ([detail] = true — bosh karta, tugma, filtr va qatorlar)
/// shaklidagi skelet (bitta umumiy to'lqin).
class ClientsSkeleton extends StatelessWidget {
  const ClientsSkeleton({super.key, this.detail = false});

  final bool detail;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: detail ? _detail() : _list(),
  );

  static List<Widget> _list() => [
    const Skeleton(height: 50, radius: 16),
    const SizedBox(height: 12),
    const Row(
      children: [
        Skeleton(width: 92, height: 44, radius: 22),
        SizedBox(width: 8),
        Skeleton(width: 72, height: 44, radius: 22),
        SizedBox(width: 8),
        Skeleton(width: 84, height: 44, radius: 22),
      ],
    ),
    const SizedBox(height: 14),
    for (var i = 0; i < 4; i++)
      const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 44, height: 44, radius: 22),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 170, height: 16),
                    SizedBox(height: 8),
                    Skeleton(width: 130, height: 12),
                    SizedBox(height: 6),
                    Skeleton(width: 110, height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
  ];

  static List<Widget> _detail() => [
    const AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Skeleton(width: 56, height: 56, radius: 28),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Skeleton(width: 180, height: 18), SizedBox(height: 8), Skeleton(width: 120, height: 12)],
                ),
              ),
            ],
          ),
          SizedBox(height: 18),
          Skeleton(width: 200, height: 14),
          SizedBox(height: 10),
          Skeleton(width: 150, height: 14),
          SizedBox(height: 10),
          Skeleton(width: 240, height: 12),
        ],
      ),
    ),
    const SizedBox(height: 14),
    const Skeleton(height: 52, radius: 14),
    const SizedBox(height: 18),
    const Row(
      children: [
        Skeleton(width: 80, height: 44, radius: 22),
        SizedBox(width: 8),
        Skeleton(width: 80, height: 44, radius: 22),
        SizedBox(width: 8),
        Skeleton(width: 110, height: 44, radius: 22),
      ],
    ),
    const SizedBox(height: 14),
    AppCard(
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Skeleton(width: 36, height: 36, radius: 10),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Skeleton(width: 160, height: 14),
                        SizedBox(height: 6),
                        Skeleton(width: 110, height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  ];
}
