import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/regions/region_catalog.dart';
import 'package:tezkor_himoya_app/core/regions/region_keys.dart';

/// Egasi qarori 4 (2026-11-23, ochiq): hudud nomi — backendning to'liq nomi
/// (`GET /regions`: "Samarqand viloyati", "Самаркандская область") yoki
/// bugungi qisqa nom ("Samarqand", "Самарканд"). Qaror chiqquncha bugungi
/// ko'rinish qoladi (false). Yoqilsa hamma yordamchi ([regionLabelOf] orqali
/// `uzRegionLabel`, `regionName`, `regionLabel`, `ClientLabels.region`)
/// backend nomini ko'rsatadi. Diqqat: 320 pt ×2 da ruscha uzun so'z
/// ("Сурхандарьинская") tor kartalarga sig'maydi — yoqishdan oldin
/// `org_member_tile`, mijozlar bazasi kartalari va eski testlar tuzatiladi.
const regionFullLabels = false;

/// Hudud nomi ilova tilida: kalit (`samarkand`) yoki eski erkin matn
/// ("Samarqand viloyati", "г. Ташкент").
///
/// - [full] false (bugungi ko'rinish, [regionFullLabels]) — 14 kalitning
///   qisqa nomi (`regionsShort*`);
/// - [full] true — backend nomi ([RegionCatalog.current]: `uz` — `uz_latn`,
///   yangi lotin — `uz_latn` dan o'girilgan, kirill — `uz_cyrl`, `ru`, `en`),
///   yuklanmagan bo'lsa — ARB'dagi xuddi shu nom (`regions*`: oflayn va onlayn
///   nom farq qilmaydi);
/// - backend bergan qo'shimcha (14 tadan tashqari) kalit — doim backend nomi;
/// - kalitga mos kelmaydigan eski matn — o'zi, ilova yozuvida ([serverTextIn]).
///
/// [strict] — faqat kalit (yoki boshqa tizim kaliti) nomga aylanadi; odam
/// yozgan matn ("Toshkent, Chilonzor") taxmin qilinmay o'zicha qoladi
/// (mijozlar bazasi kabi joylar uchun).
///
/// Bo'sh qiymat — ''. Xom kalit (`tashkent`) hech qachon ko'rsatilmaydi.
String regionLabelOf(AppLocalizations l, String keyOrText, {bool strict = false, bool full = regionFullLabels}) {
  final raw = keyOrText.trim();
  if (raw.isEmpty) return '';
  final catalog = RegionCatalog.current.value;
  final key = catalog.has(raw) ? raw : (strict ? regionKeyExact(raw) : regionKeyFrom(raw));
  if (key.isEmpty) return serverTextIn(l, raw);
  if (!full) {
    final short = regionShortLabel(l, key);
    if (short.isNotEmpty) return short;
  }
  final fallback = regionArbLabel(l, key);
  final labels = catalog.labelsOf(key);
  if (labels.isEmpty) return fallback.isNotEmpty ? fallback : serverTextIn(l, raw);
  return serverI18nFor(localeOfName(l.localeName), labels, fallback.isNotEmpty ? fallback : raw);
}

/// 14 kalitning to'liq ARB nomi — backend nomi bilan bir xil ('' — noma'lum kalit).
String regionArbLabel(AppLocalizations l, String key) => switch (key) {
  'tashkent' => l.regionsTashkent,
  'andijan' => l.regionsAndijan,
  'bukhara' => l.regionsBukhara,
  'fergana' => l.regionsFergana,
  'jizzakh' => l.regionsJizzakh,
  'namangan' => l.regionsNamangan,
  'navoi' => l.regionsNavoi,
  'kashkadarya' => l.regionsKashkadarya,
  'karakalpakstan' => l.regionsKarakalpakstan,
  'samarkand' => l.regionsSamarkand,
  'syrdarya' => l.regionsSyrdarya,
  'surkhandarya' => l.regionsSurkhandarya,
  'tashkent_region' => l.regionsTashkentRegion,
  'khorezm' => l.regionsKhorezm,
  _ => '',
};

/// 14 kalitning bugungi qisqa nomi ('' — noma'lum kalit).
String regionShortLabel(AppLocalizations l, String key) => switch (key) {
  'tashkent' => l.regionsShortTashkent,
  'andijan' => l.regionsShortAndijan,
  'bukhara' => l.regionsShortBukhara,
  'fergana' => l.regionsShortFergana,
  'jizzakh' => l.regionsShortJizzakh,
  'namangan' => l.regionsShortNamangan,
  'navoi' => l.regionsShortNavoi,
  'kashkadarya' => l.regionsShortKashkadarya,
  'karakalpakstan' => l.regionsShortKarakalpakstan,
  'samarkand' => l.regionsShortSamarkand,
  'syrdarya' => l.regionsShortSyrdarya,
  'surkhandarya' => l.regionsShortSurkhandarya,
  'tashkent_region' => l.regionsShortTashkentRegion,
  'khorezm' => l.regionsShortKhorezm,
  _ => '',
};
