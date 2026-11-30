import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_error.dart';

/// DOCX paketi (ZIP): qismlar va ularning bog'lanishlari (`_rels/*.rels`).
/// Faqat kerakli XML qismlar o'qiladi; hajmi chegaralangan (ZIP "bomba"siga qarshi).
class DocxPackage {
  DocxPackage._(this._archive);

  /// [bytes] — ZIP. Eski `.doc` yoki parol bilan shifrlangan Word (OLE fayl) —
  /// [DocFileProblem.unsupported] / [DocFileProblem.encrypted]; ZIP emas yoki
  /// buzilgan — [DocFileProblem.damaged].
  factory DocxPackage.decode(Uint8List bytes) {
    if (_isOle(bytes)) {
      // Shifrlangan OOXML OLE konteyner ichida "EncryptionInfo" oqimi bilan keladi.
      throw DocFileException(
        _hasUtf16(bytes, 'EncryptionInfo') ? DocFileProblem.encrypted : DocFileProblem.unsupported,
      );
    }
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on ArchivePasswordException {
      throw DocFileException(DocFileProblem.encrypted);
    } catch (_) {
      throw DocFileException(DocFileProblem.damaged);
    }
    if (archive.isEmpty) throw DocFileException(DocFileProblem.damaged);
    return DocxPackage._(archive);
  }

  /// Asosiy hujjat qismidan boshqa XML qismning eng katta hajmi.
  static const maxPartBytes = 4 * 1024 * 1024;

  /// Asosiy hujjat (`word/document.xml`) eng katta hajmi: XML butunligicha
  /// xotirada daraxt bo'lib o'qiladi (1 MB XML ≈ 50–90 MB xotira) — telefonda
  /// ilova yopilib qolmasin. ~400 betli matnli hujjat shunga sig'adi.
  static const maxDocumentBytes = 8 * 1024 * 1024;

  final Archive _archive;

  /// Asosiy hujjat qismi (`_rels/.rels` dagi `officeDocument`; bo'lmasa `word/document.xml`).
  late final String mainPath = () {
    final target = _targets('_rels/.rels', '', 'officeDocument').firstOrNull;
    if (target != null && _find(target) != null) return target;
    return 'word/document.xml';
  }();

  /// [path] qismi XML ildizi; yo'q — null; buzilgan yoki juda katta — [DocFileException].
  ///
  /// Hajm o'qishdan OLDIN tekshiriladi: ZIP e'lon qilgan ochilgan hajm
  /// (`ArchiveFile.size`) kutubxonaning o'zida ham chegara — undan ortig'i
  /// ochilmaydi. Hajm noma'lum yoki manfiy bo'lsa (zip64'da `0xFFFF…` —
  /// −1, kutubxona bunda chegarasiz ochardi: "ZIP bombasi") — fayl o'qilmaydi.
  XmlElement? part(String path, {int maxBytes = maxPartBytes}) {
    final file = _find(path);
    if (file == null || !file.isFile) return null;
    if (file.size < 0 || file.size > maxBytes) throw DocFileException(DocFileProblem.tooLarge);
    if (file.size == 0) return null;
    final Uint8List? bytes;
    try {
      bytes = file.readBytes();
    } on ArchivePasswordException {
      throw DocFileException(DocFileProblem.encrypted);
    } catch (_) {
      throw DocFileException(DocFileProblem.damaged);
    }
    if (bytes == null || bytes.isEmpty) return null;
    if (bytes.length > maxBytes) throw DocFileException(DocFileProblem.tooLarge);
    try {
      return XmlDocument.parse(_text(bytes)).rootElement;
    } catch (_) {
      throw DocFileException(DocFileProblem.damaged);
    }
  }

  /// [from] qismiga bog'langan, turi `…/<type>` bo'lgan qism (`styles`, `numbering`, `settings`).
  XmlElement? related(String from, String type) {
    final slash = from.lastIndexOf('/');
    final dir = slash < 0 ? '' : from.substring(0, slash);
    final name = slash < 0 ? from : from.substring(slash + 1);
    final rels = dir.isEmpty ? '_rels/$name.rels' : '$dir/_rels/$name.rels';
    final target = _targets(rels, dir, type).firstOrNull ?? (dir.isEmpty ? '$type.xml' : '$dir/$type.xml');
    try {
      return part(target);
    } on DocFileException {
      // Yordamchi qism (uslublar, ro'yxatlar) o'qilmasa ham hujjat ochiladi.
      return null;
    }
  }

  ArchiveFile? _find(String path) => _archive.find(path) ?? _archive.find('/$path');

  /// [rels] faylidagi turi [type] bilan tugaydigan ichki bog'lanishlar manzili ([dir] ga nisbatan).
  List<String> _targets(String rels, String dir, String type) {
    final XmlElement? root;
    try {
      root = part(rels);
    } on DocFileException {
      return const [];
    }
    if (root == null) return const [];
    final out = <String>[];
    for (final r in root.childElements) {
      if (r.name.local != 'Relationship') continue;
      if ((r.getAttribute('TargetMode') ?? '').toLowerCase() == 'external') continue;
      final t = r.getAttribute('Type') ?? '';
      final target = r.getAttribute('Target');
      if (target == null || !t.endsWith('/$type')) continue;
      out.add(_resolve(dir, target));
    }
    return out;
  }

  /// Nisbiy manzil ([dir] ga nisbatan, `..` bilan) yoki mutlaq (`/word/…`).
  static String _resolve(String dir, String target) {
    final parts = target.startsWith('/') ? <String>[] : [...dir.split('/').where((s) => s.isNotEmpty)];
    for (final s in target.split('/')) {
      if (s.isEmpty || s == '.') continue;
      if (s == '..') {
        if (parts.isNotEmpty) parts.removeLast();
      } else {
        parts.add(s);
      }
    }
    return parts.join('/');
  }

  /// XML matni: UTF-8 (BOM bilan ham) yoki UTF-16 (BOM bo'yicha).
  static String _text(Uint8List b) {
    if (b.length >= 2 && b[0] == 0xFF && b[1] == 0xFE) return _utf16(b, 2, littleEndian: true);
    if (b.length >= 2 && b[0] == 0xFE && b[1] == 0xFF) return _utf16(b, 2, littleEndian: false);
    final start = b.length >= 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF ? 3 : 0;
    return utf8.decode(Uint8List.sublistView(b, start), allowMalformed: true);
  }

  static String _utf16(Uint8List b, int start, {required bool littleEndian}) {
    final units = <int>[];
    for (var i = start; i + 1 < b.length; i += 2) {
      units.add(littleEndian ? b[i] | (b[i + 1] << 8) : (b[i] << 8) | b[i + 1]);
    }
    return String.fromCharCodes(units);
  }

  static bool _isOle(Uint8List b) {
    const magic = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
    if (b.length < magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (b[i] != magic[i]) return false;
    }
    return true;
  }

  /// OLE katalogidagi oqim nomi (UTF-16LE).
  static bool _hasUtf16(Uint8List b, String text) {
    final needle = <int>[
      for (final c in text.codeUnits) ...[c & 0xFF, c >> 8],
    ];
    final end = b.length - needle.length;
    outer:
    for (var i = 0; i <= end; i++) {
      for (var j = 0; j < needle.length; j++) {
        if (b[i + j] != needle[j]) continue outer;
      }
      return true;
    }
    return false;
  }
}
