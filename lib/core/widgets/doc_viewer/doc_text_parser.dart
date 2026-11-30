// Backend'ning oddiy matni (`POST /document-templates/{id}/render`,
// `POST /document-requests/{id}/preview`, platforma hujjatlari) → hujjat
// bloklari. Matnda formatlash yo'q (faqat `\n` qatorlar), shuning uchun
// tuzilish ish yuritish odatlari bo'yicha tiklanadi:
// - sarlavhadan oldingi qisqa qatorlar — o'ng tomondagi "kimga/kimdan" bloki;
// - birinchi KATTA HARFLI qator ("DA'VO ARIZA") — sarlavha (o'rtada, qalin),
//   ostidagi "(…)" qator — izoh-sarlavha (o'rtada);
// - boshqa katta harfli qisqa qator ("SO'RAYMAN:") — o'rtada, qalin;
//   raqamli qisqa sarlavha ("1. Umumiy qoidalar") — chapda, qalin;
// - "Ilova:" va undan keyingi raqamli bandlar — chap chetdan, chekinishsiz;
// - keng bo'shliq bilan ajratilgan qator (`Rahbar: ____      Sana: ____`) —
//   imzo qatori: chap va o'ng (ko'rinmas jadval);
// - qolganlari — xatboshi: 1,25 sm chekinish, ikki chetga tekislangan;
// - `{Yorliq}` va `{{field}}` — to'ldiriladigan joy (qavssiz yorliq);
// - bo'sh qator — xatboshilar orasidagi bo'shliq; `\f` — yangi varaq.
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';

final _marker = RegExp(r'\{\{\s*([^{}\n]{1,80}?)\s*\}\}|\{([^{}\n]{1,160})\}');
final _cellGap = RegExp(r'\t+|\s{3,}');
final _wideGap = RegExp(r'\t+|\s{5,}');
final _flushStart = RegExp(
  r'^(ilova|ilovalar|илова|иловалар|приложение|приложения|izoh|изоҳ|примечание)\s*:',
  caseSensitive: false,
  unicode: true,
);
final _numbered = RegExp(r'^\d{1,2}[.)]\s');
final _numberedHead = RegExp(r'^\d{1,2}(\.\d{1,2})*\.?\s+\S');
final _leadNumber = RegExp(r'^(\d{1,2})\.');
final _endsWithPunct = RegExp(r'[.;:,]$');
final _blankLine = RegExp(r'^[_.…\s-]+$');
final _labelLine = RegExp(r'^[^:]{1,40}:');

/// Ish yuritishdagi xatboshi chekinishi (1,25 sm).
const docParagraphIndentMm = 12.5;

final _digitGroup = RegExp(r'(?<=\d) (?=\d{3}(?!\d))');

/// Raqam guruhlari orasidagi bo'shliq bo'linmaydigan bo'ladi ("STIR: 305 117
/// 842", "12 500 000") — qator oxirida raqam ikkiga bo'linib qolmaydi.
String docKeepNumbers(String text) => text.replaceAll(_digitGroup, '\u00A0');

/// Oddiy matn → bloklar.
///
/// [placeholders] — `{Yorliq}` va `{{field}}` to'ldiriladigan joy bo'ladimi
/// (shablon va to'ldirish ko'rinishi — ha; platforma hujjatlari va tayyor
/// matn — yo'q, qavslar matnning o'zi). [labels] — `{{field}}` kalitining
/// anketadagi yorlig'i (`court_name` → "Sud nomi"); topilmasa kalit
/// odamga o'qiladigan qilinadi ("Court name"). Chekinishlar [spec] ning matn
/// ustuniga nisbatan hisoblanadi.
List<DocBlock> parseDocText(
  String text, {
  bool placeholders = true,
  Map<String, String> labels = const {},
  DocPageSpec spec = DocPageSpec.a4,
}) {
  final lines = docKeepNumbers(text)
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll('\f', '\n\f\n')
      .split('\n')
      .map((l) => l == '\f' ? l : l.trimRight())
      .toList();
  final p = _Parser(lines, placeholders: placeholders, labels: labels, spec: spec);
  return p.run();
}

class _Parser {
  _Parser(this.lines, {required this.placeholders, required this.labels, required this.spec});

  final List<String> lines;
  final bool placeholders;
  final Map<String, String> labels;
  final DocPageSpec spec;
  final out = <DocBlock>[];

  double get _line => spec.linePt;

  bool _hasMarker(String s) => placeholders && _marker.hasMatch(s);

  /// Belgilardan tashqari kichik harf yo'q va kamida 3 ta harf bor.
  bool _caps(String line) {
    final bare = placeholders ? line.replaceAll(_marker, '') : line;
    var letters = 0;
    for (final r in bare.runes) {
      final ch = String.fromCharCode(r);
      final up = ch.toUpperCase();
      if (up == ch.toLowerCase()) continue;
      if (ch != up) return false;
      letters++;
    }
    return letters >= 3;
  }

  String _next(int i) {
    for (var j = i + 1; j < lines.length; j++) {
      final l = lines[j].trim();
      if (l.isNotEmpty) return l;
    }
    return '';
  }

  String _prev(int i) {
    for (var j = i - 1; j >= 0; j--) {
      final l = lines[j].trim();
      if (l.isNotEmpty) return l;
    }
    return '';
  }

  /// "Kimga/kimdan" blokining qatori ("Da'vogar: …") — sarlavha emas, uning oldidagi qism.
  bool _isLabelLine(String l) => l.length <= 100 && _labelLine.hasMatch(l);

  /// Sarlavha: belgisiz, ":" siz, butunlay katta harfli qator; undan keyin
  /// "kimga/kimdan" qatori kelmaydi ("TOSHKENT SHAHAR SUDIGA" + "Da'vogar: …"
  /// — bosh qism, sarlavha emas). Matn boshidagi 30 qatordan uzoqda emas.
  int _titleIndex() {
    var seen = 0;
    for (var i = 0; i < lines.length; i++) {
      // Bo'sh qator va `\f` (u ham bo'shliq) hisobga olinmaydi.
      final l = lines[i].trim();
      if (l.isEmpty) continue;
      if (++seen > 30) return -1;
      if (l.length <= 90 && !l.contains(':') && !_hasMarker(l) && _caps(l) && !_isLabelLine(_next(i))) return i;
    }
    return -1;
  }

  bool _shortNumbered(String l) => l.length <= 80 && _numberedHead.hasMatch(l);

  /// Keyingi qator shu raqamning bandi ("2. Huquqlar" → "2.1. …").
  bool _opensSection(String l, String next) {
    final m = _leadNumber.firstMatch(l);
    return m != null && next.startsWith('${m.group(1)}.') && RegExp(r'^\d{1,2}\.\d').hasMatch(next);
  }

  List<DocRun> _runs(String s, {bool bold = false}) {
    final text = s.replaceAll('\t', '    ');
    if (!placeholders) return [DocRun(text, bold: bold)];
    final runs = <DocRun>[];
    var at = 0;
    for (final m in _marker.allMatches(text)) {
      final key = m.group(1)?.trim();
      final label = key != null ? (labels[key] ?? _humanize(key)) : m.group(2)!.trim();
      if (label.isEmpty) continue; // "{ }" — matnning o'zi
      if (m.start > at) runs.add(DocRun(text.substring(at, m.start), bold: bold));
      runs.add(DocRun.placeholder(label, bold: bold));
      at = m.end;
    }
    if (at < text.length) runs.add(DocRun(text.substring(at), bold: bold));
    return runs;
  }

  List<DocBlock> run() {
    final title = _titleIndex();
    // Sarlavhadan oldingi qism o'ng blok bo'ladi, agar u qisqa qatorlardan iborat bo'lsa.
    final head = title <= 0 ? const <String>[] : lines.sublist(0, title);
    final headLines = head.map((l) => l.trim()).where((l) => l.isNotEmpty);
    final addressee =
        title > 0 && !head.contains('\f') && headLines.length <= 16 && headLines.every((l) => l.length <= 100);
    final addresseeIndent = spec.contentWidthMm * 0.46;

    var gap = 0.0;
    var afterHeading = false;
    var inFlush = false;
    for (var i = 0; i < lines.length; i++) {
      // `\f` — bo'shliq belgisi: `trim` dan oldin tekshiriladi.
      if (lines[i] == '\f') {
        out.add(const DocPageBreak());
        gap = 0;
        afterHeading = false;
        inFlush = false;
        continue;
      }
      final l = lines[i].trim();
      if (l.isEmpty) {
        if (out.isNotEmpty) gap = _line * 0.75;
        inFlush = false;
        continue;
      }
      final before = out.isEmpty || out.last is DocPageBreak ? 0.0 : gap;
      gap = 0;

      if (addressee && i < title) {
        out.add(DocParagraph(_runs(l), leftIndentMm: addresseeIndent, spaceBeforePt: before));
        continue;
      }
      if (i == title) {
        out.add(
          DocParagraph(
            _runs(l, bold: true),
            align: DocAlign.center,
            keepWithNext: true,
            spaceBeforePt: before + (before > 0 ? _line * 0.4 : 0),
          ),
        );
        afterHeading = true;
        continue;
      }
      if (afterHeading && l.startsWith('(') && l.endsWith(')')) {
        out.add(DocParagraph(_runs(l), align: DocAlign.center, keepWithNext: true, spaceBeforePt: before));
        afterHeading = false;
        continue;
      }
      afterHeading = false;

      if (_flushStart.hasMatch(l)) {
        inFlush = true;
        out.add(DocParagraph(_runs(l), spaceBeforePt: before));
        continue;
      }
      if (inFlush && _numbered.hasMatch(l)) {
        out.add(DocParagraph(_runs(l), spaceBeforePt: before));
        continue;
      }
      // Imzo qatori (`____`) katta harfli bo'lsa ham — qator; keng bo'shliqli
      // boshqa qatorlar — sarlavhalardan keyin tekshiriladi.
      final row = _row(l);
      if (row != null && l.contains('___')) {
        out.add(_rowTable(row, before));
        continue;
      }
      if (l.length <= 60 && !_hasMarker(l) && _caps(l)) {
        out.add(
          DocParagraph(
            _runs(l, bold: true),
            align: DocAlign.center,
            keepWithNext: true,
            spaceBeforePt: before + _line * 0.25,
          ),
        );
        afterHeading = true;
        continue;
      }
      final prev = _prev(i);
      final next = _next(i);
      if (_shortNumbered(l) &&
          !_hasMarker(l) &&
          !_endsWithPunct.hasMatch(l) &&
          (_opensSection(l, next) || (!_shortNumbered(prev) && !prev.endsWith(':') && !_shortNumbered(next)))) {
        out.add(DocParagraph(_runs(l, bold: true), keepWithNext: true, spaceBeforePt: before + _line * 0.25));
        continue;
      }
      if (row != null) {
        out.add(_rowTable(row, before));
        continue;
      }
      if (_blankLine.hasMatch(l)) {
        out.add(DocParagraph(_runs(l), spaceBeforePt: before));
        continue;
      }
      out.add(
        DocParagraph(_runs(l), align: DocAlign.justify, firstLineIndentMm: docParagraphIndentMm, spaceBeforePt: before),
      );
    }
    while (out.isNotEmpty && out.last is DocPageBreak) {
      out.removeLast();
    }
    return out;
  }

  /// Qator → ko'rinmas jadval: birinchi qism chapda, oxirgisi o'ngda, o'rtadagisi o'rtada.
  DocTable _rowTable(List<String> row, double before) {
    DocAlign align(int c) => c == 0
        ? DocAlign.start
        : c == row.length - 1
        ? DocAlign.end
        : DocAlign.center;
    final cells = [
      for (var c = 0; c < row.length; c++) DocTableCell([DocParagraph(_runs(row[c]), align: align(c))]),
    ];
    return DocTable([cells], borders: false, spaceBeforePt: before + (out.isEmpty ? 0 : _line * 0.6));
  }

  /// Keng bo'shliq bilan ajratilgan qator (imzo, sana, joy): 2–3 qism.
  List<String>? _row(String l) {
    final underscores = l.contains('___');
    final parts = l.split(underscores ? _cellGap : _wideGap).where((p) => p.trim().isNotEmpty).toList();
    if (parts.length < 2 || parts.length > 3) return null;
    if (!underscores && (l.length > 120 || parts.any((p) => p.length > 60))) return null;
    return parts.map((p) => p.trim()).toList();
  }
}

/// `court_name` → "Court name".
String _humanize(String key) {
  final s = key.replaceAll(RegExp(r'[_\s]+'), ' ').trim();
  return s.isEmpty ? key : s[0].toUpperCase() + s.substring(1);
}
