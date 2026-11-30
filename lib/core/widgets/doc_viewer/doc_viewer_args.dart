import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_source.dart';

/// Ko'ruvchi rejimi: "Varaq" (asl A4 ko'rinish) yoki "O'qish" (telefon
/// eniga oqizilgan, kattalashadigan matn).
enum DocViewerMode { pages, reading }

/// Pastki paneldagi tugma.
@immutable
class DocViewerAction {
  const DocViewerAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
    this.exports = false,
  });

  /// Nomi — hech qachon "…" bilan kesilmaydi; kvadrat tugmada (asosiy tugma
  /// yonida) ko'rsatma va ekran o'quvchi yozuvi bo'ladi.
  final String label;
  final IconData icon;

  /// Bosilganda — ko'ruvchi sahifasining [BuildContext] i bilan (oyna, xabar
  /// yoki boshqa sahifa shu sahifa ustida ochiladi). null — nofaol.
  final void Function(BuildContext context)? onPressed;

  /// Asosiy amal: to'liq enli ko'k tugma. Qolganlari uning yonida kvadrat
  /// tugmalar (asosiy amal bo'lmasa — chegarali keng tugmalar).
  final bool primary;

  /// Faylni ulashadi yoki saqlaydi — himoyalangan ko'rinishda chiqmaydi
  /// ([DocViewerArgs.protected]).
  final bool exports;
}

/// Ko'ruvchi sahifasining ma'lumoti (`openDocViewer`).
@immutable
class DocViewerArgs {
  const DocViewerArgs({
    required this.title,
    required this.source,
    this.subtitle,
    this.actions = const [],
    this.protected = false,
    this.initialMode = DocViewerMode.pages,
    this.banner,
    this.errorCodes,
  });

  /// Hujjat nomi — tayyor matn (backend nomi bo'lsa, chaqiruvchi `serverText`
  /// qiladi; hujjatning o'z matni hech qachon o'girilmaydi). O'raladi, kesilmaydi.
  final String title;

  /// Nom ostidagi tur ("Namuna", "Hujjat ko'rinishi"); varaqlar soni
  /// ("· 2 bet") ko'ruvchining o'zi qo'shadi.
  final String? subtitle;

  final DocSource source;

  /// Pastki panel tugmalari (bo'sh — panel yo'q).
  final List<DocViewerAction> actions;

  /// Namuna: hujjat ekran rasmi, ekran yozuvi va uzatishdan himoyalangan
  /// (`ProtectedContent`), ulashish/saqlash tugmalari ([DocViewerAction.exports]) chiqmaydi.
  final bool protected;

  /// Ochilgandagi rejim (standart — asl ko'rinish). PDF manbada doim "Varaq".
  final DocViewerMode initialMode;

  /// Sarlavha ostidagi qator (masalan, to'ldirish foizi); pastga surilganda yig'iladi.
  final Widget? banner;

  /// Yuklash xatosi kodlarining o'z matnlari (`ErrorView.codes`), masalan
  /// bo'sh namuna uchun "Namunani ko'rsatib bo'lmadi".
  final Map<String, String>? errorCodes;
}
