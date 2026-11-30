import 'package:xml/xml.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_props.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_xml.dart';

/// Ro'yxat bandi: belgisi ("1.", "2.1.", "а)", "•") va daraja xossalari
/// (chekinish va belgi shrifti). [suffix] — belgidan keyin: `tab` (osilgan
/// belgi), `space` yoki `nothing` (belgi matn bilan bir qatorda).
class DocxListItem {
  const DocxListItem(this.marker, this.para, this.run, this.suffix);

  final String marker;
  final DocxParaProps para;
  final DocxRunProps run;
  final String suffix;
}

/// `word/numbering.xml`: ro'yxat darajalari (`w:abstractNum/w:lvl`) va ularga
/// havolalar (`w:num`). Sanoq hujjat tartibida yuritiladi ([next]): bir
/// `abstractNum` dagi ro'yxatlar davom etadi, `w:startOverride` — qaytadan;
/// yuqori daraja oshsa, quyi darajalar qaytadan boshlanadi. Belgilar
/// soddalashtirilgan: raqamli ro'yxat — `w:lvlText` bo'yicha ("1.", "1.2.",
/// "а)"), belgili ro'yxat — "•" (chiziqcha — "–").
class DocxNumbering {
  DocxNumbering._(this._abstracts, this._nums);

  static final empty = DocxNumbering._(const {}, const {});

  factory DocxNumbering.parse(XmlElement? root) {
    if (root == null) return empty;
    final n = DocxNames.of(root);
    final abstracts = <String, Map<int, _Level>>{};
    for (final a in n.children(root, 'abstractNum')) {
      final id = n.attr(a, 'abstractNumId');
      if (id == null) continue;
      abstracts[id] = {
        for (final l in n.children(a, 'lvl'))
          if (int.tryParse(n.attr(l, 'ilvl') ?? '') case final i? when i >= 0 && i < 9) i: _Level.parse(l, n),
      };
    }
    final nums = <String, _Num>{};
    for (final x in n.children(root, 'num')) {
      final id = n.attr(x, 'numId');
      final abstractId = n.val(n.child(x, 'abstractNumId'));
      if (id == null || abstractId == null) continue;
      final starts = <int, int>{};
      final levels = <int, _Level>{};
      for (final o in n.children(x, 'lvlOverride')) {
        final i = int.tryParse(n.attr(o, 'ilvl') ?? '');
        if (i == null || i < 0 || i >= 9) continue;
        final start = int.tryParse(n.val(n.child(o, 'startOverride')) ?? '');
        if (start != null) starts[i] = _clampStart(start);
        final lvl = n.child(o, 'lvl');
        if (lvl != null) levels[i] = _Level.parse(lvl, n);
      }
      nums[id] = _Num(abstractId, starts, levels);
    }
    return DocxNumbering._(abstracts, nums);
  }

  final Map<String, Map<int, _Level>> _abstracts;
  final Map<String, _Num> _nums;

  /// `abstractNumId` → har daraja joriy qiymati (null — hali ishlatilmagan).
  final _counters = <String, List<int?>>{};

  /// `w:startOverride` qo'llangan `numId` lar (birinchi ishlatilganda bir marta).
  final _restarted = <String>{};

  /// Navbatdagi band ([numId] va daraja [ilvl]); null — ro'yxat emas (`numId` "0" yoki topilmadi).
  DocxListItem? next(String? numId, int? ilvl) {
    if (numId == null || numId == '0') return null;
    final num = _nums[numId];
    if (num == null) return null;
    final levels = _abstracts[num.abstractId] ?? const <int, _Level>{};
    _Level? levelAt(int i) => num.levels[i] ?? levels[i];
    final at = (ilvl ?? 0).clamp(0, 8);
    final level = levelAt(at);
    if (level == null) return null;
    final counters = _counters.putIfAbsent(num.abstractId, () => List<int?>.filled(9, null));
    if (_restarted.add(numId)) {
      for (final e in num.starts.entries) {
        counters[e.key] = e.value - 1;
        for (var d = e.key + 1; d < 9; d++) {
          counters[d] = null;
        }
      }
    }
    counters[at] = (counters[at] ?? level.start - 1) + 1;
    for (var d = at + 1; d < 9; d++) {
      counters[d] = null;
    }
    final String marker;
    if (level.format == 'bullet') {
      marker = _bullet(level.text);
    } else if (level.format == 'none') {
      marker = level.text.replaceAll(RegExp('%[1-9]'), '').trim();
    } else {
      marker = level.text.replaceAllMapped(RegExp('%([1-9])'), (m) {
        final k = int.parse(m.group(1)!) - 1;
        final ref = levelAt(k);
        final value = counters[k] ?? ref?.start ?? 1;
        return _format(level.legal ? 'decimal' : (ref?.format ?? 'decimal'), value);
      });
    }
    return DocxListItem(marker, level.para, level.run, level.suffix);
  }

  static String _bullet(String text) {
    final t = text.trim();
    return t == '-' || t == '–' || t == '—' || t == '−' ? '–' : '•';
  }

  static const _russian = 'абвгдежзиклмнопрстуфхцчшщэюя';

  static String _format(String format, int value) {
    final v = value < 0 ? 0 : value;
    switch (format) {
      case 'decimalZero':
        return v < 10 ? '0$v' : '$v';
      case 'upperRoman':
        return _roman(v);
      case 'lowerRoman':
        return _roman(v).toLowerCase();
      case 'upperLetter':
        return _letters(v, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ');
      case 'lowerLetter':
        return _letters(v, 'abcdefghijklmnopqrstuvwxyz');
      case 'russianLower':
        return _letters(v, _russian);
      case 'russianUpper':
        return _letters(v, _russian.toUpperCase());
      default:
        // decimal, ordinal, cardinalText, decimalEnclosed… — oddiy raqam.
        return '$v';
    }
  }

  /// Word kabi: a … z, keyin aa … zz (o'sha harf takrorlanadi). Juda katta
  /// qiymatda (begona fayl) — oddiy raqam: belgi cheksiz uzaymasin.
  static String _letters(int v, String alphabet) {
    if (v <= 0) return '';
    final n = alphabet.length;
    final times = (v - 1) ~/ n + 1;
    if (times > _maxLetterRepeat) return '$v';
    final letter = alphabet[(v - 1) % n];
    return letter * times;
  }

  static const _maxLetterRepeat = 4;

  /// Ro'yxat boshlanishi (`w:start`, `w:startOverride`) — Word chegarasi 0..32767.
  static int _clampStart(int v) => v < 0 ? 0 : (v > 32767 ? 32767 : v);

  static String _roman(int v) {
    if (v <= 0 || v >= 4000) return '$v';
    const values = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1];
    const symbols = ['M', 'CM', 'D', 'CD', 'C', 'XC', 'L', 'XL', 'X', 'IX', 'V', 'IV', 'I'];
    final out = StringBuffer();
    var rest = v;
    for (var i = 0; i < values.length; i++) {
      while (rest >= values[i]) {
        out.write(symbols[i]);
        rest -= values[i];
      }
    }
    return out.toString();
  }
}

class _Num {
  const _Num(this.abstractId, this.starts, this.levels);

  final String abstractId;
  final Map<int, int> starts;
  final Map<int, _Level> levels;
}

class _Level {
  const _Level({
    required this.start,
    required this.format,
    required this.text,
    required this.suffix,
    required this.legal,
    required this.para,
    required this.run,
  });

  factory _Level.parse(XmlElement l, DocxNames n) => _Level(
    start: DocxNumbering._clampStart(int.tryParse(n.val(n.child(l, 'start')) ?? '') ?? 1),
    format: n.val(n.child(l, 'numFmt')) ?? 'decimal',
    text: _short(n.val(n.child(l, 'lvlText')) ?? ''),
    suffix: n.val(n.child(l, 'suff')) ?? 'tab',
    legal: n.flag(l, 'isLgl') ?? false,
    para: DocxParaProps.parse(n.child(l, 'pPr'), n),
    run: DocxRunProps.parse(n.child(l, 'rPr'), n),
  );

  /// Belgi andozasi ko'pi bilan 64 belgi (har band uchun takrorlanadi).
  static String _short(String text) => text.length <= 64 ? text : text.substring(0, 64);

  final int start;
  final String format;
  final String text;
  final String suffix;
  final bool legal;
  final DocxParaProps para;
  final DocxRunProps run;
}
