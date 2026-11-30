import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';

/// Server matni (faqat o'zbekcha keladi): o'zbek interfeysida — o'zi, ilova
/// yozuvida (kirill, yangi lotin — [serverTextLang]); ru/en da va kod
/// ko'rinishida bo'lsa — '' (o'rniga ilovaning o'z matni ishlatiladi).
///
/// [lang] — til kodi yoki lokal tegi (`uz`, `uz_Cyrl`, `ru`).
String uzOnlyServerText(String text, String lang) {
  final t = text.trim();
  if (lang.split(RegExp('[-_]')).first.toLowerCase() != 'uz' || t.isEmpty || ApiError.isCodeLike(t)) return '';
  return serverTextLang(lang, t);
}
