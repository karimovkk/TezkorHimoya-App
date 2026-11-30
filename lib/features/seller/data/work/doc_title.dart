/// Hujjat va xizmat nomlarini tozalash (DOCX fayl nomidan qolgan
/// belgilar: boshidagi `_`, oxiridagi nuqta, kengaytma, ortiqcha bo'shliq).
///
/// Web: `cleanDocTitle`, `cleanDocText` (`law/lib/docTitle.ts`).
library;

final _lead = RegExp(r'^[_\s]+');
final _spaces = RegExp(r'[\s ]+');
final _fileExt = RegExp(r'\.(docx?|pdf|rtf|odt|txt)$', caseSensitive: false);
final _uuidOnly = RegExp(r'^\{?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}?$', caseSensitive: false);
final _trailingDot = RegExp(r'([^\s.…]{3,})\.$');
final _latin = RegExp(r'[A-Za-z]');
final _cyrillic = RegExp(r'[Ѐ-ӿ]');

/// Kirill so'z ichidagi lotin "egizak" harflar (`I` ataylab yo'q — rim raqami).
const _twin = {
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

/// Tavsif (nasr): faqat boshidagi `_` va ortiqcha bo'shliqlar olinadi.
String cleanDocText(String raw) => raw.trim().replaceFirst(_lead, '').replaceAll(_spaces, ' ').trim();

/// Sarlavha: kengaytma, oxiridagi nuqta va faqat UUID bo'lgan nom olinadi.
String cleanDocTitle(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return '';
  s = s.replaceFirst(_lead, '').replaceAll(_spaces, ' ').trim();
  s = s.replaceFirst(_fileExt, '');
  if (_uuidOnly.hasMatch(s)) return '';
  s = s.replaceFirstMapped(_trailingDot, (m) => m.group(1)!);
  return _fixHomoglyphs(s).trim();
}

String _fixHomoglyphs(String s) {
  final cyr = _cyrillic.allMatches(s).length;
  final lat = _latin.allMatches(s).length;
  if (cyr == 0 || lat >= cyr) return s;
  final chars = s.runes.map(String.fromCharCode).toList();
  for (var i = 0; i < chars.length; i++) {
    final twin = _twin[chars[i]];
    if (twin == null) continue;
    final prev = i > 0 ? chars[i - 1] : '';
    final next = i + 1 < chars.length ? chars[i + 1] : '';
    if (_latin.hasMatch(prev) || _latin.hasMatch(next)) continue;
    if (!_cyrillic.hasMatch(prev) && !_cyrillic.hasMatch(next)) continue;
    chars[i] = twin;
  }
  return chars.join();
}
