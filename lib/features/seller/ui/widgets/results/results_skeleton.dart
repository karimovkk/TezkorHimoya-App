import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

/// "Natijalarim" sahifasi yuklanayotganda: bo'lim boshi kartasi, sarlavha va
/// qatorlar shaklida (skelet to'lqini umumiy, "Harakatni kamaytirish"da —
/// harakatsiz). [rows] — qatorlar soni; [head] — bosh karta balandligi.
class ResultsSkeleton extends StatelessWidget {
  const ResultsSkeleton({super.key, this.rows = 4, this.head = 214, this.scroll = true});

  final int rows;
  final double head;

  /// Sahifaning o'zi (surilmaydi) yoki ro'yxat ichidagi bo'lak.
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      if (head > 0) ...[Skeleton(height: head, radius: 20), const SizedBox(height: 30)],
      const Skeleton(width: 140, height: 18),
      const SizedBox(height: 16),
      for (var i = 0; i < rows; i++) ...[if (i > 0) const SizedBox(height: 10), const Skeleton(height: 76, radius: 20)],
    ];
    if (!scroll) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: children,
    );
  }
}
