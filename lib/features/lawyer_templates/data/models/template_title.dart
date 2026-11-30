/// Shablon nomlari katalogga DOCX fayl nomlaridan kelgan — fayl tizimi
/// qoldiqlari tozalanadi (web `law/lib/docTitle.ts`, `cleanDocTitle` /
/// `cleanDocText` qoidalari; mijozning hujjatlar katalogidagi bilan bir xil,
/// bo'limlar bir-birini import qilmagani uchun shu yerda).
abstract final class TemplateTitle {
  static final _leadingJunk = RegExp(r'^[_\s]+');
  static final _spaces = RegExp(r'[\s ]+');
  static final _fileExtension = RegExp(r'\.(docx?|pdf|rtf|odt|txt)$', caseSensitive: false);
  static final _uuidOnly = RegExp(
    r'^\{?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}?$',
    caseSensitive: false,
  );
  static final _trailingDot = RegExp(r'([^\s.…]{3,})\.$');
  static final _latinLetter = RegExp('[A-Za-z]');
  static final _cyrillicLetter = RegExp('[Ѐ-ӿ]');

  /// Kirill so'z ichidagi lotin "egizak" harflar (I ataylab yo'q: rim raqami).
  static const _cyrillicTwin = {
    'A': 'А', 'B': 'В', 'C': 'С', 'E': 'Е', 'H': 'Н', 'K': 'К', 'M': 'М', 'O': 'О', //
    'P': 'Р', 'T': 'Т', 'X': 'Х', 'a': 'а', 'c': 'с', 'e': 'е', 'o': 'о', 'p': 'р', 'x': 'х',
  };

  /// Tavsif: boshidagi `_` va ortiqcha bo'shliqlar olib tashlanadi.
  static String text(String raw) => raw.trim().replaceFirst(_leadingJunk, '').replaceAll(_spaces, ' ').trim();

  /// Nom: `_`, `.docx`, oxiridagi nuqta, faqat UUID'dan iborat nom ('') va
  /// kirill so'z ichidagi lotin harflar tozalanadi.
  static String clean(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return '';
    s = s.replaceFirst(_leadingJunk, '').replaceAll(_spaces, ' ').trim();
    s = s.replaceFirst(_fileExtension, '');
    if (_uuidOnly.hasMatch(s)) return '';
    s = s.replaceFirstMapped(_trailingDot, (m) => m.group(1)!);
    return _fixHomoglyphs(s).trim();
  }

  static String _fixHomoglyphs(String s) {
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
}
