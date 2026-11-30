import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/ai_ask_field.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// Bosh sahifa yuklanmoqda (kabinet hali o'qilmagan) — sahifaning o'z
/// shaklida va oraliqlarida:
///
/// - tasdiqlangan hisob: AI maydoni, "Bo'limlar" sarlavhasi
///   va to'ri (2 qator), "Jarayondagi ishlar" sarlavhasi va ish kartasi;
/// - tasdiqlanmagan ([limited]): "Tasdiqdan o'tish" kartasi va "Bo'limlar".
class SellerHomeSkeleton extends StatelessWidget {
  const SellerHomeSkeleton({super.key, this.limited = false});

  final bool limited;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
    children: [
      if (limited)
        const Skeleton(height: 250, radius: 20)
      else
        const Skeleton(height: AiAskField.height, radius: AiAskField.height / 2),
      const SizedBox(height: 26),
      const Skeleton(width: 110, height: 18),
      const SizedBox(height: 16),
      for (var row = 0; row < 2; row++) ...[
        if (row > 0) const SizedBox(height: 12),
        const Row(
          children: [
            Expanded(child: Skeleton(height: 104, radius: 20)),
            SizedBox(width: 12),
            Expanded(child: Skeleton(height: 104, radius: 20)),
            SizedBox(width: 12),
            Expanded(child: Skeleton(height: 104, radius: 20)),
          ],
        ),
      ],
      if (!limited) ...[
        const SizedBox(height: 30),
        const Skeleton(width: 170, height: 18),
        const SizedBox(height: 16),
        const Skeleton(height: 210, radius: 20),
      ],
    ],
  );
}
