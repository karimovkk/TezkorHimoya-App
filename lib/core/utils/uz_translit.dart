/// O'zbek yozuvlari orasida transliteratsiya (2026-11-18, foydalanuvchi qarori:
/// ilovada eski — amaldagi lotin (standart), yangi lotin va kirill; backenddan
/// keladigan matnlar ham ilova yozuviga avtomatik o'giriladi).
///
/// - [cyrToLat]: kirill → amaldagi (1995) lotin. Masalan, backenddagi xizmat
///   kategoriyalari nomlari faqat kirillda keladi.
/// - [latToCyr]: amaldagi lotin → kirill.
/// - [latToNew]: amaldagi lotin → yangi lotin alifbosi (O'RQ-1184, 2026-10-21:
///   O' → Ö, G' → Ğ, Sh → Ş, Ch → Ç, tutuq belgisi — ʼ; batafsil
///   `docs/YANGI_LOTIN_ALIFBOSI.md`).
/// - [mapMessage]: ICU xabaridagi (ARB) faqat oddiy matn qismlariga funksiya
///   qo'llaydi — `{nom}` va `{n, plural, …}` sintaksisi o'zgarmaydi.
///
/// Tutuq belgisi va o', g' dagi belgi — ilova matnlarida oddiy `'`; kiritishda
/// `' ʻ ʼ ‘ ’ \`` ning hammasi tushuniladi.
///
/// O'girilmaydi: havolalar, e-pochta, @username, `{placeholder}`, ICU
/// sintaksisi, raqamlar, "Tezkor Himoya" brendi, lotincha qisqartma va brendlar
/// (AI, SOS, SMS, Telegram…), ichida bosh harfi bor so'zlar (iOS, MyID),
/// o'zbek lotinida yo'q harfli (c, w) xorijiy so'zlar va rim raqamlari (XXI).
/// O'zbekcha qisqartmalar o'giriladi (YTH → ЙТҲ, FHDY → ФҲДЁ).
///
/// Sof Dart (Flutter importi yo'q): `tool/l10n.dart` ham shu faylni ishlatadi.
abstract final class UzTranslit {
  static final _cyrillic = RegExp('[Ѐ-ӿ]');
  static final _letter = RegExp(r'\p{L}', unicode: true);

  /// Matnda kirill harfi bormi.
  static bool hasCyrillic(String s) => _cyrillic.hasMatch(s);

  static const _cyrVowels = {'а', 'е', 'ё', 'и', 'о', 'у', 'ў', 'э', 'ю', 'я'};

  static const _cyrMap = {
    'а': 'a',
    'б': 'b',
    'в': 'v',
    'г': 'g',
    'ғ': "g'",
    'д': 'd',
    'ё': 'yo',
    'ж': 'j',
    'з': 'z',
    'и': 'i',
    'й': 'y',
    'к': 'k',
    'қ': 'q',
    'л': 'l',
    'м': 'm',
    'н': 'n',
    'о': 'o',
    'ў': "o'",
    'п': 'p',
    'р': 'r',
    'с': 's',
    'т': 't',
    'у': 'u',
    'ф': 'f',
    'х': 'x',
    'ҳ': 'h',
    'ч': 'ch',
    'ш': 'sh',
    'щ': 'sh',
    'ъ': "'",
    'ы': 'i',
    'ь': '',
    'э': 'e',
    'ю': 'yu',
    'я': 'ya',
  };

  /// Kirill → amaldagi lotin (1995 qoidalari):
  /// - `е` so'z boshida, unli, `ъ` yoki `ь` dan keyin — `ye`, aks holda `e`;
  /// - `ц` unlidan keyin — `ts`, aks holda `s`;
  /// - `сҳ` — `s'h` (`sh` bilan adashmasin);
  /// - `ъ` — tutuq belgisi `'`, `ь` — tushib qoladi;
  /// - bosh harf: so'z to'liq katta harfda bo'lsa `SH`, aks holda `Sh`.
  static String cyrToLat(String s) {
    if (!hasCyrillic(s)) return s;
    final chars = s.split('');
    final out = StringBuffer();
    for (var i = 0; i < chars.length; i++) {
      final c = chars[i];
      final lower = c.toLowerCase();
      final prev = i > 0 ? chars[i - 1].toLowerCase() : '';
      final next = i + 1 < chars.length ? chars[i + 1].toLowerCase() : '';
      final String? lat = switch (lower) {
        'е' =>
          (prev.isEmpty || !_letter.hasMatch(prev) || _cyrVowels.contains(prev) || prev == 'ъ' || prev == 'ь')
              ? 'ye'
              : 'e',
        'ц' => _cyrVowels.contains(prev) ? 'ts' : 's',
        'с' => next == 'ҳ' ? "s'" : 's',
        _ => _cyrMap[lower],
      };
      if (lat == null) {
        out.write(c);
        continue;
      }
      if (c == lower || lat.isEmpty) {
        out.write(lat);
        continue;
      }
      out.write(_upperWord(chars, i) ? lat.toUpperCase() : lat[0].toUpperCase() + lat.substring(1));
    }
    return out.toString();
  }

  /// Katta harf to'liq katta harfli so'z ichidami (`ШАХС` → `SHAXS`, `Шахс` → `Shaxs`).
  static bool _upperWord(List<String> chars, int i) {
    bool upperLetter(int j) =>
        j >= 0 && j < chars.length && _letter.hasMatch(chars[j]) && chars[j] != chars[j].toLowerCase();
    bool isLetter(int j) => j >= 0 && j < chars.length && _letter.hasMatch(chars[j]);
    if (isLetter(i + 1)) return upperLetter(i + 1);
    return upperLetter(i - 1);
  }

  // ───────────────────────── Lotin → kirill / yangi lotin ─────────────────────────

  /// Amaldagi lotin → kirill (rasmiy qoidalar):
  /// - `e` so'z boshida va unlidan keyin — `э`, aks holda `е`; `ye` — `е`
  ///   (undoshdan keyin — `ъе`: obyekt → объект);
  /// - `yo`, `yu`, `ya` — `ё`, `ю`, `я` (`yo'` — `йў`);
  /// - `o'`, `g'` (har qanday tutuq shakli bilan) — `ў`, `ғ`; yolg'iz tutuq
  ///   belgisi (harflar orasida) — `ъ`;
  /// - `sh`, `ch` — `ш`, `ч`; `s'h` — `сҳ`; `ng` — `нг`;
  /// - `ts` — o'zlashma qoliplarida `ц` (so'z boshi va oxiri, `-tsiya`, `tse`),
  ///   aks holda `тс` (ketsa → кетса); `-ksiya`, `-psiya`, `-nsiya` — `-кция`…;
  /// - ruschadan o'zlashgan ayrim so'zlar lug'at bo'yicha (parol → пароль,
  ///   sentabr → сентябрь, konsultatsiya → консультация);
  /// - katta-kichik harf saqlanadi (`SH` → `Ш`, `Sh` → `Ш`).
  static String latToCyr(String s) => _convert(s, _Target.cyrillic);

  /// Amaldagi lotin → yangi lotin alifbosi (O'RQ-1184, 2026-10-21):
  /// `o'` → `ö`, `g'` → `ğ`, `sh` → `ş`, `ch` → `ç`, tutuq belgisi → `ʼ`
  /// (U+02BC). `s'h` dagi ajratuvchi belgi endi kerak emas — `sh` (Is'hoq →
  /// Ishoq). Qolgan harflar (ng, ts, ye…) o'zgarmaydi.
  static String latToNew(String s) => _convert(s, _Target.newLatin);

  static final _newLetters = RegExp('[ÖöĞğŞşÇçʼ]');

  /// Matnda yangi alifbo harflari (Ö, Ğ, Ş, Ç, ʼ) bormi.
  static bool hasNewLetters(String s) => _newLetters.hasMatch(s);

  /// Yangi lotin → amaldagi lotin (backend kelajakda yangi alifboda yozsa,
  /// hozirgi lotin interfeysi uchun): `ö` → `o'`, `ğ` → `g'`, `ş` → `sh`,
  /// `ç` → `ch`, `ʼ` → `'`. Bosh harf: to'liq katta harfli so'zda `SH`,
  /// aks holda `Sh`.
  static String newToLat(String s) {
    if (!hasNewLetters(s)) return s;
    final chars = s.split('');
    final out = StringBuffer();
    for (var i = 0; i < chars.length; i++) {
      final c = chars[i];
      final lat = switch (c.toLowerCase()) {
        'ö' => "o'",
        'ğ' => "g'",
        'ş' => 'sh',
        'ç' => 'ch',
        'ʼ' => "'",
        _ => null,
      };
      if (lat == null) {
        out.write(c);
      } else if (c == c.toLowerCase()) {
        out.write(lat);
      } else {
        out.write(_upperWord(chars, i) ? lat.toUpperCase() : lat[0].toUpperCase() + lat.substring(1));
      }
    }
    return out.toString();
  }

  static String _convert(String s, _Target t) {
    if (s.isEmpty) return s;
    if (_icuArgument.hasMatch(s)) return mapMessage(s, (part) => _convertPlain(part, t));
    return _convertPlain(s, t);
  }

  /// ICU xabarlaridagi (gen-l10n, `use-escaping` o'chiq) oddiy matn qismlariga
  /// [f] ni qo'llaydi: `{nom}` o'rinbosarlari, `{n, plural, =1{…} other{…}}`
  /// kalit so'zlari va tanlovchilari aynan qoladi, ichidagi matnlar esa
  /// o'giriladi. Qavslar mos kelmasa — butun matn oddiy matn deb olinadi.
  static String mapMessage(String message, String Function(String text) f) {
    try {
      final p = _IcuMapper(message, f);
      final out = p.message(nested: false);
      if (p.i != message.length) throw const FormatException('ortiqcha }');
      return out;
    } on FormatException {
      return f(message);
    }
  }

  static final _icuArgument = RegExp(r'\{\s*[A-Za-z_]\w*\s*,\s*(plural|select|selectordinal)\s*,');

  /// Himoyalangan bo'laklar: havola, e-pochta, @username, {placeholder},
  /// brend bilan sayt yoki mahsulot nomi ("Tezkor Himoya.uz", "Tezkor
  /// Himoya.AI" — backend matnlarida), sayt nomi, "Wi-Fi" kabi iboralar.
  static final _protected = RegExp(
    r'\bTezkor Himoya(?:\.[A-Za-z]+)+\b'
    r'|(?:https?://|www\.)[^\s<>"«»]+'
    r'|[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+'
    r'|(?<![A-Za-z0-9_])@[A-Za-z0-9_]{2,}'
    r'|\{[A-Za-z_][A-Za-z0-9_]*\}'
    r'|\b[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.(?:uz|com|org|net|ru|io|app|me|info|gov)\b(?:/[^\s<>"«»]*)?'
    r'|\b(?:Wi-Fi|E-mail|e-mail|App Store|Google Play|Play Market|Face ID|Touch ID)\b',
  );

  /// Brend ibora: "Tezkor Himoya" (qo'shimchasi bilan: "Tezkor Himoyaga").
  static final _brand = RegExp(r"\bTezkor Himoya(?:(['ʻʼ‘’`]?)([a-z]+))?\b");

  /// So'z: harf va raqamlar, ichidagi tutuq belgilari bilan (`mo''jiza` —
  /// `o'` va tutuq); oxirgi tutuq faqat `o'`/`g'` bo'lsa so'zga kiradi (aks
  /// holda bu qo'shtirnoq).
  static final _word = RegExp("[A-Za-z0-9ÖöĞğŞşÇç]+(?:['ʻʼ‘’`]{1,2}[A-Za-z0-9ÖöĞğŞşÇç]+)*(?:(?<=[oOgG])['ʻʼ‘’`])?");

  static const _apostrophes = "'ʻʼ‘’`";
  static final _anyApostrophe = RegExp("['ʻʼ‘’`]");
  static bool _isApos(String c) => c.length == 1 && _apostrophes.contains(c);

  static String _convertPlain(String s, _Target t) {
    final out = StringBuffer();
    var last = 0;
    for (final m in _protected.allMatches(s)) {
      out
        ..write(_convertBrands(s.substring(last, m.start), t))
        ..write(m[0]);
      last = m.end;
    }
    out.write(_convertBrands(s.substring(last), t));
    return out.toString();
  }

  static String _convertBrands(String s, _Target t) {
    if (s.isEmpty) return s;
    final out = StringBuffer();
    var last = 0;
    for (final m in _brand.allMatches(s)) {
      out
        ..write(_convertWords(s.substring(last, m.start), t))
        ..write('Tezkor Himoya');
      final suffix = m[2];
      if (suffix != null) out.write(_suffix(m[1] ?? '', suffix, t));
      last = m.end;
    }
    out.write(_convertWords(s.substring(last), t));
    return out.toString();
  }

  /// Lotincha brend/qisqartmadan keyingi o'zbekcha qo'shimcha: kirillda
  /// tutuq bilan ajratiladi (Telegramga → Telegram'га), yangi lotinda — asl holicha.
  static String _suffix(String apostrophe, String suffix, _Target t) => switch (t) {
    _Target.cyrillic => "${apostrophe.isEmpty ? "'" : apostrophe}${_toCyr(suffix, wordStart: false)}",
    _Target.newLatin => '$apostrophe${_toNew(suffix)}',
  };

  static String _convertWords(String s, _Target t) {
    if (s.isEmpty) return s;
    return s.replaceAllMapped(_word, (m) => _convertWord(m[0]!, t));
  }

  static String _convertWord(String w, _Target t) {
    // Qisqartma yoki lotincha brend + tutuq + qo'shimcha: Telegram'da, AI'ga.
    final apos = w.indexOf(_anyApostrophe);
    if (apos > 0 && apos < w.length - 1) {
      final head = w.substring(0, apos);
      final acronym = _uzAcronyms[head];
      final tail = _suffix(w[apos], w.substring(apos + 1), t);
      if (acronym != null) return (t == _Target.cyrillic ? acronym.$1 : acronym.$2) + tail;
      if (_isForeign(head)) return head + tail;
    }
    final acronym = _uzAcronyms[w];
    if (acronym != null) return t == _Target.cyrillic ? acronym.$1 : acronym.$2;
    if (_isForeign(w)) return w;
    // Brend + qo'shimcha (tutuqsiz): Telegramda → Telegram'да.
    for (final b in _brandWords) {
      if (w.length > b.length && w.startsWith(b) && _lowerTail.hasMatch(w.substring(b.length))) {
        return b + _suffix('', w.substring(b.length), t);
      }
    }
    return t == _Target.cyrillic ? _toCyr(w) : _toNew(w);
  }

  static final _lowerTail = RegExp(r'^[a-z]+$');
  static final _hasDigit = RegExp('[0-9]');
  static final _hasLetter = RegExp('[A-Za-z]');
  static final _innerUpper = RegExp('[a-z][A-Z]');
  static final _foreignLetter = RegExp('w|c(?!h)', caseSensitive: false);
  static final _roman = RegExp(r'^(?=[IVXLCDM]{2,}$)M{0,3}(CM|CD|D?C{0,3})(XC|XL|L?X{0,3})(IX|IV|V?I{0,3})$');

  /// O'girilmaydigan so'z: lotincha qisqartma yoki brend, ichida bosh harfi
  /// bor so'z (iOS), o'zbek lotinida yo'q harfli so'z (Word, WebP), raqamli
  /// qisqartma (2FA, MP4) va rim raqami (II, XXI).
  static bool _isForeign(String w) {
    if (_latinWords.contains(w) || _latinAcronyms.contains(w)) return true;
    if (!_hasLetter.hasMatch(w)) return false;
    if (_hasDigit.hasMatch(w) && w != w.toLowerCase()) return true;
    if (_innerUpper.hasMatch(w) || _roman.hasMatch(w)) return true;
    return _foreignLetter.hasMatch(w);
  }

  /// Lotinda qoladigan katta harfli qisqartmalar (xalqaro; `TH` — "Tezkor
  /// Himoya" qisqartmasi, "TH AI" brendi, 2026-11-18).
  static const _latinAcronyms = {
    'AI', 'API', 'CEO', 'CV', 'DOC', 'DOCX', 'EN', 'EUR', 'FAQ', 'GIF', 'GPS', //
    'HEIC', 'HR', 'HTML', 'HTTP', 'HTTPS', 'IBAN', 'ID', 'IMEI', 'IOS', 'IP', 'IT', 'JPEG', 'JPG', 'KPI', //
    'MM', 'MOV', 'MP', 'NDA', 'NFC', 'OK', 'OTP', 'PC', 'PDF', 'PIN', 'PNG', 'PPT', 'PPTX', 'QR', 'RTF', //
    'RU', 'RUB', 'SEO', 'SIM', 'SMS', 'SOS', 'SWIFT', 'TH', 'TV', 'TXT', 'URL', 'USB', 'USD', 'UZ', 'UZS', //
    'VIN', 'VIP', 'VPN', 'WEBP', 'WWW', 'XLS', 'XLSX', 'YY', 'ZIP', //
  };

  /// Lotinda qoladigan brendlar va xorijiy so'zlar (harflari o'zbekcha
  /// bo'lgani uchun avtomatik ajralmaydiganlari): backend matnlaridagi
  /// inglizcha so'zlar (Free, Lite, Pro, Standard, "fair-use") ham shu yerda.
  static const _latinWords = {
    'Android', 'Apple', 'Authy', 'Business', 'Chrome', 'Email', 'email', 'English', 'Excel', 'Free', //
    'Gmail', 'Google', 'iPad', 'iPhone', 'Lite', 'Plus', 'PowerPoint', //
    'Premium', 'Pro', 'Safari', 'Standard', 'Studio', 'Telegram', 'Viber', 'Word', 'Yandex', //
    'Zoom', 'fair', 'use', //
  };

  /// Tutuqsiz qo'shimcha olishi mumkin bo'lgan brendlar.
  static const _brandWords = ['Telegram', 'Google', 'Apple', 'Yandex', 'Android'];

  /// O'zbekcha qisqartmalar: (kirill, yangi lotin). Harfma-harf o'girib
  /// bo'lmaydiganlari (FHDY → ФҲДЁ) va ichida kichik harfi borlari.
  static const _uzAcronyms = {
    'FHDY': ('ФҲДЁ', 'FHDY'),
    'JShShIR': ('ЖШШИР', 'JŞŞIR'),
    'MChJ': ('МЧЖ', 'MÇJ'),
    'YaTT': ('ЯТТ', 'YaTT'),
    'MJtK': ('МЖтК', 'MJtK'),
  };

  static const _latVowels = {'a', 'e', 'i', 'o', 'u', 'ö'};

  static const _latMap = {
    'a': 'а',
    'b': 'б',
    'd': 'д',
    'f': 'ф',
    'g': 'г',
    'h': 'ҳ',
    'i': 'и',
    'j': 'ж',
    'k': 'к',
    'l': 'л',
    'm': 'м',
    'n': 'н',
    'o': 'о',
    'p': 'п',
    'q': 'қ',
    'r': 'р',
    's': 'с',
    't': 'т',
    'u': 'у',
    'v': 'в',
    'x': 'х',
    'z': 'з',
    'c': 'с',
    'ö': 'ў',
    'ğ': 'ғ',
    'ş': 'ш',
    'ç': 'ч',
  };

  /// Butun so'z sifatida o'giriladigan o'zlashmalar (kirillda `ь` bilan).
  /// Qo'shimcha olsa `ь` tushadi (январдан), shuning uchun faqat to'liq so'z.
  static const _cyrWords = {
    'yanvar': 'январь',
    'fevral': 'февраль',
    'aprel': 'апрель',
    'iyun': 'июнь',
    'iyul': 'июль',
    'sentabr': 'сентябрь',
    'oktabr': 'октябрь',
    'noyabr': 'ноябрь',
    'dekabr': 'декабрь',
    'parol': 'пароль',
    'profil': 'профиль',
    'avtomobil': 'автомобиль',
    'model': 'модель',
    'parallel': 'параллель',
    'mebel': 'мебель',
    'detal': 'деталь',
    'kalendar': 'календарь',
    'online': 'онлайн',
    'offline': 'офлайн',
  };

  /// So'z ichida (boshida yoki o'rtasida) uchraydigan o'zlashma bo'laklari;
  /// qolgan qismi qoidaga ko'ra o'giriladi (videokonsultatsiya → видеоконсультация).
  static const _cyrParts = {
    'kompyuter': 'компьютер',
    'intervyu': 'интервью',
    'premyer': 'премьер',
    'filtr': 'фильтр',
    'film': 'фильм',
    'pensiya': 'пенсия',
    'ekspansiya': 'экспансия',
    'proporsional': 'пропорционал',
    'potensial': 'потенциал',
    'konsepsiya': 'концепция',
    'konsult': 'консульт',
    'sentabr': 'сентябр',
    'oktabr': 'октябр',
  };

  static final _partsByLength = _cyrParts.keys.toList()..sort((a, b) => b.length.compareTo(a.length));

  /// So'zni ([w] — harf, raqam, tutuq) kirillga o'giradi.
  static String _toCyr(String w, {bool wordStart = true}) {
    final lower = w.toLowerCase();
    if (wordStart) {
      final whole = _cyrWords[lower];
      if (whole != null) return _withCase(whole, w);
    }
    final out = StringBuffer();
    var from = 0;
    while (from < w.length) {
      // Eng chapdagi (teng bo'lsa — eng uzun) o'zlashma bo'lagi.
      var at = -1;
      String? part;
      for (final p in _partsByLength) {
        final k = lower.indexOf(p, from);
        if (k >= 0 && (at < 0 || k < at)) {
          at = k;
          part = p;
        }
      }
      if (part == null) {
        out.write(_toCyrRange(w, lower, from, w.length, wordStart: wordStart && from == 0));
        break;
      }
      out
        ..write(_toCyrRange(w, lower, from, at, wordStart: wordStart && from == 0))
        ..write(_withCase(_cyrParts[part]!, w.substring(at, at + part.length)));
      from = at + part.length;
    }
    return out.toString();
  }

  /// `w[start..end)` ni kirillga o'giradi (oldingi harflar kontekst uchun
  /// ko'riladi, oraliqdan keyingisi — o'girilmaydi).
  static String _toCyrRange(String w, String lower, int start, int end, {required bool wordStart}) {
    final allCaps = w == w.toUpperCase() && w != lower;
    final out = StringBuffer();
    bool upper(int i) => w[i] != lower[i];
    void emit(String cyr, bool up) => out.write(up ? cyr.toUpperCase() : cyr);
    bool isLetterAt(int i) => i >= 0 && i < w.length && _letter.hasMatch(w[i]);
    String charAt(int i) => i < end ? lower[i] : '';
    // Oldingi harf unlimi (`o'` dagi tutuqdan keyin — unli `ў`).
    bool prevVowel(int i) {
      if (i < 1) return false;
      if (_isApos(w[i - 1])) return i >= 2 && lower[i - 2] == 'o';
      return _latVowels.contains(lower[i - 1]);
    }

    bool atStart(int i) => (i == start && wordStart) || (i > 0 && !isLetterAt(i - 1) && !_isApos(w[i - 1]));

    var i = start;
    while (i < end) {
      final c = lower[i];
      final up = upper(i);
      final next = charAt(i + 1);
      if ((c == 'o' || c == 'g') && i + 1 < end && _isApos(w[i + 1])) {
        emit(c == 'o' ? 'ў' : 'ғ', up);
        i += 2;
        continue;
      }
      if (c == 's' && i + 2 < end && _isApos(w[i + 1]) && lower[i + 2] == 'h') {
        emit('с', up);
        emit('ҳ', upper(i + 2));
        i += 3;
        continue;
      }
      if (c == 's' && next == 'h') {
        emit('ш', up);
        i += 2;
        continue;
      }
      if (c == 'c' && next == 'h') {
        emit('ч', up);
        i += 2;
        continue;
      }
      if (c == 'y') {
        final apos = i + 2 < end && _isApos(w[i + 2]);
        if (next == 'o' && !apos) {
          emit('ё', up);
          i += 2;
          continue;
        }
        if (next == 'u') {
          emit('ю', up);
          i += 2;
          continue;
        }
        if (next == 'a') {
          emit('я', up);
          i += 2;
          continue;
        }
        if (next == 'e') {
          // Undoshdan keyin — ajratish belgisi bilan (obyekt → объект).
          if (isLetterAt(i - 1) && !prevVowel(i)) emit('ъ', allCaps);
          emit('е', up);
          i += 2;
          continue;
        }
        emit('й', up);
        i++;
        continue;
      }
      if (c == 't' && next == 's' && _tsIsTse(lower.substring(0, end), i, atStart(i))) {
        emit('ц', up);
        i += 2;
        continue;
      }
      if (c == 'e') {
        emit(atStart(i) || prevVowel(i) ? 'э' : 'е', up);
        i++;
        continue;
      }
      if (_isApos(w[i])) {
        // Harflar orasidagi tutuq belgisi — ъ (mo''jiza: `o'` dan keyin ham);
        // chetdagisi — qo'shtirnoq.
        out.write(_afterLetter(w, i) && isLetterAt(i + 1) ? (allCaps ? 'Ъ' : 'ъ') : w[i]);
        i++;
        continue;
      }
      // -ksiya, -psiya, -nsiya → -кция, -пция, -нция (aksiya, opsiya, instansiya).
      if (c == 's' && i > 0 && 'kpn'.contains(lower[i - 1]) && lower.startsWith('iya', i + 1)) {
        emit('ц', up);
        i++;
        continue;
      }
      final m = _latMap[c];
      if (m != null) {
        emit(m, up);
      } else {
        out.write(w[i]);
      }
      i++;
    }
    return out.toString();
  }

  /// [i] dagi tutuqdan oldin harf (yoki `o'`/`g'` harfi) bormi.
  static bool _afterLetter(String w, int i) {
    if (i < 1) return false;
    if (_letter.hasMatch(w[i - 1])) return true;
    return _isApos(w[i - 1]) && i >= 2 && 'oOgG'.contains(w[i - 2]);
  }

  /// `ts` — `ц`mi: so'z boshida (tsirk), unlidan keyin so'z oxirida (shprits),
  /// `tse` (litsenziya, protsent) va `tsi` + unli/`y` (kompensatsiya,
  /// patsiyent). Aks holda `тс` (ketsa, sifatsiz).
  static bool _tsIsTse(String lower, int i, bool atStart) {
    if (atStart) return true;
    final after = i + 2 < lower.length ? lower[i + 2] : '';
    if (after.isEmpty) return i > 0 && _latVowels.contains(lower[i - 1]);
    if (after == 'e') return true;
    if (after == 'i' && i + 3 < lower.length) {
      final c = lower[i + 3];
      return _latVowels.contains(c) || c == 'y';
    }
    return false;
  }

  /// [cyr] (kichik harfda) ga [source] ning katta-kichikligini beradi.
  static String _withCase(String cyr, String source) {
    if (source.isEmpty) return cyr;
    if (source == source.toUpperCase() && source != source.toLowerCase() && source.length > 1) {
      return cyr.toUpperCase();
    }
    if (source[0] != source[0].toLowerCase()) return cyr[0].toUpperCase() + cyr.substring(1);
    return cyr;
  }

  /// So'zni yangi lotin alifbosiga o'giradi.
  static String _toNew(String w) {
    final lower = w.toLowerCase();
    final n = w.length;
    final out = StringBuffer();
    bool upper(int i) => w[i] != lower[i];
    bool isLetterAt(int i) => i >= 0 && i < n && _letter.hasMatch(w[i]);
    var i = 0;
    while (i < n) {
      final c = lower[i];
      final up = upper(i);
      final next = i + 1 < n ? lower[i + 1] : '';
      if ((c == 'o' || c == 'g') && i + 1 < n && _isApos(w[i + 1])) {
        out.write(switch ((c, up)) {
          ('o', true) => 'Ö',
          ('o', false) => 'ö',
          (_, true) => 'Ğ',
          _ => 'ğ',
        });
        i += 2;
        continue;
      }
      if (c == 's' && i + 2 < n && _isApos(w[i + 1]) && lower[i + 2] == 'h') {
        // Ajratuvchi tutuq endi kerak emas: Is'hoq → Ishoq.
        out
          ..write(w[i])
          ..write(w[i + 2]);
        i += 3;
        continue;
      }
      if ((c == 's' || c == 'c') && next == 'h') {
        out.write(switch ((c, up)) {
          ('s', true) => 'Ş',
          ('s', false) => 'ş',
          (_, true) => 'Ç',
          _ => 'ç',
        });
        i += 2;
        continue;
      }
      if (_isApos(w[i])) {
        // Tutuq belgisi — rasmiy ʼ (U+02BC); chetdagisi — qo'shtirnoq.
        out.write(_afterLetter(w, i) && isLetterAt(i + 1) ? 'ʼ' : w[i]);
        i++;
        continue;
      }
      out.write(w[i]);
      i++;
    }
    return out.toString();
  }
}

enum _Target { cyrillic, newLatin }

/// ICU xabarini aylanib chiqadi: matn qismlariga funksiya qo'llaydi,
/// sintaksis (qavslar, nomlar, kalit so'zlar, tanlovchilar) aynan qoladi.
class _IcuMapper {
  _IcuMapper(this.s, this.f);

  final String s;
  final String Function(String) f;
  int i = 0;

  String message({required bool nested}) {
    final out = StringBuffer();
    final text = StringBuffer();
    void flush() {
      if (text.isEmpty) return;
      out.write(f(text.toString()));
      text.clear();
    }

    while (i < s.length) {
      final c = s[i];
      if (c == '{') {
        flush();
        out.write(_argument());
        continue;
      }
      if (c == '}') {
        if (!nested) throw const FormatException('ortiqcha }');
        break;
      }
      text.write(c);
      i++;
    }
    flush();
    return out.toString();
  }

  String _argument() {
    final start = i;
    i++; // {
    final close = s.indexOf(RegExp('[,}]'), i);
    if (close < 0) throw const FormatException('yopilmagan {');
    if (s[close] == '}') {
      i = close + 1;
      return s.substring(start, i);
    }
    final typeEnd = s.indexOf(RegExp('[,}]'), close + 1);
    if (typeEnd < 0) throw const FormatException('yopilmagan {');
    final type = s.substring(close + 1, typeEnd).trim();
    if (s[typeEnd] == '}' || !const {'plural', 'select', 'selectordinal'}.contains(type)) {
      // {n, number} kabi — o'zgarishsiz.
      final end = s.indexOf('}', close);
      i = end + 1;
      return s.substring(start, i);
    }
    final out = StringBuffer(s.substring(start, typeEnd + 1));
    i = typeEnd + 1;
    while (true) {
      final ws = _skipSpaces();
      if (i >= s.length) throw const FormatException('yopilmagan ICU');
      if (s[i] == '}') {
        out
          ..write(ws)
          ..write('}');
        i++;
        return out.toString();
      }
      final selStart = i;
      while (i < s.length && s[i] != '{' && s[i] != '}' && s[i].trim().isNotEmpty) {
        i++;
      }
      final selector = s.substring(selStart, i);
      final gap = _skipSpaces();
      if (i >= s.length || s[i] != '{' || selector.isEmpty) throw const FormatException('ICU tanlovchisi');
      i++; // {
      final inner = message(nested: true);
      if (i >= s.length || s[i] != '}') throw const FormatException('yopilmagan ICU');
      i++; // }
      out.write('$ws$selector$gap{$inner}');
    }
  }

  String _skipSpaces() {
    final start = i;
    while (i < s.length && s[i].trim().isEmpty) {
      i++;
    }
    return s.substring(start, i);
  }
}
