/// Buyurtma ma'lumotlari uchun yordamchi funksiyalar (nom tozalash, JSON).
///
/// Bo'limlar bir-birini import qilolmaydi, shuning uchun `documents`
/// bo'limidagi kabi kichik nusxa (web: `law/lib/docTitle.ts`).
library;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

final _leadingJunk = RegExp(r'^[_\s]+');
final _spaces = RegExp(r'[\s ]+');
final _fileExtension = RegExp(r'\.(docx?|pdf|rtf|odt|txt)$', caseSensitive: false);
final _uuidOnly = RegExp(r'^\{?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}?$', caseSensitive: false);
final _trailingDot = RegExp(r'([^\s.…]{3,})\.$');
final _latinLetter = RegExp(r'[A-Za-z]');
final _cyrillicLetter = RegExp(r'[Ѐ-ӿ]');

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

/// Xizmat nomi: fayl qoldiqlari tozalanadi, faqat UUID'dan iborat nom — ''.
String cleanTitle(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return '';
  s = s.replaceFirst(_leadingJunk, '');
  s = s.replaceAll(_spaces, ' ').trim();
  s = s.replaceFirst(_fileExtension, '');
  if (_uuidOnly.hasMatch(s)) return '';
  s = s.replaceFirstMapped(_trailingDot, (m) => m.group(1)!);
  final cyrillic = _cyrillicLetter.allMatches(s).length;
  final latin = _latinLetter.allMatches(s).length;
  if (cyrillic > 0 && latin < cyrillic) {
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
    s = chars.join();
  }
  return s.trim();
}

/// Bo'sh bo'lmagan Map (yoki null).
Map<String, dynamic>? filledDict(Object? v) {
  if (v is! Map || v.isEmpty) return null;
  return dict(v);
}

/// Birinchi `bool` qiymat (yoki null).
bool? firstBool(List<Object?> values) {
  for (final v in values) {
    if (v is bool) return v;
  }
  return null;
}

/// `"snake_case"` → `"Snake case"`.
String humanize(String v) {
  final s = v.replaceAll(RegExp(r'[_-]+'), ' ').trim();
  return s.isEmpty ? v : s[0].toUpperCase() + s.substring(1);
}

/// Backend yoki operator matni hisob-kitob haqida (bu nashrda ko'rsatilmaydi): bunday matn o'rniga ilovaning
/// neytral matni chiqadi. Backend so'zlari bo'yicha.
bool settlementText(String s) => _settlementWords.hasMatch(s);

final _settlementWords = RegExp(
  "to['ʻ‘’`]?l(ov|an|ash|ab)|тўл(ов|ан|аш|аб)|оплат|плат[её]ж|payment|\\bpaid\\b|refund|возврат|\\bpul|"
  "click|atmos|payme|narx|нарх|"
  "цен[аыу]|стоимост|price|so['ʻ‘’`]m\\b|сўм|tarif|тариф|obuna|обуна|подписк|subscription|komissiya|комисси|commission",
  caseSensitive: false,
);

/// [s] hisob-kitob haqida bo'lsa — '' ([settlementText]), aks holda o'zi.
String withoutSettlement(String s) => settlementText(s) ? '' : s;
