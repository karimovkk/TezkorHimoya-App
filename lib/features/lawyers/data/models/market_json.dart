/// Marketplace JSON'ini o'qishdagi umumiy qoidalar (web normalizatorlari bilan bir xil).
///
/// Web manbalari: `law/lib/docTitle.ts` (`cleanDocTitle`), `law/lib/services/tenure.ts` (`verifiedAdvocateYears`).
library;

/// JS'dagi `a || b`: 0 bo'lsa keyingisi olinadi.
num orNum(num a, num b) => a != 0 ? a : b;

/// JS'dagi `Number(v)` (null, '' yoki son bo'lmasa null).
num? jsNumber(Object? v) {
  if (v == null) return null;
  if (v is bool) return v ? 1 : 0;
  if (v is num) return v.isFinite ? v : null;
  if (v is String) {
    if (v.isEmpty) return null;
    final t = v.trim();
    if (t.isEmpty) return 0;
    final n = num.tryParse(t);
    return n != null && n.isFinite ? n : null;
  }
  return null;
}

/// Advokatning tasdiqlangan guvohnoma bo'yicha yillari
/// (`advocate_active_experience_years`). null — yuborilmagan.
num? verifiedAdvocateYears(Map<String, dynamic> j) => jsNumber(j['advocate_active_experience_years']);

/// Barqaror saralash (JS `Array.sort` kabi teng elementlar tartibi saqlanadi).
List<T> stableSorted<T>(Iterable<T> items, int Function(T a, T b) compare) {
  final indexed = items.toList().asMap().entries.toList()
    ..sort((a, b) {
      final c = compare(a.value, b.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  return [for (final e in indexed) e.value];
}

// ── cleanDocTitle ─────────────────────────────────────────────────────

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

/// Katalog nomlaridagi fayl qoldiqlarini tozalaydi: boshidagi `_`, ortiqcha
/// bo'shliq, `.docx`, oxiridagi nuqta, kirill so'z ichidagi lotin harfi.
/// Faqat UUID bo'lsa — bo'sh matn.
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
