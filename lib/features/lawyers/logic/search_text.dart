/// Mijoz tomonidagi qidiruv uchun matnni normallashtirish (lotin/kirill).
///
/// Backenddagi `normalized_search_text` bilan bir xil: o'zbek kirill va rus
/// harflari lotinga o'giriladi, apostroflar olib tashlanadi, qolgan harf
/// yoki raqam bo'lmagan belgilar bo'shliqqa aylanadi.
///
/// Web: `law/lib/searchText.ts`.
library;

const _cyr = {
  'қ': 'q', 'ў': 'o', 'ғ': 'g', 'ҳ': 'h', 'х': 'x', 'ц': 's', 'ш': 'sh', 'щ': 'sh', 'ч': 'ch',
  'ю': 'yu', 'я': 'ya', 'ё': 'yo', 'а': 'a', 'б': 'b', 'в': 'v', 'г': 'g', 'д': 'd', 'е': 'e',
  'ж': 'j', 'з': 'z', 'и': 'i', 'й': 'y', 'к': 'k', 'л': 'l', 'м': 'm', 'н': 'n', 'о': 'o',
  'п': 'p', 'р': 'r', 'с': 's', 'т': 't', 'у': 'u', 'ф': 'f', 'ъ': '', 'ь': '', 'э': 'e',
};

final _apostrophes = RegExp("[’'ʻʼ`‘]");
final _nonAlnum = RegExp('[^a-z0-9]+');

String normalizeSearchText(String value) {
  final lower = value.toLowerCase().replaceAll(_apostrophes, '');
  final b = StringBuffer();
  for (final r in lower.runes) {
    final ch = String.fromCharCode(r);
    b.write(_cyr[ch] ?? ch);
  }
  return b.toString().replaceAll(_nonAlnum, ' ').trim();
}

List<String> searchTerms(String q) => normalizeSearchText(q).split(' ').where((s) => s.isNotEmpty).toList();

/// So'rovning har bir so'zi (normallashtirilgan) matnda bormi.
bool matchesSearch(String haystack, String q) {
  final terms = searchTerms(q);
  if (terms.isEmpty) return true;
  final hay = normalizeSearchText(haystack);
  return terms.every(hay.contains);
}
