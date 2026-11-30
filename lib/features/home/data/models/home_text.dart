/// Bosh sahifa normalizatorlari uchun matn yordamchilari.
///
/// `cleanDocTitle` — web `law/lib/docTitle.ts` dan (xizmat nomlaridagi
/// fayl qoldiqlari). Bo'limlar bir-birini import qilmagani uchun shu yerda.
library;

final _fileExtension = RegExp(r'\.(docx?|pdf|rtf|odt|txt)$', caseSensitive: false);
final _uuidOnly = RegExp(r'^\{?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}?$', caseSensitive: false);
final _latinLetter = RegExp('[A-Za-z]');
final _cyrillicLetter = RegExp('[Ѐ-ӿ]');
const _cyrillicTwin = {
  'A': 'А',
  'B': 'В',
  'C': 'С',
  'E': 'Е',
  'H': 'Н',
  'K': 'К',
  'M': 'М',
  'O': 'О',
  'P': 'Р',
  'T': 'Т',
  'X': 'Х',
  'a': 'а',
  'c': 'с',
  'e': 'е',
  'o': 'о',
  'p': 'р',
  'x': 'х',
};

String _fixCyrillicHomoglyphs(String s) {
  final cyrillic = _cyrillicLetter.allMatches(s).length;
  final latin = _latinLetter.allMatches(s).length;
  if (cyrillic == 0 || latin >= cyrillic) return s;
  final chars = s.runes.map(String.fromCharCode).toList();
  for (var i = 0; i < chars.length; i++) {
    final twin = _cyrillicTwin[chars[i]];
    if (twin == null) continue;
    final prev = i > 0 ? chars[i - 1] : '';
    final next = i + 1 < chars.length ? chars[i + 1] : '';
    if (_latinLetter.hasMatch(prev) || _latinLetter.hasMatch(next)) continue;
    if (!_cyrillicLetter.hasMatch(prev) && !_cyrillicLetter.hasMatch(next)) continue;
    chars[i] = twin;
  }
  return chars.join();
}

/// Katalog nomini tozalaydi (boshidagi `_`, `.docx`, oxiridagi nuqta,
/// kirill so'z ichidagi lotin harfi). Faqat UUID bo'lsa — ''.
String cleanDocTitle(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return '';
  s = s.replaceFirst(RegExp(r'^[_\s]+'), '');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  s = s.replaceFirst(_fileExtension, '');
  if (_uuidOnly.hasMatch(s)) return '';
  s = s.replaceFirstMapped(RegExp(r'([^\s.…]{3,})\.$'), (m) => m[1]!);
  s = _fixCyrillicHomoglyphs(s);
  return s.trim();
}

// `personName` va `initials` — 2026-11-20 dan `core/utils/person_name.dart`
// (Buyurtmalar ham ishlatadi).

/// Ism (birinchi so'z) — salomlashish uchun.
String firstName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.isEmpty ? '' : parts.first;
}

/// Tarjimasi yo'q slug'ni o'qiladigan qiladi (web `lawyers.ts` → `humanizeSlug`).
String humanizeSlug(String s) {
  final cleaned = s
      .replaceFirst(RegExp(r'^(fixture|service|area|category)[-_]', caseSensitive: false), '')
      .replaceAll(RegExp(r'[-_]+'), ' ')
      .trim();
  return cleaned.isEmpty ? s : cleaned[0].toUpperCase() + cleaned.substring(1);
}
