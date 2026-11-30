import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/uz_script.dart';
import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

/// Ilova interfeysidagi o'zbek yozuvi.
enum UzScript { latin, latinNew, cyrillic }

/// Til sozlamasidagi o'zbek yozuvi (2026-11-18): `uz` — eski (amaldagi) lotin,
/// standart; `uz_Latn` — yangi lotin alifbosi; `uz_Cyrl` — kirill. Boshqa
/// tillar — `null`. (`Locale` variant tegini bilmaydi, shuning uchun yangi lotin
/// `Latn` skript kodi bilan ajratiladi.)
UzScript? uzScriptOf(Locale locale) {
  if (locale.languageCode != 'uz') return null;
  return switch (locale.scriptCode) {
    'Cyrl' => UzScript.cyrillic,
    'Latn' => UzScript.latinNew,
    _ => UzScript.latin,
  };
}

/// Backenddan kelgan o'zbekcha matnni ilova yozuviga moslaydi (2026-11-18,
/// foydalanuvchi qarori: kirill tanlansa backend matnlari ham avtomatik
/// o'giriladi). Kirillda keladigan matn (masalan, xizmat kategoriyalari)
/// lotin interfeysda (va inglizchada) lotinga o'giriladi; ruscha interfeysda
/// matn o'zgarmaydi.
///
/// Faqat backendning katalog va tizim matni uchun: foydalanuvchi yozgan matn
/// (chat xabari, izoh, sharh), ism, telefon, ID, havola va summalar
/// o'zgartirilmaydi — ularga bu funksiya chaqirilmaydi.
///
/// Himoya: ruscha matn (kirill, lekin o'zbekcha emas — `ы`, `щ`, ruscha
/// yordamchi so'zlar) lotinga, inglizcha matn ("Not Found", "Field required")
/// kirill va yangi lotinga o'girilmaydi. Natija (matn, yozuv) bo'yicha
/// cheklangan keshda saqlanadi — uzun matnlar (huquqiy hujjat, AI javobi) har
/// qayta chizishda qayta o'girilmaydi.
String serverText(BuildContext context, String? text) => serverTextFor(Localizations.localeOf(context), text);

/// [serverText] ning `BuildContext` siz varianti.
String serverTextFor(Locale locale, String? text) {
  final s = text ?? '';
  if (s.isEmpty) return s;
  final target = _targetOf(locale);
  if (target == null) return s;
  return _memo[target.index].get(s, (s) => _convert(s, target));
}

/// [serverText] — `BuildContext` siz, tarjimalar ([l], `localeName`: `uz`,
/// `uz_Cyrl`, `uz_Latn`, `ru`, `en`) yozuvi bo'yicha: matn yordamchilari
/// (`notificationText(l, …)`, `legalDocTitle(l, …)`) uchun.
String serverTextIn(AppLocalizations l, String? text) => serverTextFor(localeOfName(l.localeName), text);

/// Lokal nomi (`uz_Cyrl`, `uz-Latn`, `ru`) → lokal (yozuv kodi bilan).
Locale localeOfName(String name) {
  final parts = name.trim().split(RegExp('[-_]'));
  final code = parts.first.toLowerCase();
  if (code != 'uz' || parts.length < 2) return Locale(code);
  return switch (parts[1].toLowerCase()) {
    'cyrl' => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
    'latn' => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn'),
    _ => const Locale('uz'),
  };
}

/// [serverTextFor] — [lang] til kodi yoki tegi bilan (`uz`, `uz_Cyrl`,
/// `uz-Latn`, `ru`, `en`). Oddiy `uz` bo'lsa yozuv ilova tilidan
/// ([uzScriptTag] — `Intl.defaultLocale`): `localizeServerText`,
/// `fieldErrorsOf` kabi faqat til kodini oladigan yordamchilar uchun.
String serverTextLang(String lang, String? text) => serverTextFor(serverLocaleOf(lang), text);

/// [lang] (til kodi yoki tegi) → lokal; oddiy `uz` — ilova yozuvi bilan.
Locale serverLocaleOf(String lang) {
  final base = lang.trim().split(RegExp('[-_]')).first.toLowerCase();
  if (base != 'uz') return Locale(base);
  return switch (uzScriptTag(lang.trim())) {
    'cyrl' => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'),
    'latn' => const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Latn'),
    _ => const Locale('uz'),
  };
}

/// Backend tarjimalari xaritasidan ([i18n]: `label_i18n`, `text_i18n` —
/// kalitlari `uz_latn`, `uz_cyrl`, `uz`, `ru`, `en`) ilova tilidagi matn,
/// bo'lmasa [fallback] (backendning asosiy matni) — ikkalasi ham [serverText]
/// bilan. Kirill interfeysda backend bergan kirill matni (`uz_cyrl`)
/// avtomatik o'girilgandan ustun.
String serverI18n(BuildContext context, Map<String, String> i18n, String fallback) =>
    serverI18nFor(Localizations.localeOf(context), i18n, fallback);

/// [serverI18n] ning `BuildContext` siz varianti.
String serverI18nFor(Locale locale, Map<String, String> i18n, String fallback) {
  String? at(String key) {
    for (final e in i18n.entries) {
      if (e.key.trim().toLowerCase().replaceAll('-', '_') == key && e.value.trim().isNotEmpty) return e.value.trim();
    }
    return null;
  }

  final script = uzScriptOf(locale);
  final own = switch (script) {
    UzScript.cyrillic => at('uz_cyrl') ?? at('uz_latn') ?? at('uz'),
    UzScript.latin || UzScript.latinNew => at('uz_latn') ?? at('uz') ?? at('uz_cyrl'),
    null => at(locale.languageCode),
  };
  return serverTextFor(locale, own ?? fallback);
}

/// Kesh hajmi (har yozuv uchun alohida).
const _memoCapacity = 1024;

final _memo = List.generate(_Target.values.length, (_) => _Memo(_memoCapacity), growable: false);

/// Testlar uchun: keshdagi yozuvlar soni (hamma yozuvlar bo'yicha).
@visibleForTesting
int get serverTextCacheLength => _memo.fold(0, (n, m) => n + m.length);

/// Testlar uchun: keshni tozalaydi.
@visibleForTesting
void clearServerTextCache() {
  for (final m in _memo) {
    m.clear();
  }
}

enum _Target { cyrillic, latinNew, latin, english }

_Target? _targetOf(Locale locale) => switch (uzScriptOf(locale)) {
  UzScript.cyrillic => _Target.cyrillic,
  UzScript.latinNew => _Target.latinNew,
  UzScript.latin => _Target.latin,
  null => locale.languageCode == 'en' ? _Target.english : null,
};

final _latinLetter = RegExp('[A-Za-z]');
final _cyrLetter = RegExp('[Ѐ-ӿ]');

/// Qo'shtirnoq ichidagi bo'laklar (xizmat, hujjat nomi kabi qo'yilgan qiymatlar).
final _quoted = RegExp(r'«[^»]*»|"[^"]*"|“[^”]*”|„[^“”]*[“”]');

/// Matnning asosiy yozuvi lotinmi: qo'shtirnoqdan tashqaridagi harflar bo'yicha
/// (lotin shablon ichidagi kirill nom — «Оилавий низолар» xizmati — lotin;
/// "IT Park резиденти бўлиш" — kirill, lotin brend ataylab qoldirilgan).
bool _latinBase(String s) {
  var outside = s.replaceAll(_quoted, ' ');
  if (!_latinLetter.hasMatch(outside) && !_cyrLetter.hasMatch(outside)) outside = s;
  return _latinLetter.allMatches(outside).length > _cyrLetter.allMatches(outside).length;
}

String _convert(String s, _Target t) {
  final cyr = UzTranslit.hasCyrillic(s);
  // Kirilldagi o'zbekcha matn lotinga o'giriladi; ruscha — o'zgarishsiz.
  final lat = cyr && !_looksRussian(s) ? UzTranslit.cyrToLat(s) : s;
  return switch (t) {
    // Asosan lotin matn kirillga (ichidagi kirill bo'laklar o'zgarmaydi);
    // asosan kirill matn (lotin brend bilan) va inglizcha matn — o'zgarishsiz.
    _Target.cyrillic =>
      !_latinLetter.hasMatch(s) || (cyr && !_latinBase(s)) || _looksEnglish(s) ? s : UzTranslit.latToCyr(s),
    _Target.latinNew => _looksEnglish(lat) ? lat : UzTranslit.latToNew(lat),
    // Yangi alifbodagi matn (Ö, Ş…) ham hozirgi lotinga qaytariladi.
    _Target.latin => UzTranslit.newToLat(lat),
    // Inglizcha interfeys: o'zbekcha kirill lotinda o'qish oson.
    _Target.english => lat,
  };
}

/// O'zbek kirilidagi (ruschada yo'q) harflar.
final _uzCyrLetter = RegExp('[ЎўҚқҒғҲҳ]');

/// Ruscha belgi (`ы`, `щ`) yoki gap ichidagi ruscha yordamchi so'z
/// (o'zbekchada yo'q; "а)" kabi band belgilari hisobga olinmaydi).
final _ruMarker = RegExp(
  r'[ыЫщЩ]|(?<!\p{L})(?:и|в|во|на|не|по|для|что|это|как|или|при|без|с|к|до|за|но|а)(?=\s+\p{L})',
  unicode: true,
  caseSensitive: false,
);

/// Ruscha so'z oxiri (fe'l, sifat, ot qo'shimchalari: "сохранить",
/// "новый", "оплата отменена"…), o'zbekchada uchramaydiganlari.
final _ruEnding = RegExp(
  r'\p{L}{2,}(?:ться|тся|ть|ся|ый|ая|ое|ые|ого|его|ому|ему|ешь|ются|ение|ание|ость|ую|юю)(?!\p{L})',
  unicode: true,
  caseSensitive: false,
);

/// Kirill matn o'zbekcha emas, ruschami: o'zbekcha harfi yo'q va ruscha
/// belgisi bor ("Консультация юриста по семейным делам"). Tekshirilgan:
/// ilovaning 3 191 ta o'zbekcha kirill matni va production'dagi xizmat
/// kategoriyalari, xizmat nomlarida — xato topilmaydi; qisqa ruscha so'z
/// ("Отмена") aniqlanmasligi mumkin.
bool _looksRussian(String s) => !_uzCyrLetter.hasMatch(s) && (_ruMarker.hasMatch(s) || _ruEnding.hasMatch(s));

/// Inglizcha yordamchi va texnik so'zlar (o'zbek lotin matnida uchramaydi).
/// Aralash backend xabarlaridagi "phone", "user", "order" kabi otlar bu
/// ro'yxatda yo'q — ular o'zbekcha gap ichida keladi.
final _enWord = RegExp(
  r"(?<![A-Za-z'’ʻʼ])(?:the|and|of|to|are|was|were|be|been|you|your|for|with|this|that|these|from|not|have|has"
  r'|will|would|should|must|please|an|by|if|its|we|our|they|their|there|which|what|when|than|into|only|yes'
  r'|field|required|error|found|invalid|valid|value|internal|allowed|method|input|string|missing|unauthorized'
  r"|forbidden|unavailable|gateway|timeout|exceeded|denied|already|exists|failed|too|many|requests)(?![A-Za-z'’ʻʼ])",
  caseSensitive: false,
);

final _latinWord = RegExp(r"[A-Za-z]+(?:['’ʻʼ][A-Za-z]+)*");

/// Lotin matn o'zbekcha emas, inglizchami: inglizcha so'zlar kamida 15 % va
/// kamida ikkita, yoki uch so'zgacha qisqa matnda bittasi ("Not Found").
bool _looksEnglish(String s) {
  final hits = _enWord.allMatches(s).length;
  if (hits == 0) return false;
  final words = _latinWord.allMatches(s).length;
  if (words <= 3) return true;
  return hits >= 2 && hits * 100 >= words * 15;
}

/// Kichik LRU kesh: oxirgi ishlatilgan [capacity] ta matn.
final class _Memo {
  _Memo(this.capacity);

  final int capacity;
  // Map literal — LinkedHashMap: qo'shilish tartibini saqlaydi (eng eskisi birinchi).
  final _map = <String, String>{};

  int get length => _map.length;

  void clear() => _map.clear();

  String get(String key, String Function(String) compute) {
    final hit = _map.remove(key);
    if (hit != null) return _map[key] = hit;
    final value = compute(key);
    _map[key] = value;
    if (_map.length > capacity) _map.remove(_map.keys.first);
    return value;
  }
}
