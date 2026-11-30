import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_platform.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart' show recordingsRootDirectory;
import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';

/// "Skanerlarim" ombori — testlarda xotiradagi soxtasi bilan almashtiriladi.
abstract class ScansStore {
  /// Hisob skanerlari, eng yangisi birinchi.
  Future<List<SavedScan>> list(String userId);

  /// Yangi skan: [writePdf] PDF'ni berilgan yo'lga yozib, hajmini qaytaradi
  /// (fon isolate'da); [thumbnail] — birinchi sahifa eskizi (PNG, ixtiyoriy).
  Future<SavedScan> create(
    String userId, {
    required String name,
    required int pages,
    required Future<int> Function(String path) writePdf,
    Uint8List? thumbnail,
  });

  Future<SavedScan> rename(String userId, String id, String name);

  Future<void> delete(String userId, String id);

  /// PDF fayli (yo'q yoki id noto'g'ri — null).
  Future<File?> pdfOf(String userId, String id);
}

/// Skanerlar telefonda — har hisobning o'z papkasida (uchrashuv yozuvlari
/// kabi, `RecordingsStore`): `<ildiz>/scans/<sha256(userId) ning 16 belgisi>/`
/// ichida `<id>.pdf`, `<id>.json` (yon fayl, [SavedScan]) va `<id>.png` (eskiz).
///
/// - Hech narsa internetga yuklanmaydi va zaxiraga kirmaydi: ildiz —
///   [recordingsRootDirectory] (Android — `no_backup`; iOS — Application
///   Support, papka iCloud zaxirasidan chiqariladi — [RecordingsPlatform]).
/// - PDF avval `<id>.pdf.part` ga yoziladi, yon fayl atomar (`.tmp` → nom):
///   ilova yozish paytida yopilsa yarim fayl qolmaydi — [list] ularni tozalaydi.
/// - Boshqa hisobning papkasiga tegmaydi; hisobdan chiqilganda skanerlar
///   o'chmaydi, lekin boshqa hisob ularni ko'rmaydi.
/// - Yo'llar, nomlar va mazmun log qilinmaydi.
class FileScansStore implements ScansStore {
  FileScansStore({
    required Future<Directory> Function() root,
    RecordingsPlatform? platform,
    DateTime Function()? now,
    math.Random? random,
  }) : _rootDir = root,
       _platform = platform ?? RecordingsPlatform(enabled: false),
       _now = now ?? DateTime.now,
       _random = random ?? math.Random.secure();

  final Future<Directory> Function() _rootDir;
  final RecordingsPlatform _platform;
  final DateTime Function() _now;
  final math.Random _random;
  bool _excluded = false;
  Future<void>? _excluding;

  /// Skan identifikatori: `yyyyMMdd-HHmmss-<4 hex>` (UTC).
  static final idPattern = RegExp(r'^\d{8}-\d{6}-[0-9a-f]{4}$');

  /// Hisob papkasining nomi (foydalanuvchi id'si ochiq yozilmaydi).
  static String folderKey(String userId) => sha256.convert(utf8.encode(userId)).toString().substring(0, 16);

  Future<Directory> _base() async {
    final root = await _rootDir();
    final dir = Directory('${root.path}/scans');
    if (!await dir.exists()) await dir.create(recursive: true);
    if (!_excluded && _excluding == null) {
      _excluding = _platform
          .excludeFromBackup(dir.path)
          .then((ok) => _excluded = ok, onError: (Object _) => false)
          .whenComplete(() => _excluding = null);
      unawaited(_excluding);
    }
    return dir;
  }

  Future<Directory> _folder(String userId) async {
    if (userId.isEmpty) throw ArgumentError.value(userId, 'userId');
    final base = await _base();
    final dir = Directory('${base.path}/${folderKey(userId)}');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<List<SavedScan>> list(String userId) async {
    if (userId.isEmpty) return const [];
    final dir = await _folder(userId);
    final sidecars = <String, File>{};
    final pdfs = <String>{};
    final thumbs = <String, File>{};
    await for (final e in dir.list(followLinks: false)) {
      if (e is! File) continue;
      final name = e.uri.pathSegments.last;
      if (name.endsWith('.tmp') || name.endsWith('.part')) {
        await _delete(e);
      } else if (name.endsWith('.json')) {
        sidecars[name.substring(0, name.length - 5)] = e;
      } else if (name.endsWith('.pdf')) {
        pdfs.add(name.substring(0, name.length - 4));
      } else if (name.endsWith('.png')) {
        thumbs[name.substring(0, name.length - 4)] = e;
      }
    }
    final out = <SavedScan>[];
    for (final entry in sidecars.entries) {
      final id = entry.key;
      if (!pdfs.contains(id)) {
        // PDF'siz yon fayl — keraksiz.
        await _delete(entry.value);
        continue;
      }
      final scan = await _read(entry.value);
      if (scan == null || scan.id != id) {
        // Buzilgan yon fayl: PDF quyida egasiz fayl sifatida tiklanadi.
        await _delete(entry.value);
        continue;
      }
      pdfs.remove(id);
      final thumb = thumbs.remove(id);
      final size = await _lengthOf(File('${dir.path}/$id.pdf'));
      out.add(scan.copyWith(bytes: size ?? scan.bytes, thumbPath: thumb?.path));
    }
    // Yon faylsiz PDF (ilova PDF yozilgach, yon fayldan oldin yopilgan): to'liq
    // yozilgan fayl — nomsiz tiklanadi (sahifalar soni PDF'ning o'zidan).
    for (final id in pdfs) {
      final pdf = File('${dir.path}/$id.pdf');
      final created = _dateOfId(id);
      final pages = await _pageCountOf(pdf);
      if (created == null || pages == null) {
        await _delete(pdf);
        continue;
      }
      final scan = SavedScan(id: id, name: '', pages: pages, bytes: await _lengthOf(pdf) ?? 0, createdAt: created);
      try {
        await _writeSidecar(File('${dir.path}/$id.json'), scan);
      } catch (_) {}
      out.add(scan.copyWith(thumbPath: thumbs.remove(id)?.path));
    }
    // Egasiz eskizlar.
    for (final t in thumbs.values) {
      await _delete(t);
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  @override
  Future<SavedScan> create(
    String userId, {
    required String name,
    required int pages,
    required Future<int> Function(String path) writePdf,
    Uint8List? thumbnail,
  }) async {
    final dir = await _folder(userId);
    final now = _now().toUtc();
    var id = _newId(now);
    for (var i = 0; i < 8 && await File('${dir.path}/$id.json').exists(); i++) {
      id = _newId(now);
    }
    final pdf = File('${dir.path}/$id.pdf');
    final File? thumb = thumbnail == null ? null : File('${dir.path}/$id.png');
    try {
      final bytes = await writePdf(pdf.path);
      if (thumb != null) await thumb.writeAsBytes(thumbnail!, flush: true);
      final scan = SavedScan(id: id, name: name.trim(), pages: pages, bytes: bytes, createdAt: now);
      await _writeSidecar(File('${dir.path}/$id.json'), scan);
      return scan.copyWith(thumbPath: thumb?.path);
    } catch (_) {
      await _delete(pdf);
      await _delete(File('${pdf.path}.part'));
      if (thumb != null) await _delete(thumb);
      rethrow;
    }
  }

  @override
  Future<SavedScan> rename(String userId, String id, String name) async {
    if (!_safeId(id)) throw ArgumentError.value(id, 'id');
    final dir = await _folder(userId);
    final sidecar = File('${dir.path}/$id.json');
    final scan = await _read(sidecar);
    if (scan == null) throw const FileSystemException('scan');
    final next = scan.copyWith(name: name.trim());
    await _writeSidecar(sidecar, next);
    final thumb = File('${dir.path}/$id.png');
    final size = await _lengthOf(File('${dir.path}/$id.pdf'));
    return next.copyWith(bytes: size ?? next.bytes, thumbPath: await thumb.exists() ? thumb.path : null);
  }

  @override
  Future<void> delete(String userId, String id) async {
    if (!_safeId(id)) throw ArgumentError.value(id, 'id');
    final dir = await _folder(userId);
    await _delete(File('${dir.path}/$id.pdf'), strict: true);
    await _delete(File('${dir.path}/$id.json'), strict: true);
    await _delete(File('${dir.path}/$id.png'));
  }

  @override
  Future<File?> pdfOf(String userId, String id) async {
    if (userId.isEmpty || !_safeId(id)) return null;
    final dir = await _folder(userId);
    final f = File('${dir.path}/$id.pdf');
    return await f.exists() ? f : null;
  }

  static bool _safeId(String id) => RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(id);

  static DateTime? _dateOfId(String id) {
    final m = RegExp(r'^(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})(\d{2})-[0-9a-f]{4}$').firstMatch(id);
    if (m == null) return null;
    int g(int i) => int.parse(m.group(i)!);
    return DateTime.utc(g(1), g(2), g(3), g(4), g(5), g(6));
  }

  /// Ilova yozgan PDF'ning sahifalari (`/Type /Pages /Count N` — fayl boshida); topilmasa — null.
  static Future<int?> _pageCountOf(File pdf) async {
    try {
      final raf = await pdf.open();
      try {
        final head = await raf.read(4096);
        final text = latin1.decode(head, allowInvalid: true);
        if (!text.startsWith('%PDF-')) return null;
        final m = RegExp(r'/Type /Pages /Count (\d+)').firstMatch(text);
        final n = m == null ? null : int.tryParse(m.group(1)!);
        return n != null && n > 0 ? n : null;
      } finally {
        await raf.close();
      }
    } catch (_) {
      return null;
    }
  }

  String _newId(DateTime utc) {
    String two(int v) => v.toString().padLeft(2, '0');
    final hex = _random.nextInt(0x10000).toRadixString(16).padLeft(4, '0');
    return '${utc.year.toString().padLeft(4, '0')}${two(utc.month)}${two(utc.day)}-'
        '${two(utc.hour)}${two(utc.minute)}${two(utc.second)}-$hex';
  }

  static Future<void> _writeSidecar(File file, SavedScan scan) async {
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(scan.toJson()), flush: true);
    await tmp.rename(file.path);
  }

  static Future<SavedScan?> _read(File file) async {
    try {
      final j = jsonDecode(await file.readAsString());
      if (j is! Map) return null;
      return SavedScan.fromJson(dict(j));
    } catch (_) {
      return null;
    }
  }

  static Future<int?> _lengthOf(File f) async {
    try {
      return await f.length();
    } catch (_) {
      return null;
    }
  }

  static Future<void> _delete(File f, {bool strict = false}) async {
    try {
      if (await f.exists()) await f.delete();
    } catch (_) {
      if (strict) rethrow;
    }
  }
}

final scansStoreProvider = Provider<ScansStore>(
  (ref) => FileScansStore(root: recordingsRootDirectory, platform: ref.read(recordingsPlatformProvider)),
);
