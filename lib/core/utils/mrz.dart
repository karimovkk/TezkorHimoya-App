import 'package:flutter/foundation.dart' show immutable;

/// Pasport (TD3, 2 × 44) yoki ID-karta (TD1, 3 × 30) pastidagi mashina o'qiydigan qatorlar
/// (MRZ, ICAO 9303) — kamera matnidan o'qish va nazorat raqamlarini tekshirish.
///
/// Kamera matni ishonchsiz: bo'shliqlar, «« → <<, raqam maydonida O/0, I/1 adashishi. Shuning
/// uchun har maydon o'z turi bo'yicha tuzatiladi (raqam maydonida harf → raqam, ism maydonida
/// raqam → harf) va hujjat raqami, tug'ilgan sana, muddat va umumiy nazorat raqami to'g'ri
/// kelgandagina natija qaytadi. Ism nazorat raqami bilan himoyalanmagan — natija baribir
/// foydalanuvchiga tasdiq uchun ko'rsatiladi.
///
/// Hech narsa saqlanmaydi va log qilinmaydi.
@immutable
class MrzData {
  const MrzData({
    required this.kind,
    required this.surname,
    required this.givenNames,
    required this.documentNumber,
    required this.nationality,
    required this.birthDate,
    required this.expiryDate,
    required this.sex,
    required this.personalNumber,
  });

  final MrzKind kind;

  /// Katta harflarda, ICAO lotinida (`KARIMOV`).
  final String surname;
  final String givenNames;
  final String documentNumber;

  /// Uch harfli davlat kodi (`UZB`).
  final String nationality;
  final DateTime? birthDate;
  final DateTime? expiryDate;

  /// `M`, `F` yoki ''.
  final String sex;

  /// Shaxsiy raqam (O'zbekistonda — JShShIR, 14 raqam) yoki ''.
  final String personalNumber;

  /// JShShIR: aynan 14 raqam bo'lsa, aks holda ''.
  String get pinfl => RegExp(r'^\d{14}$').hasMatch(personalNumber) ? personalNumber : '';

  /// "Karimov Aziz Akmalovich" ko'rinishidagi to'liq ism (familiya oldin).
  String get fullName => [surname, givenNames].where((s) => s.isNotEmpty).map(titleCase).join(' ');

  bool expiredAt(DateTime now) => expiryDate != null && expiryDate!.isBefore(DateTime(now.year, now.month, now.day));

  @override
  bool operator ==(Object other) =>
      other is MrzData &&
      other.kind == kind &&
      other.surname == surname &&
      other.givenNames == givenNames &&
      other.documentNumber == documentNumber &&
      other.nationality == nationality &&
      other.birthDate == birthDate &&
      other.expiryDate == expiryDate &&
      other.sex == sex &&
      other.personalNumber == personalNumber;

  @override
  int get hashCode =>
      Object.hash(kind, surname, givenNames, documentNumber, nationality, birthDate, expiryDate, sex, personalNumber);

  /// `KARIMOV` → `Karimov`, `ABDUL-AZIZ` → `Abdul-Aziz` (har so'z va chiziqchadan keyin).
  static String titleCase(String s) => s
      .toLowerCase()
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w.split('-').map((p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1)).join('-'))
      .join(' ');
}

enum MrzKind { passport, idCard }

abstract final class Mrz {
  static const _td3 = 44;
  static const _td1 = 30;

  /// Kamera matnidan (bir nechta satr, istalgan tartibda) MRZ ni topadi va o'qiydi.
  /// Topilmasa yoki nazorat raqamlari mos kelmasa — null.
  static MrzData? parse(Iterable<String> lines) {
    final rows = [for (final l in lines) ...l.split('\n')].map(normalize).where((l) => l.length >= 26).toList();
    for (var i = 0; i + 1 < rows.length; i++) {
      final a = _fit(rows[i], _td3);
      final b = _fit(rows[i + 1], _td3);
      if (a != null && b != null && a.startsWith('P')) {
        final r = _parseTd3(a, b);
        if (r != null) return r;
      }
    }
    for (var i = 0; i + 2 < rows.length; i++) {
      final a = _fit(rows[i], _td1);
      final b = _fit(rows[i + 1], _td1);
      final c = _fit(rows[i + 2], _td1);
      if (a != null && b != null && c != null && RegExp('^[IAC]').hasMatch(a)) {
        final r = _parseTd1(a, b, c);
        if (r != null) return r;
      }
    }
    return null;
  }

  /// Katta harf, bo'shliqsiz; «, ‹, ( kabi belgilar → `<`.
  static String normalize(String raw) {
    final s = raw
        .toUpperCase()
        .replaceAll('«', '<<')
        .replaceAll(RegExp(r'[‹<(\[{]'), '<')
        .replaceAll(RegExp(r'\s'), '');
    return s.replaceAll(RegExp(r'[^A-Z0-9<]'), '');
  }

  /// Uzunlik [n] ga yaqin bo'lsa (OCR oxiridagi `<` larni tashlab yuborishi mumkin) — `<` bilan
  /// to'ldiriladi; juda uzun yoki qisqa — null.
  static String? _fit(String s, int n) {
    if (s.length == n) return s;
    if (s.length < n && s.length >= n - 4 && s.contains('<')) return s.padRight(n, '<');
    return null;
  }

  static const _toDigit = {
    'O': '0',
    'Q': '0',
    'D': '0',
    'U': '0',
    'I': '1',
    'L': '1',
    'Z': '2',
    'S': '5',
    'G': '6',
    'B': '8',
    'T': '7',
  };
  static const _toLetter = {'0': 'O', '1': 'I', '2': 'Z', '5': 'S', '6': 'G', '8': 'B'};

  static String _digits(String s) => s.split('').map((c) => _toDigit[c] ?? c).join();
  static String _letters(String s) => s.split('').map((c) => _toLetter[c] ?? c).join();

  /// ICAO 9303 nazorat raqami: og'irliklar 7, 3, 1; `<` = 0, A = 10 … Z = 35.
  static int checkDigit(String s) {
    const weights = [7, 3, 1];
    var sum = 0;
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      final v = c >= 48 && c <= 57
          ? c - 48
          : c >= 65 && c <= 90
          ? c - 55
          : 0;
      sum += v * weights[i % 3];
    }
    return sum % 10;
  }

  static bool _ok(String field, String check) =>
      check == '<' ? field.replaceAll('<', '').isEmpty : int.tryParse(check) == checkDigit(field);

  static MrzData? _parseTd3(String l1, String l2) {
    final doc = l2.substring(0, 9);
    final docCheck = _digits(l2.substring(9, 10));
    final nat = _letters(l2.substring(10, 13));
    final birth = _digits(l2.substring(13, 19));
    final birthCheck = _digits(l2.substring(19, 20));
    final sex = l2.substring(20, 21);
    final expiry = _digits(l2.substring(21, 27));
    final expiryCheck = _digits(l2.substring(27, 28));
    final personalRaw = l2.substring(28, 42);
    final personalCheck = _digits(l2.substring(42, 43));
    // Boshqa davlatlarda shaxsiy raqam harfli bo'lishi mumkin — avval o'zi, keyin raqamga tuzatilgani.
    final personal = _ok(personalRaw, personalCheck) ? personalRaw : _digits(personalRaw);
    final finalCheck = _digits(l2.substring(43, 44));
    final docFixed = _docNumber(doc, docCheck);
    if (docFixed == null || !_ok(birth, birthCheck) || !_ok(expiry, expiryCheck)) return null;
    if (personal.replaceAll('<', '').isNotEmpty && !_ok(personal, personalCheck)) return null;
    final composite = '$docFixed$docCheck$birth$birthCheck$expiry$expiryCheck$personal$personalCheck';
    if (!_ok(composite, finalCheck)) return null;
    final names = _names(l1.substring(5));
    return MrzData(
      kind: MrzKind.passport,
      surname: names.$1,
      givenNames: names.$2,
      documentNumber: docFixed.replaceAll('<', ''),
      nationality: nat,
      birthDate: _date(birth, past: true),
      expiryDate: _date(expiry, past: false),
      sex: sex == 'M' || sex == 'F' ? sex : '',
      personalNumber: personal.replaceAll('<', ''),
    );
  }

  static MrzData? _parseTd1(String l1, String l2, String l3) {
    final doc = l1.substring(5, 14);
    final docCheck = _digits(l1.substring(14, 15));
    final optional1 = l1.substring(15, 30);
    final birth = _digits(l2.substring(0, 6));
    final birthCheck = _digits(l2.substring(6, 7));
    final sex = l2.substring(7, 8);
    final expiry = _digits(l2.substring(8, 14));
    final expiryCheck = _digits(l2.substring(14, 15));
    final nat = _letters(l2.substring(15, 18));
    final optional2 = l2.substring(18, 29);
    final finalCheck = _digits(l2.substring(29, 30));
    final docFixed = _docNumber(doc, docCheck);
    if (docFixed == null || !_ok(birth, birthCheck) || !_ok(expiry, expiryCheck)) return null;
    final composite =
        '${l1.substring(5, 30).replaceRange(0, 10, '$docFixed$docCheck')}$birth$birthCheck$expiry$expiryCheck$optional2';
    if (!_ok(composite, finalCheck)) return null;
    // O'zbekiston ID-kartasida JShShIR 1-qatorning qo'shimcha maydonida (14 raqam).
    final pinfl =
        RegExp(r'\d{14}').firstMatch(_digits(optional1))?.group(0) ??
        RegExp(r'\d{14}').firstMatch(_digits(optional2))?.group(0) ??
        '';
    final names = _names(l3);
    return MrzData(
      kind: MrzKind.idCard,
      surname: names.$1,
      givenNames: names.$2,
      documentNumber: docFixed.replaceAll('<', ''),
      nationality: nat,
      birthDate: _date(birth, past: true),
      expiryDate: _date(expiry, past: false),
      sex: sex == 'M' || sex == 'F' ? sex : '',
      personalNumber: pinfl,
    );
  }

  /// Hujjat raqami harf va raqam aralash (`AA1234567`): avval o'zi, keyin raqam qismi tuzatilgan
  /// varianti nazorat raqami bilan tekshiriladi.
  static String? _docNumber(String doc, String check) {
    if (_ok(doc, check)) return doc;
    // O'zbekiston: 2 harf + 7 raqam.
    final fixed = _letters(doc.substring(0, 2)) + _digits(doc.substring(2));
    if (_ok(fixed, check)) return fixed;
    return null;
  }

  /// `KARIMOV<<AZIZ<AKMAL<<<<` → (KARIMOV, AZIZ AKMAL). OCR oxiridagi `<` larni `K` deb o'qisa
  /// (`AZIZ<<KKK<<`), 2+ `<` dan keyingi faqat `K`/`<` dan iborat qism tashlanadi.
  static (String, String) _names(String raw) {
    var s = _letters(raw);
    s = s.replaceAll(RegExp(r'<<[K<]*$'), '');
    final parts = s.split('<<');
    String clean(String p) => p.replaceAll(RegExp('<+'), ' ').replaceAll(RegExp(r'[^A-Z \-]'), '').trim();
    final surname = clean(parts.first);
    final given = parts.length > 1 ? clean(parts.sublist(1).join(' ')) : '';
    return (surname, given.replaceAll(RegExp(r'\s+'), ' '));
  }

  /// `YYMMDD`. Tug'ilgan sana — o'tmishda (kelajakdagi yil bo'lsa — 1900-yillar), muddat — 2000-yillar.
  static DateTime? _date(String s, {required bool past}) {
    if (!RegExp(r'^\d{6}$').hasMatch(s)) return null;
    final yy = int.parse(s.substring(0, 2));
    final mm = int.parse(s.substring(2, 4));
    final dd = int.parse(s.substring(4, 6));
    if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return null;
    final now = DateTime.now().year % 100;
    final year = past ? (yy > now ? 1900 + yy : 2000 + yy) : 2000 + yy;
    final d = DateTime(year, mm, dd);
    return d.month == mm ? d : null;
  }
}
