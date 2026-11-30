/// Mutaxassis gaplashadigan tillar: backenddagi har xil yozuvni bitta kodga
/// keltirish.
///
/// Backend tillarni aralash beradi: kod (`uz`, `ru`) yoki nom ("O‘zbekcha",
/// "Ruscha", "Русский"). Avval filtr ularni alohida variant qilardi —
/// "O'zbek" ikki marta chiqib, har biri mutaxassislarning faqat bir qismini
/// topardi. Endi hammasi kodga keltiriladi.
library;

import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

/// Ma'lum til kodlari (variantlar tartibi ham shu).
const languageKeys = ['uz', 'ru', 'en', 'kaa', 'tr', 'ar'];

const _codes = {
  'uz': 'uz',
  'uzb': 'uz',
  'uz-latn': 'uz',
  'uz_latn': 'uz',
  'uz-cyrl': 'uz',
  'uz_cyrl': 'uz',
  'ru': 'ru',
  'rus': 'ru',
  'en': 'en',
  'eng': 'en',
  'kaa': 'kaa',
  'tr': 'tr',
  'tur': 'tr',
  'ar': 'ar',
  'ara': 'ar',
};

/// Til nomlarining o'zaklari (lotinlashtirilgan, apostrofsiz, kichik harfda).
const _stems = <(String, List<String>)>[
  ('uz', ['ozbek', 'uzbek']),
  ('ru', ['rus']),
  ('en', ['ingliz', 'english', 'angliy']),
  ('kaa', ['qoraqalpoq', 'karakalpak', 'qaraqalpaq']),
  ('tr', ['turk', 'turet']),
  ('ar', ['arab']),
];

final _apostrophes = RegExp("[’'ʻʼ`‘]");

/// Til kodi: ma'lum bo'lsa [languageKeys] dan biri, aks holda kichik harfli
/// matnning o'zi ('' — bo'sh).
String languageKeyOf(String raw) {
  final s = raw.trim().toLowerCase();
  if (s.isEmpty) return '';
  final code = _codes[s];
  if (code != null) return code;
  final n = UzTranslit.cyrToLat(s).toLowerCase().replaceAll(_apostrophes, '');
  for (final (key, stems) in _stems) {
    if (stems.any(n.startsWith)) return key;
  }
  return s;
}
