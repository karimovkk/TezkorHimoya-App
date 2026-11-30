/// Profil formasi variantlari: viloyatlar, tillar, advokatlik tuzilmasi
/// (web `REGION_KEYS`, `LANG_KEYS`, `structureOptions`).
library;

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/regions/region_keys.dart';
import 'package:tezkor_himoya_app/core/regions/region_label.dart';

/// 14 ta viloyat (2026-11-18, foydalanuvchi qarori), shu tartibda: Toshkent
/// shahri, keyin o'zbekcha alifbo bo'yicha. Backendning 14 ta qat'iy kaliti
/// (2026-11-21, MOBILE §4) — boshqa qiymat 422 `region_invalid` qaytaradi.
const regionKeys = regionKeyOrder;

const languageKeys = ['uz', 'ru', 'en', 'kaa', 'tr', 'ar'];

const structureKeys = ['byuro', 'firma', 'hayat'];

/// Backend viloyati — kalit (`tashkent`; 2026-11-21 dan doim shunday) yoki
/// eski oddiy matn ("Toshkent shahri", "Tashkent region", "Chirchiq"): kalitga
/// keltiriladi (yadrodagi moslash — interfeys tiliga bog'liq emas), topilmasa
/// matnning o'zi qoladi (web `regionKeyOf`). [l] — eski imzo uchun.
String regionKeyOf(AppLocalizations l, String value) {
  final s = value.trim();
  final key = regionKeyFrom(s);
  return key.isEmpty ? s : key;
}

/// Viloyat nomi — yadrodagi [regionLabelOf] (bugun qisqa nom; egasi qarori 4
/// — backend nomi `GET /regions`); kalitga mos kelmaydigan eski matn — o'zi,
/// ilova yozuvida.
String regionLabel(AppLocalizations l, String value) => regionLabelOf(l, value);

String languageLabel(AppLocalizations l, String key) => switch (key) {
  'uz' => l.sellerCabinetLangUz,
  'ru' => l.sellerCabinetLangRu,
  'en' => l.sellerCabinetLangEn,
  'kaa' => l.sellerCabinetLangKaa,
  'tr' => l.sellerCabinetLangTr,
  'ar' => l.sellerCabinetLangAr,
  _ => key,
};

String structureLabel(AppLocalizations l, String key) => switch (key) {
  'byuro' => l.sellerCabinetStructureByuro,
  'firma' => l.sellerCabinetStructureFirma,
  'hayat' => l.sellerCabinetStructureHayat,
  _ => key,
};
