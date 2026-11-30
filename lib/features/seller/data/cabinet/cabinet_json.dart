/// Kabinet bo'limi uchun qo'shimcha JSON o'qish yordamchilari (web
/// normalizatorlaridagi `day`, `cleanDocTitle` ko'chirmasi).
library;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `YYYY-MM-DD` (ISO matnning birinchi 10 belgisi).
String dayOf(Object? v) {
  final s = str(v).trim();
  return s.length > 10 ? s.substring(0, 10) : s;
}

/// Birinchi null bo'lmagan qiymat (JS `a ?? b ?? c`). Bo'sh matn ham qiymat.
Object? firstNonNull(List<Object?> values) {
  for (final v in values) {
    if (v != null) return v;
  }
  return null;
}

final _leading = RegExp(r'^[_\s]+');
final _spaces = RegExp(r'[\s ]+');
final _fileExt = RegExp(r'\.(docx?|pdf|rtf|odt|txt)$', caseSensitive: false);
final _uuidOnly = RegExp(r'^\{?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}?$', caseSensitive: false);
final _trailingDot = RegExp(r'([^\s.…]{3,})\.$');

/// Mijoz yozgan matn: boshidagi `_` va ortiqcha bo'shliqlar olib tashlanadi.
String cleanDocText(String raw) => raw.trim().replaceFirst(_leading, '').replaceAll(_spaces, ' ').trim();

/// Katalog nomi: fayl kengaytmasi va oxiridagi nuqta olib tashlanadi; faqat
/// UUID bo'lsa — bo'sh (`law/lib/docTitle.ts`).
String cleanDocTitle(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return '';
  s = s.replaceFirst(_leading, '').replaceAll(_spaces, ' ').trim();
  s = s.replaceFirst(_fileExt, '');
  if (_uuidOnly.hasMatch(s)) return '';
  s = s.replaceFirstMapped(_trailingDot, (m) => m.group(1)!);
  return s.trim();
}
