import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';

/// Forma bo'limi sarlavhasi yonidagi "tayyor" belgisi (web: har bo'lim
/// to'ldirilganda "✓"): ko'k doira ichida "✓" otilib chiqadi, bo'lim yana
/// chala bo'lsa — yo'qoladi. Ekran o'quvchida — "Bu qism tayyor".
class MeritDoneMark extends StatelessWidget {
  const MeritDoneMark({super.key, required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    final mark = Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: FormCheckMark(on: done, duration: motionDurationOf(context, const Duration(milliseconds: 220))),
    );
    if (!done) return mark;
    return Semantics(label: AppLocalizations.of(context).sellerMeritsSectionDone, child: mark);
  }
}
