import 'package:intl/intl.dart';

import 'package:tezkor_himoya_app/core/utils/uz_script.dart';

/// Sana va vaqt formatlari. Server vaqti UTC keladi ([dateOf]) — bu yerda
/// mahalliy vaqtga o'giriladi.
///
/// `lang` — til kodi (`uz`, `ru`, `en`) yoki lokal tegi (`uz_Cyrl`,
/// `uz_Latn` — `AppLocalizations.localeName`, `Locale.toString()`). `intl` da
/// faqat `uz` (lotin) ma'lumoti bor: oy va hafta kuni nomlari undan olinib,
/// kirill va yangi lotin uchun o'giriladi (`noyabr` → `ноябрь`). Oddiy `uz`
/// berilsa, yozuv ilova tilidan olinadi ([uzScriptTag]).
String _loc(String lang) => switch (_base(lang)) {
  'ru' => 'ru',
  'en' => 'en',
  _ => 'uz',
};

String _base(String lang) => lang.split(RegExp('[-_]')).first.toLowerCase();

/// [lang] (`uz`/`ru`/`en`) ga [localeName] dagi o'zbek yozuvini qo'shadi:
/// `AppLocalizations.localeName` `uz_Cyrl` bo'lsa va [lang] `uz` bo'lsa —
/// `uz_Cyrl`. Tillar farq qilsa — [lang] o'zi.
String dateLocale(String lang, String localeName) => _base(localeName) == _base(lang) ? localeName : lang;

/// `13.11.2026`
String formatDate(DateTime? d) => d == null ? '' : DateFormat('dd.MM.yyyy').format(d.toLocal());

/// `13.11.2026, 14:05`
String formatDateTime(DateTime? d) => d == null ? '' : DateFormat('dd.MM.yyyy, HH:mm').format(d.toLocal());

/// `14:05`
String formatTime(DateTime? d) => d == null ? '' : DateFormat('HH:mm').format(d.toLocal());

/// `13 noyabr 2026` (kirillda `13 ноябрь 2026`).
String formatLongDate(DateTime? d, String lang) => d == null ? '' : formatDatePattern(d, 'd MMMM y', lang);

/// [pattern] (`intl` qolipi, masalan `d MMMM`, `EEEE`) bo'yicha mahalliy
/// vaqtda — oy/kun nomlari ilova yozuvida. `intl` ma'lumoti yuklanmagan
/// bo'lsa (masalan, testda) — raqamli sana.
String formatDatePattern(DateTime d, String pattern, String lang) {
  try {
    return inUzScript(DateFormat(pattern, _loc(lang)).format(d.toLocal()), lang);
  } catch (_) {
    return formatDate(d);
  }
}

/// Chat ro'yxati uchun: bugun bo'lsa vaqt, bo'lmasa sana.
String formatShort(DateTime? d) {
  if (d == null) return '';
  final l = d.toLocal();
  final now = DateTime.now();
  if (l.year == now.year && l.month == now.month && l.day == now.day) return formatTime(l);
  return formatDate(l);
}

/// `mm:ss` — taymerlar uchun.
String formatCountdown(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final m = s ~/ 60;
  final r = s % 60;
  return '${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
}
