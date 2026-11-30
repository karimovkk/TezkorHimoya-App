import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Shablon sahifasi yuklanayotganda: bosh qism, tavsif va "stol"dagi varaq
/// bilan tugma shaklidagi skelet.
class DocDetailSkeleton extends StatelessWidget {
  const DocDetailSkeleton.template({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(width: 52, height: 52, radius: 14),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(height: 18),
                  SizedBox(height: 8),
                  Skeleton(width: 200, height: 18),
                  SizedBox(height: 10),
                  Skeleton(width: 150, height: 12),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Skeleton(height: 12),
        const SizedBox(height: 8),
        const Skeleton(width: 240, height: 12),
        const SizedBox(height: 20),
        DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? cs.surfaceContainerLow : cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg + 4),
          ),
          child: const Padding(
            padding: EdgeInsets.fromLTRB(16, 22, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Skeleton(width: 150, height: 212, radius: 2)),
                SizedBox(height: 20),
                Skeleton(height: 52, radius: 14),
                SizedBox(height: 12),
                Center(child: Skeleton(width: 200, height: 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
