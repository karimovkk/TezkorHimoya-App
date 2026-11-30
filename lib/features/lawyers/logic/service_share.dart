import 'package:tezkor_himoya_app/core/config/env.dart';

/// Mutaxassis xizmatini ulashish uchun ommaviy havola: web'dagi mutaxassis
/// sahifasi. Web: `app/[locale]/lawyers/[id]` (`localePrefix: "always"`).
///
/// [lang] — `uz` | `ru` | `en` (boshqasi — `uz`). Mutaxassis tanlanmagan
/// xizmatning ommaviy sahifasi yo'q — u ulashilmaydi.
String serviceShareUrl({required String lang, required String sellerUserId}) {
  final locale = const {'uz', 'ru', 'en'}.contains(lang) ? lang : 'uz';
  return '${Env.webBase}/$locale/lawyers/${Uri.encodeComponent(sellerUserId)}';
}
