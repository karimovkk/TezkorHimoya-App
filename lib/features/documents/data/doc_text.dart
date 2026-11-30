/// Hujjat nomlari va fayl turlari uchun yordamchi funksiyalar.
///
/// Web manbalari: `law/lib/docTitle.ts` (`cleanDocTitle`, `cleanDocText`),
/// `law/lib/download.ts` (`mimeFromName`).
library;

final _leadingJunk = RegExp(r'^[_\s]+');
final _spaces = RegExp(r'[\s ]+');
final _fileExtension = RegExp(r'\.(docx?|pdf|rtf|odt|txt)$', caseSensitive: false);
final _uuidOnly = RegExp(r'^\{?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}?$', caseSensitive: false);
final _trailingDot = RegExp(r'([^\s.…]{3,})\.$');
final _latinLetter = RegExp(r'[A-Za-z]');
final _cyrillicLetter = RegExp(r'[Ѐ-ӿ]');

/// Kirill so'z ichidagi lotin "egizak" harflar (I ataylab yo'q: rim raqami).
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

/// Tavsif matni: boshidagi `_` va ortiqcha bo'shliqlar olib tashlanadi.
String cleanDocText(String raw) => raw.trim().replaceFirst(_leadingJunk, '').replaceAll(_spaces, ' ').trim();

/// Hujjat nomi: fayl qoldiqlari (`_`, `.docx`, oxiridagi nuqta), faqat
/// UUID'dan iborat nom ('' qaytadi) va kirill so'z ichidagi lotin harflar
/// tozalanadi.
String cleanDocTitle(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return '';
  s = s.replaceFirst(_leadingJunk, '');
  s = s.replaceAll(_spaces, ' ').trim();
  s = s.replaceFirst(_fileExtension, '');
  if (_uuidOnly.hasMatch(s)) return '';
  s = s.replaceFirstMapped(_trailingDot, (m) => m.group(1)!);
  s = _fixCyrillicHomoglyphs(s);
  return s.trim();
}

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

/// Fayl nomidan MIME turi (faqat hujjat fayllari uchun kerakli turlar).
String mimeFromName(String name) {
  final n = name.toLowerCase();
  if (n.endsWith('.pdf')) return 'application/pdf';
  if (n.endsWith('.docx')) return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
  if (n.endsWith('.doc')) return 'application/msword';
  return '';
}

/// MIME turidan fayl kengaytmasi ('' — noma'lum).
String extFromMime(String? mime) {
  final m = (mime ?? '').toLowerCase();
  if (m.contains('pdf')) return 'pdf';
  if (m.contains('wordprocessingml')) return 'docx';
  if (m.contains('msword')) return 'doc';
  return '';
}

/// `"snake_case"` → `"Snake case"` (noma'lum holat yoki maydon nomi uchun).
String humanizeSlug(String s) {
  final cleaned = s
      .replaceFirst(RegExp(r'^(fixture|service|area|category)[-_]', caseSensitive: false), '')
      .replaceAll(RegExp(r'[-_]+'), ' ')
      .trim();
  return cleaned.isEmpty ? s : cleaned[0].toUpperCase() + cleaned.substring(1);
}
