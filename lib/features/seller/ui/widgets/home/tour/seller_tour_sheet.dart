import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/robot/robot_sheet.dart';

/// Tanishtiruvning birinchi qadami — robotli pastki oyna. true — "Qani,
/// ko'rsating" (ko'rsatkichlar boshlanadi); false — yopildi (×, oyna
/// tashqarisi yoki "orqaga"); null — oyna javobsiz olib tashlandi (masalan,
/// yo'naltirish): tanishtiruv ko'rilmagan.
Future<bool?> showSellerTourSheet(BuildContext context, {required bool limited}) =>
    showRobotSheet(context, sheet: SellerTourSheet(limited: limited));

/// Advokat va yurist uchun tanishtiruv oynasi (2026-11-24, egasi: "mijoz
/// rolidagi AI instruktorini advokat va yurist rollariga ham"): mijozdagi
/// umumiy [RobotSheet] — sarlavha robotning gapi ("Ish joyingiz bilan
/// qisqacha tanishtiraman"), izoh va "Qani, ko'rsating". Tasdiqlanmagan
/// hisobda ([limited]) izoh tasdiqdan o'tishdan boshlashni aytadi.
class SellerTourSheet extends StatelessWidget {
  const SellerTourSheet({super.key, this.limited = false, this.animate = true});

  final bool limited;

  /// false — kirish harakatisiz (ko'rinish rasmlari).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RobotSheet(
      title: l.sellerTourTitle,
      text: limited ? l.sellerTourTextLimited : l.sellerTourText,
      action: l.sellerTourStart,
      animate: animate,
    );
  }
}
