import 'dart:convert' show latin1;
import 'dart:io';
import 'dart:typed_data';

import 'package:tezkor_himoya_app/features/scanner/data/jpeg_info.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_writer.dart';
import 'package:tezkor_himoya_app/features/scanner/pdf_tools/data/pdf_crypto.dart';

/// PDF'ni sahifalarga ajratib bo'lmadi.
enum PdfReadProblem {
  /// Bu ilovaning skani emas (yoki tuzilmasi boshqacha) — tizim chizadi.
  foreign,

  /// Parol bilan himoyalangan, parol berilmagan.
  locked,

  /// Parol noto'g'ri.
  wrongPassword,

  /// Fayl buzilgan yoki o'qilmadi.
  damaged,
}

class PdfReadException implements Exception {
  const PdfReadException(this.problem);

  final PdfReadProblem problem;

  @override
  String toString() => 'PdfReadException($problem)';
}

/// Ilovaning o'z skan PDF'ini ([ScanPdfWriter] yozgan) asl JPEG sahifalariga
/// ajratadi (2026-11-24, "PDF vositalari"): birlashtirish, sahifalarni ajratish,
/// siqish va parol qo'yishda sahifalar qayta siqilmaydi — sifat yo'qolmaydi.
///
/// - Sahifalar `/Pages` → `/Kids` tartibida; har sahifada bitta JPEG
///   (`/DCTDecode`) va joylash matritsasi (burilish shundan olinadi; JPEG'ning
///   EXIF yo'nalishi ayirib tashlanadi — qayta yozilganda yana qo'shiladi);
/// - parolli fayl (R2–R4, RC4 yoki AESV2) — to'g'ri parol bilan ochiladi;
/// - boshqa tuzilmadagi PDF — [PdfReadProblem.foreign] (uni tizim chizadi).
///
/// Fayl mazmuni hech qayerga yozilmaydi va logga chiqmaydi. Fon isolate'da
/// chaqiriladi ([extractToFiles]).
abstract final class ScanPdfReader {
  /// Fayl parol bilan himoyalanganmi (trailer'da `/Encrypt`). O'qib bo'lmasa — false.
  static bool isEncrypted(Uint8List bytes) {
    try {
      return _Doc.parse(bytes).trailer.contains('/Encrypt');
    } catch (_) {
      return false;
    }
  }

  /// Sahifalar soni (o'z skan bo'lmasa ham — `/Count`). O'qib bo'lmasa — null.
  static int? pageCount(Uint8List bytes) {
    try {
      final doc = _Doc.parse(bytes);
      return doc.pageRefs().length;
    } catch (_) {
      return null;
    }
  }

  /// Sahifalar: JPEG baytlari va burilish. [only] — faqat shu tartib raqamlari (0 dan).
  static List<({Uint8List jpeg, int turns})> read(Uint8List bytes, {String password = '', Set<int>? only}) {
    final _Doc doc;
    try {
      doc = _Doc.parse(bytes);
    } on PdfReadException {
      rethrow;
    } catch (_) {
      throw const PdfReadException(PdfReadProblem.damaged);
    }
    doc.unlock(password);
    final refs = doc.pageRefs();
    if (refs.isEmpty) throw const PdfReadException(PdfReadProblem.foreign);
    final out = <({Uint8List jpeg, int turns})>[];
    for (var i = 0; i < refs.length; i++) {
      if (only != null && !only.contains(i)) continue;
      out.add(doc.scanPage(refs[i]));
    }
    return out;
  }

  /// [pdfPath] sahifalarini [outDir] ga `p<N>.jpg` qilib yozadi (fon isolate'da
  /// chaqiriladi). Natija — PDF yozuvchisi uchun sahifalar (burilishi bilan).
  static List<ScanPdfPage> extractToFiles(String pdfPath, String outDir, {String password = '', Set<int>? only}) {
    final Uint8List bytes;
    try {
      bytes = File(pdfPath).readAsBytesSync();
    } on FileSystemException {
      throw const PdfReadException(PdfReadProblem.damaged);
    }
    final pages = read(bytes, password: password, only: only);
    final out = <ScanPdfPage>[];
    for (var i = 0; i < pages.length; i++) {
      final path = '$outDir/p${i + 1}_${DateTime.now().microsecondsSinceEpoch}.jpg';
      try {
        File(path).writeAsBytesSync(pages[i].jpeg, flush: true);
      } on FileSystemException {
        throw const PdfReadException(PdfReadProblem.damaged);
      }
      out.add(ScanPdfPage(path: path, turns: pages[i].turns));
    }
    return out;
  }

  /// PDF joylash matritsasidan chorak burilish (`placement` ning teskarisi).
  /// To'g'ri burchakli bo'lmasa — null.
  static int? turnsOf(List<double> m) {
    if (m.length < 4) return null;
    final (a, b, c, d) = (m[0], m[1], m[2], m[3]);
    const e = 1e-6;
    if (b.abs() < e && c.abs() < e) {
      if (a > 0 && d > 0) return 0;
      if (a < 0 && d < 0) return 2;
      return null;
    }
    if (a.abs() < e && d.abs() < e) {
      if (b < 0 && c > 0) return 1;
      if (b > 0 && c < 0) return 3;
    }
    return null;
  }
}

/// Klassik xref jadvalli PDF (ilova yozadigani). Obyektlar `xref` dan topiladi.
class _Doc {
  _Doc(this.bytes, this.offsets, this.trailer);

  final Uint8List bytes;
  final Map<int, int> offsets;
  final String trailer;
  PdfStandardSecurity? _sec;

  static final _startXref = RegExp(r'startxref\s+(\d+)\s+%%EOF\s*$');

  static _Doc parse(Uint8List bytes) {
    if (bytes.length < 16 || latin1.decode(bytes.sublist(0, 5)) != '%PDF-') {
      throw const PdfReadException(PdfReadProblem.damaged);
    }
    final tailStart = bytes.length > 2048 ? bytes.length - 2048 : 0;
    final tail = latin1.decode(bytes.sublist(tailStart));
    final m = _startXref.firstMatch(tail);
    if (m == null) throw const PdfReadException(PdfReadProblem.foreign);
    final xref = int.parse(m.group(1)!);
    if (xref <= 0 || xref >= bytes.length) throw const PdfReadException(PdfReadProblem.damaged);
    final end = bytes.length;
    final table = latin1.decode(bytes.sublist(xref, end));
    if (!table.startsWith('xref')) throw const PdfReadException(PdfReadProblem.foreign);
    final offsets = <int, int>{};
    final lines = table.split(RegExp(r'\r\n|\n|\r'));
    var i = 1;
    var trailer = '';
    while (i < lines.length) {
      final line = lines[i].trim();
      if (line.startsWith('trailer')) {
        trailer = lines.sublist(i).join('\n');
        break;
      }
      final head = RegExp(r'^(\d+)\s+(\d+)$').firstMatch(line);
      if (head == null) throw const PdfReadException(PdfReadProblem.foreign);
      final first = int.parse(head.group(1)!);
      final count = int.parse(head.group(2)!);
      for (var k = 0; k < count; k++) {
        i++;
        if (i >= lines.length) throw const PdfReadException(PdfReadProblem.damaged);
        final e = RegExp(r'^(\d{10}) (\d{5}) ([nf])').firstMatch(lines[i].trim());
        if (e == null) throw const PdfReadException(PdfReadProblem.damaged);
        if (e.group(3) == 'n') offsets[first + k] = int.parse(e.group(1)!);
      }
      i++;
    }
    if (trailer.isEmpty) throw const PdfReadException(PdfReadProblem.foreign);
    return _Doc(bytes, offsets, trailer);
  }

  /// Obyekt lug'ati (`<< … >>`, oqim boshigacha) va oqim chegarasi.
  ({String dict, int streamStart}) object(int num) {
    final at = offsets[num];
    if (at == null || at < 0 || at >= bytes.length) throw const PdfReadException(PdfReadProblem.damaged);
    final limit = at + 4096 > bytes.length ? bytes.length : at + 4096;
    final head = latin1.decode(bytes.sublist(at, limit));
    if (!head.startsWith('$num 0 obj')) throw const PdfReadException(PdfReadProblem.damaged);
    final s = head.indexOf('stream');
    final e = head.indexOf('endobj');
    if (s >= 0 && (e < 0 || s < e)) {
      var start = at + s + 'stream'.length;
      if (start < bytes.length && bytes[start] == 0x0D) start++;
      if (start < bytes.length && bytes[start] == 0x0A) start++;
      return (dict: head.substring(0, s), streamStart: start);
    }
    return (dict: e < 0 ? head : head.substring(0, e), streamStart: -1);
  }

  Uint8List stream(int num) {
    final o = object(num);
    if (o.streamStart < 0) throw const PdfReadException(PdfReadProblem.damaged);
    final len = RegExp(r'/Length\s+(\d+)(\s+\d+\s+R)?').firstMatch(o.dict);
    if (len == null || len.group(2) != null) throw const PdfReadException(PdfReadProblem.foreign);
    final n = int.parse(len.group(1)!);
    if (o.streamStart + n > bytes.length) throw const PdfReadException(PdfReadProblem.damaged);
    final raw = Uint8List.sublistView(bytes, o.streamStart, o.streamStart + n);
    final sec = _sec;
    if (sec == null) return raw;
    final plain = sec.decrypt(num, 0, raw);
    if (plain == null) throw const PdfReadException(PdfReadProblem.damaged);
    return plain;
  }

  static int? _ref(String dict, String key) {
    final m = RegExp('/$key\\s+(\\d+)\\s+0\\s+R').firstMatch(dict);
    return m == null ? null : int.parse(m.group(1)!);
  }

  static Uint8List _hex(String s) {
    final clean = s.replaceAll(RegExp(r'\s'), '');
    final even = clean.length.isOdd ? '${clean}0' : clean;
    return Uint8List.fromList([
      for (var i = 0; i < even.length; i += 2) int.parse(even.substring(i, i + 2), radix: 16),
    ]);
  }

  /// `/Encrypt` bo'lsa — kalitni [password] bilan ochadi.
  void unlock(String password) {
    final enc = _ref(trailer, 'Encrypt');
    if (enc == null) return;
    final dict = object(enc).dict;
    if (!dict.contains('/Standard')) throw const PdfReadException(PdfReadProblem.foreign);
    int intOf(String key, int fallback) {
      final m = RegExp('/$key\\s+(-?\\d+)').firstMatch(dict);
      return m == null ? fallback : int.parse(m.group(1)!);
    }

    final o = RegExp(r'/O\s*<([0-9A-Fa-f\s]+)>').firstMatch(dict);
    final u = RegExp(r'/U\s*<([0-9A-Fa-f\s]+)>').firstMatch(dict);
    final id = RegExp(r'/ID\s*\[\s*<([0-9A-Fa-f\s]*)>').firstMatch(trailer);
    if (o == null || u == null || id == null) throw const PdfReadException(PdfReadProblem.foreign);
    final revision = intOf('R', 0);
    final version = intOf('V', 0);
    if (revision < 2 || revision > 4) throw const PdfReadException(PdfReadProblem.foreign);
    if (password.isEmpty) {
      // Bo'sh parol bilan ochiladigan fayllar ham bor (faqat egasi paroli).
      final open = _open('', dict, o, u, id, revision, version, intOf);
      if (open == null) throw const PdfReadException(PdfReadProblem.locked);
      _sec = open;
      return;
    }
    final open = _open(password, dict, o, u, id, revision, version, intOf);
    if (open == null) throw const PdfReadException(PdfReadProblem.wrongPassword);
    _sec = open;
  }

  PdfStandardSecurity? _open(
    String password,
    String dict,
    RegExpMatch o,
    RegExpMatch u,
    RegExpMatch id,
    int revision,
    int version,
    int Function(String, int) intOf,
  ) => PdfStandardSecurity.open(
    password: password,
    o: _hex(o.group(1)!),
    u: _hex(u.group(1)!),
    p: intOf('P', -4),
    id: _hex(id.group(1)!),
    revision: revision,
    keyBits: switch (version) {
      1 => 40,
      4 => 128,
      _ => intOf('Length', 128),
    },
    aes: dict.contains('/AESV2'),
    encryptMetadata: !dict.contains('/EncryptMetadata false'),
  );

  List<int> pageRefs() {
    final root = _ref(trailer, 'Root');
    if (root == null) throw const PdfReadException(PdfReadProblem.damaged);
    final pages = _ref(object(root).dict, 'Pages');
    if (pages == null) throw const PdfReadException(PdfReadProblem.damaged);
    final dict = object(pages).dict;
    final kids = RegExp(r'/Kids\s*\[([^\]]*)\]').firstMatch(dict);
    if (kids == null) throw const PdfReadException(PdfReadProblem.foreign);
    final refs = [for (final m in RegExp(r'(\d+)\s+0\s+R').allMatches(kids.group(1)!)) int.parse(m.group(1)!)];
    // Ichki `/Pages` (daraxt) — ilova yozmaydi.
    for (final r in refs) {
      if (!object(r).dict.contains('/Type /Page') || object(r).dict.contains('/Type /Pages')) {
        throw const PdfReadException(PdfReadProblem.foreign);
      }
    }
    return refs;
  }

  static final _cm = RegExp(
    r'^\s*q\s+(-?[\d.]+)\s+(-?[\d.]+)\s+(-?[\d.]+)\s+(-?[\d.]+)\s+(-?[\d.]+)\s+(-?[\d.]+)\s+cm\s+/(\w+)\s+Do\s+Q',
  );

  ({Uint8List jpeg, int turns}) scanPage(int ref) {
    final page = object(ref).dict;
    final contents = _ref(page, 'Contents');
    final xobjects = RegExp(r'/XObject\s*<<([^>]*)>>').firstMatch(page);
    if (contents == null || xobjects == null) throw const PdfReadException(PdfReadProblem.foreign);
    final content = latin1.decode(stream(contents));
    final m = _cm.firstMatch(content);
    if (m == null) throw const PdfReadException(PdfReadProblem.foreign);
    final matrix = [for (var i = 1; i <= 4; i++) double.parse(m.group(i)!)];
    final turns = ScanPdfReader.turnsOf(matrix);
    final name = m.group(7)!;
    final img = RegExp('/$name\\s+(\\d+)\\s+0\\s+R').firstMatch(xobjects.group(1)!);
    if (turns == null || img == null) throw const PdfReadException(PdfReadProblem.foreign);
    final num = int.parse(img.group(1)!);
    final dict = object(num).dict;
    if (!dict.contains('/Subtype /Image') || !dict.contains('/DCTDecode')) {
      throw const PdfReadException(PdfReadProblem.foreign);
    }
    final jpeg = Uint8List.fromList(stream(num));
    final info = JpegInfo.parse(jpeg);
    if (info == null) throw const PdfReadException(PdfReadProblem.damaged);
    // Yozuvchi EXIF yo'nalishini o'zi qo'shadi — bu yerda ayiriladi.
    return (jpeg: jpeg, turns: (turns - info.exifTurns + 4) % 4);
  }
}
