/// Ism va slug'larni ko'rsatish yordamchilari.
///
/// Web: `law/lib/labels.ts` (`personName`), `law/lib/lawyers.ts`
/// (`initials`, `humanizeSlug`), `law/lib/uzScript.ts` (`uzLatin`).
library;

final _idTail = RegExp(r'\s+(?=[0-9a-f]*[0-9])(?=[0-9a-f]*[a-f])[0-9a-f]{6,}$', caseSensitive: false);

/// Ism oxiridagi ID bo'lagini olib tashlaydi ("Iqtisodiy Advokat 81ebba64"
/// → "Iqtisodiy Advokat"). Faqat 6+ belgili, harf ham raqam ham bor hex so'z.
String personName(String? value) {
  final s = (value ?? '').trim();
  final out = s.replaceFirst(_idTail, '').trim();
  return out.isEmpty ? s : out;
}

/// Ismning birinchi ikki so'zining bosh harflari.
String initials(String name) {
  final b = StringBuffer();
  for (final w in name.split(' ')) {
    if (w.isEmpty) continue;
    b.write(String.fromCharCode(w.runes.first));
    if (b.length >= 2) break;
  }
  return b.toString().toUpperCase();
}

/// Tarjimasi yo'q slug'ni o'qiladigan matnga aylantiradi
/// ("fixture-nikoh-shartnomasi" → "Nikoh shartnomasi").
String humanizeSlug(String s) {
  final cleaned = s
      .replaceFirst(RegExp(r'^(fixture|service|area|category)[-_]', caseSensitive: false), '')
      .replaceAll(RegExp(r'[-_]+'), ' ')
      .trim();
  return cleaned.isEmpty ? s : cleaned[0].toUpperCase() + cleaned.substring(1);
}

/// Noma'lum holat kodini o'qiladigan qiladi ("on_hold" → "On hold").
String humanize(String v) {
  final s = v.replaceAll(RegExp(r'[_-]+'), ' ');
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

const _uzLatinMap = {
  'а': 'a', 'б': 'b', 'в': 'v', 'г': 'g', 'д': 'd', 'ж': 'j', 'з': 'z', 'и': 'i', 'й': 'y', 'к': 'k',
  'л': 'l', 'м': 'm', 'н': 'n', 'о': 'o', 'п': 'p', 'р': 'r', 'с': 's', 'т': 't', 'у': 'u', 'ф': 'f',
  'х': 'x', 'ц': 'ts', 'ч': 'ch', 'ш': 'sh', 'щ': 'sh', 'ъ': '’', 'ы': 'i', 'ь': '', 'э': 'e', 'ю': 'yu',
  'я': 'ya', 'ё': 'yo', 'ў': 'o‘', 'қ': 'q', 'ғ': 'g‘', 'ҳ': 'h',
};
const _uzVowels = 'аоуэиеёюяў';
final _cyrillic = RegExp('[Ѐ-ӿ]');

/// O'zbek kirill matnini lotinga o'giradi (kirill bo'lmasa o'zgarishsiz).
String uzLatin(String text) {
  if (text.isEmpty || !_cyrillic.hasMatch(text)) return text;
  final chars = text.split('');
  final out = StringBuffer();
  for (var i = 0; i < chars.length; i++) {
    final ch = chars[i];
    final low = ch.toLowerCase();
    final upper = ch != low;
    String lat;
    if (low == 'е') {
      final prev = i > 0 ? chars[i - 1].toLowerCase() : '';
      lat = prev.isEmpty || !_cyrillic.hasMatch(prev) || _uzVowels.contains(prev) || prev == 'ъ' || prev == 'ь'
          ? 'ye'
          : 'e';
    } else if (_uzLatinMap.containsKey(low)) {
      lat = _uzLatinMap[low]!;
    } else {
      out.write(ch);
      continue;
    }
    if (upper && lat.isNotEmpty) {
      final nextUpper = i + 1 < chars.length && chars[i + 1] != chars[i + 1].toLowerCase();
      lat = nextUpper ? lat.toUpperCase() : lat[0].toUpperCase() + lat.substring(1);
    }
    out.write(lat);
  }
  return out.toString();
}
