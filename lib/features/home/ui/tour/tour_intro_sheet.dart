import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/robot_sheet.dart';

/// Tanishtiruvning birinchi qadami — robotli pastki oyna. true — mijoz
/// "Qani, ko'rsating" ni bosdi (ko'rsatkichlar boshlanadi); false — yopdi (×,
/// oyna tashqarisi yoki "orqaga"); null — oyna javobsiz olib tashlandi
/// (masalan, yo'naltirish): tanishtiruv ko'rilmagan.
Future<bool?> showTourIntroSheet(BuildContext context) => showRobotSheet(context, sheet: const TourIntroSheet());

/// Tanishtiruv oynasi (foydalanuvchi namunasi 2026-11-17 — boshqa ilovaning
/// maskotli oynasi; o'zimizcha, loyiha dizaynida; avvalgi qalqon maskoti
/// "bolalarcha" deb rad etilgan — o'rnida jiddiy 3D robot): umumiy
/// [RobotSheet] — sarlavha robotning gapi ("Keling, bu ilova sizga nima
/// berishini qisqacha tanishtiraman", 2026-11-18), izoh va "Qani, ko'rsating".
class TourIntroSheet extends StatelessWidget {
  const TourIntroSheet({super.key});

  /// Oynaning eng katta eni.
  static const maxWidth = RobotSheet.maxWidth;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RobotSheet(title: l.homeTourTitle, text: l.homeTourText, action: l.homeTourStart);
  }
}
