import 'package:intl/intl.dart';

import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

/// Formatlash yordamchilari (`date_format`, `money`) uchun o'zbek yozuvi:
/// `cyrl` (kirill), `latn` (yangi lotin alifbosi) yoki null (hozirgi lotin
/// yoki boshqa til).
///
/// [lang] — til kodi (`uz`, `ru`, `en`) yoki lokal tegi (`uz_Cyrl`, `uz-Latn`).
/// Oddiy `uz` bo'lsa, yozuv `Intl.defaultLocale` dan olinadi: ilova ildizi uni
/// kirill va yangi lotin tanlanganda `uz_Cyrl` / `uz_Latn` ga o'rnatadi (aks
/// holda null — avvalgidek). Shu sababli ekranlardagi
/// `formatDatePattern(d, pattern, lang)` kabi chaqiruvlar ham ilova yozuviga mos chiqadi.
String? uzScriptTag(String lang) {
  final own = _tag(lang);
  if (own != null || _base(lang) != 'uz') return own;
  final current = Intl.defaultLocale;
  return current == null || _base(current) != 'uz' ? null : _tag(current);
}

/// Hozirgi lotindagi matnni ([uzScriptTag] bo'yicha) ilova yozuviga o'giradi:
/// `intl` natijalari (oy, hafta kuni) va h.k.
String inUzScript(String text, String lang) => switch (uzScriptTag(lang)) {
  'cyrl' => UzTranslit.latToCyr(text),
  'latn' => UzTranslit.latToNew(text),
  _ => text,
};

String _base(String lang) => lang.split(RegExp('[-_]')).first.toLowerCase();

String? _tag(String lang) {
  final parts = lang.toLowerCase().split(RegExp('[-_]'));
  if (parts.first != 'uz' || parts.length < 2) return null;
  return switch (parts[1]) {
    'cyrl' => 'cyrl',
    'latn' => 'latn',
    _ => null,
  };
}
