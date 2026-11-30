/// Backend o'zbekcha matnni ko'pincha kirillchada beradi ("Оила ва никоҳ").
/// Rasmiy lotin alifbosiga o'giradi; kirill harfi bo'lmagan matn o'zgarmaydi
/// (web `law/lib/uzScript.ts`). Faqat nomlarni solishtirish uchun — ekranda
/// backend matni ilova yozuvida ko'rsatiladi (`serverText`).
library;

import 'package:tezkor_himoya_app/core/l10n/server_text.dart';

const _map = <String, String>{
  'а': 'a',
  'б': 'b',
  'в': 'v',
  'г': 'g',
  'д': 'd',
  'ж': 'j',
  'з': 'z',
  'и': 'i',
  'й': 'y',
  'к': 'k',
  'л': 'l',
  'м': 'm',
  'н': 'n',
  'о': 'o',
  'п': 'p',
  'р': 'r',
  'с': 's',
  'т': 't',
  'у': 'u',
  'ф': 'f',
  'х': 'x',
  'ц': 'ts',
  'ч': 'ch',
  'ш': 'sh',
  'щ': 'sh',
  'ъ': '’',
  'ы': 'i',
  'ь': '',
  'э': 'e',
  'ю': 'yu',
  'я': 'ya',
  'ё': 'yo',
  'ў': 'o‘',
  'қ': 'q',
  'ғ': 'g‘',
  'ҳ': 'h',
};
const _vowels = {'а', 'о', 'у', 'э', 'и', 'е', 'ё', 'ю', 'я', 'ў'};
final _cyr = RegExp('[Ѐ-ӿ]');

bool _isUpper(String ch) => ch != ch.toLowerCase();

/// Kirill → lotin (o'zbek). `е` so'z boshida va unli/ъ/ь dan keyin `ye`.
String uzLatin(String text) {
  if (text.isEmpty || !_cyr.hasMatch(text)) return text;
  final chars = text.split('');
  final out = StringBuffer();
  for (var i = 0; i < chars.length; i++) {
    final ch = chars[i];
    final low = ch.toLowerCase();
    String lat;
    if (low == 'е') {
      final prev = i > 0 ? chars[i - 1].toLowerCase() : '';
      final start = prev.isEmpty || !_cyr.hasMatch(prev);
      lat = start || _vowels.contains(prev) || prev == 'ъ' || prev == 'ь' ? 'ye' : 'e';
    } else if (_map.containsKey(low)) {
      lat = _map[low]!;
    } else {
      out.write(ch);
      continue;
    }
    if (_isUpper(ch) && lat.isNotEmpty) {
      final nextUpper = i + 1 < chars.length && _isUpper(chars[i + 1]);
      lat = nextUpper ? lat.toUpperCase() : lat[0].toUpperCase() + lat.substring(1);
    }
    out.write(lat);
  }
  return out.toString();
}

/// Backend yorlig'i ilova yozuvida ([serverTextLang]: `uz` — lotin, kirill
/// yoki yangi lotin ilova tilidan; `ru` — o'zgarmaydi). [lang] — til kodi
/// yoki lokal tegi (`uz_Cyrl`).
String uzLabel(String text, String lang) => serverTextLang(lang, text);
