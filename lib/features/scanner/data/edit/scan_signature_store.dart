import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/recording/recordings_platform.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart' show recordingsRootDirectory;
import 'package:tezkor_himoya_app/core/scanner/scans_store.dart' show FileScansStore;

/// Saqlangan imzo: shaffof fonli PNG va uning o'lchami (piksel).
class SavedSignature {
  const SavedSignature({
    required this.id,
    required this.path,
    required this.width,
    required this.height,
    required this.createdAt,
  });

  final String id;
  final String path;
  final int width;
  final int height;
  final DateTime createdAt;

  /// Bo'yi / eni (noma'lum bo'lsa — odatdagi imzo nisbati).
  double get aspect => width <= 0 || height <= 0 ? 0.36 : height / width;

  @override
  bool operator ==(Object other) => other is SavedSignature && other.id == id && other.path == path;

  @override
  int get hashCode => Object.hash(id, path);
}

/// Saqlangan imzolar — testlarda xotiradagi soxtasi bilan almashtiriladi.
abstract class ScanSignatureStore {
  /// Ko'pi bilan shuncha imzo saqlanadi (yangisi qo'shilsa — eng eskisi o'chadi).
  static const max = 5;

  /// Hisob imzolari, eng yangisi birinchi.
  Future<List<SavedSignature>> list(String userId);

  /// PNG'ni saqlaydi; [max] dan oshsa eng eskisi o'chiriladi ([replaced]).
  Future<({SavedSignature saved, bool replaced})> add(String userId, Uint8List png);

  Future<void> delete(String userId, String id);
}

/// Imzolar faqat shu telefonda, har hisobning o'z papkasida (skanerlar kabi):
/// `<ildiz>/signatures/<sha256(userId) ning 16 belgisi>/<id>.png`.
///
/// - Hech qayerga yuborilmaydi va zaxiraga kirmaydi: ildiz —
///   [recordingsRootDirectory] (Android — `no_backup`; iOS — papka iCloud
///   zaxirasidan chiqariladi).
/// - Fayl avval `.part` ga yoziladi, keyin nomlanadi (yarim fayl qolmaydi).
/// - Yo'llar va mazmun log qilinmaydi.
class FileScanSignatureStore implements ScanSignatureStore {
  FileScanSignatureStore({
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

  static final _idPattern = RegExp(r'^(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})(\d{2})(\d{3})-[0-9a-f]{4}$');

  Future<Directory> _folder(String userId) async {
    if (userId.isEmpty) throw ArgumentError.value(userId, 'userId');
    final root = await _rootDir();
    final base = Directory('${root.path}/signatures');
    if (!await base.exists()) await base.create(recursive: true);
    if (!_excluded) {
      try {
        _excluded = await _platform.excludeFromBackup(base.path);
      } catch (_) {}
    }
    final dir = Directory('${base.path}/${FileScansStore.folderKey(userId)}');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<List<SavedSignature>> list(String userId) async {
    if (userId.isEmpty) return const [];
    final dir = await _folder(userId);
    final out = <SavedSignature>[];
    await for (final e in dir.list(followLinks: false)) {
      if (e is! File) continue;
      final name = e.uri.pathSegments.last;
      if (name.endsWith('.part')) {
        await _delete(e);
        continue;
      }
      if (!name.endsWith('.png')) continue;
      final id = name.substring(0, name.length - 4);
      final created = _dateOf(id);
      if (created == null) continue;
      final size = await _pngSize(e);
      if (size == null) {
        await _delete(e);
        continue;
      }
      out.add(SavedSignature(id: id, path: e.path, width: size.$1, height: size.$2, createdAt: created));
    }
    out.sort((a, b) => b.id.compareTo(a.id));
    return out;
  }

  @override
  Future<({SavedSignature saved, bool replaced})> add(String userId, Uint8List png) async {
    final size = pngSize(png);
    if (size == null) throw ArgumentError('not a PNG');
    final dir = await _folder(userId);
    final now = _now().toUtc();
    var id = _newId(now);
    for (var i = 0; i < 8 && await File('${dir.path}/$id.png').exists(); i++) {
      id = _newId(now);
    }
    final file = File('${dir.path}/$id.png');
    final part = File('${file.path}.part');
    try {
      await part.writeAsBytes(png, flush: true);
      await part.rename(file.path);
    } catch (_) {
      await _delete(part);
      rethrow;
    }
    final saved = SavedSignature(id: id, path: file.path, width: size.$1, height: size.$2, createdAt: now);
    // Chegaradan oshganlari (eng eskilari) o'chiriladi.
    final all = await list(userId);
    var replaced = false;
    for (final old in all.skip(ScanSignatureStore.max)) {
      if (old.id == id) continue;
      await _delete(File(old.path));
      replaced = true;
    }
    return (saved: saved, replaced: replaced);
  }

  @override
  Future<void> delete(String userId, String id) async {
    if (_dateOf(id) == null) throw ArgumentError.value(id, 'id');
    final dir = await _folder(userId);
    await _delete(File('${dir.path}/$id.png'));
  }

  String _newId(DateTime utc) {
    String two(int v) => v.toString().padLeft(2, '0');
    final hex = _random.nextInt(0x10000).toRadixString(16).padLeft(4, '0');
    return '${utc.year.toString().padLeft(4, '0')}${two(utc.month)}${two(utc.day)}-'
        '${two(utc.hour)}${two(utc.minute)}${two(utc.second)}${utc.millisecond.toString().padLeft(3, '0')}-$hex';
  }

  static DateTime? _dateOf(String id) {
    final m = _idPattern.firstMatch(id);
    if (m == null) return null;
    int g(int i) => int.parse(m.group(i)!);
    return DateTime.utc(g(1), g(2), g(3), g(4), g(5), g(6), g(7));
  }

  static Future<(int, int)?> _pngSize(File f) async {
    try {
      final raf = await f.open();
      try {
        return pngSize(await raf.read(24));
      } finally {
        await raf.close();
      }
    } catch (_) {
      return null;
    }
  }

  /// PNG sarlavhasidan eni va bo'yi (IHDR); PNG bo'lmasa — null.
  static (int, int)? pngSize(List<int> head) {
    const sig = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    if (head.length < 24) return null;
    for (var i = 0; i < 8; i++) {
      if (head[i] != sig[i]) return null;
    }
    int be(int o) => (head[o] << 24) | (head[o + 1] << 16) | (head[o + 2] << 8) | head[o + 3];
    final w = be(16), h = be(20);
    if (w <= 0 || h <= 0) return null;
    return (w, h);
  }

  static Future<void> _delete(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}

final scanSignatureStoreProvider = Provider<ScanSignatureStore>(
  (ref) => FileScanSignatureStore(root: recordingsRootDirectory, platform: ref.read(recordingsPlatformProvider)),
);
