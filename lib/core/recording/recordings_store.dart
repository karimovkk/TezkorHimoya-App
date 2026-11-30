import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/recording_format.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_platform.dart';
import 'package:tezkor_himoya_app/core/recording/wav_writer.dart';

/// Yozilayotgan yozuv: ovoz fayli va yon fayl (`status: recording`).
class RecordingDraft {
  const RecordingDraft({required this.userId, required this.recording, required this.audio, required this.sidecar});

  final String userId;
  final MeetingRecording recording;
  final File audio;
  final File sidecar;

  String get id => recording.id;
}

/// Uchrashuv yozuvlari telefonda — har hisobning o'z papkasida:
/// `<ildiz>/recordings/<sha256(userId) ning birinchi 16 belgisi>/` ichida
/// `<id>.wav` va `<id>.json` (yon fayl, [MeetingRecording]). Ildiz —
/// [recordingsRootDirectory].
///
/// - Hech narsa internetga yuklanmaydi va zaxiraga kirmaydi: Android'da ildiz
///   `no_backup` papkasi (Google zaxirasi va telefondan telefonga ko'chirish
///   uni olmaydi — manifestsiz); iOS'da papka iCloud zaxirasidan chiqariladi
///   ([RecordingsPlatform.excludeFromBackup]) — native qism javob bermasa
///   (ko'prik hali ulanmagan), keyingi murojaatda yana uriniladi.
/// - Yon fayl atomar yoziladi (`.tmp`, keyin nomini almashtirish).
/// - [list] ilova yozuv paytida yopilib qolgan yozuvlarni tiklaydi
///   (`recovered`), 1 soniyadan qisqasini va yarim qolgan fayllarni tozalaydi.
/// - Boshqa hisobning papkasiga tegmaydi; hisobdan chiqilganda yozuvlar
///   o'chmaydi, lekin boshqa hisob ularni ko'rmaydi.
/// - Yo'llar, nomlar va mazmun log qilinmaydi.
class RecordingsStore {
  RecordingsStore({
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

  /// Papka zaxiradan chiqarildi (native qism `true` qaytardi).
  bool _excluded = false;
  Future<void>? _excluding;

  /// Bundan qisqa yozuv saqlanmaydi (bayt).
  static final minBytes = RecordingFormat.minLength.inMilliseconds * RecordingFormat.bytesPerMs;

  /// Yozuv identifikatori: `yyyyMMdd-HHmmss-<4 hex>` (UTC).
  static final idPattern = RegExp(r'^\d{8}-\d{6}-[0-9a-f]{4}$');

  /// Hisob papkasining nomi (foydalanuvchi id'si ochiq yozilmaydi).
  static String folderKey(String userId) => sha256.convert(utf8.encode(userId)).toString().substring(0, 16);

  Future<Directory> _base() async {
    final root = await _rootDir();
    final dir = Directory('${root.path}/recordings');
    if (!await dir.exists()) await dir.create(recursive: true);
    if (!_excluded && _excluding == null) {
      // Faqat muvaffaqiyatda belgilanadi: ko'prik yo'q yoki xato — keyingi
      // yozuvda (yoki ro'yxat ochilganda) yana uriniladi.
      _excluding = _platform
          .excludeFromBackup(dir.path)
          .then((ok) => _excluded = ok, onError: (Object _) => false)
          .whenComplete(() => _excluding = null);
      unawaited(_excluding);
    }
    return dir;
  }

  /// Hisob papkasi (yo'q bo'lsa yaratiladi).
  Future<Directory> folderFor(String userId) async {
    if (userId.isEmpty) throw ArgumentError.value(userId, 'userId');
    final base = await _base();
    final dir = Directory('${base.path}/${folderKey(userId)}');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Yangi yozuv: yon fayl `recording` holatida (ovoz faylini yozuvchi ochadi).
  Future<RecordingDraft> create({
    required String userId,
    String title = '',
    String? roomId,
    String? callId,
    RecorderRole role = RecorderRole.seller,
    List<String> consentBy = const [],
    List<String> notified = const [],
    List<String> consentIds = const [],
    List<String> notifiedIds = const [],
  }) async {
    final dir = await folderFor(userId);
    final now = _now().toUtc();
    var id = _newId(now);
    for (var i = 0; i < 8 && await File('${dir.path}/$id.json').exists(); i++) {
      id = _newId(now);
    }
    final rec = MeetingRecording(
      id: id,
      fileName: '$id.${RecordingFormat.extension}',
      createdAt: now,
      title: title.trim(),
      status: RecordingStatus.recording,
      roomId: roomId,
      callId: callId,
      consentBy: consentBy,
      notified: notified,
      consentIds: consentIds,
      notifiedIds: notifiedIds,
      role: role,
    );
    final sidecar = File('${dir.path}/$id.json');
    await _writeSidecar(sidecar, rec);
    return RecordingDraft(userId: userId, recording: rec, audio: File('${dir.path}/${rec.fileName}'), sidecar: sidecar);
  }

  /// Yozuv tugadi: `ready`, davomiylik va hajm bilan.
  Future<MeetingRecording> finalize(
    RecordingDraft draft, {
    required int dataBytes,
    List<String>? consentBy,
    List<String>? notified,
    List<String>? consentIds,
    List<String>? notifiedIds,
  }) async {
    final size = await _lengthOf(draft.audio) ?? RecordingFormat.headerBytes + dataBytes;
    final rec = draft.recording.copyWith(
      status: RecordingStatus.ready,
      durationMs: RecordingFormat.msForBytes(dataBytes),
      sizeBytes: size,
      consentBy: consentBy,
      notified: notified,
      consentIds: consentIds,
      notifiedIds: notifiedIds,
    );
    await _writeSidecar(draft.sidecar, rec);
    return rec;
  }

  /// Yozuv saqlanmaydi: ikkala fayl o'chiriladi.
  Future<void> discard(RecordingDraft draft) async {
    await _delete(draft.audio);
    await _delete(draft.sidecar);
  }

  /// Hisob yozuvlari, eng yangisi birinchi. [activeId] — hozir yozilayotgani
  /// (ro'yxatga kirmaydi va tiklanmaydi).
  Future<List<MeetingRecording>> list(String userId, {String? activeId}) async {
    if (userId.isEmpty) return const [];
    final dir = await folderFor(userId);
    final sidecars = <String, File>{};
    final audios = <String, File>{};
    await for (final e in dir.list(followLinks: false)) {
      if (e is! File) continue;
      final name = e.uri.pathSegments.last;
      if (name.endsWith('.tmp')) {
        await _delete(e);
      } else if (name.endsWith('.json')) {
        sidecars[name.substring(0, name.length - 5)] = e;
      } else if (name.endsWith('.${RecordingFormat.extension}')) {
        audios[name.substring(0, name.length - RecordingFormat.extension.length - 1)] = e;
      }
    }
    final out = <MeetingRecording>[];
    for (final entry in sidecars.entries) {
      final id = entry.key;
      if (id == activeId) {
        audios.remove(id);
        continue;
      }
      final audio = audios.remove(id);
      if (audio == null) {
        // Ovozi yo'q yon fayl — keraksiz.
        await _delete(entry.value);
        continue;
      }
      var rec = await _readSidecar(entry.value);
      if (rec == null || rec.id != id) {
        // Buzilgan yon fayl: ovoz egasiz fayl sifatida tiklanadi.
        await _delete(entry.value);
        audios[id] = audio;
        continue;
      }
      if (rec.status == RecordingStatus.recording) {
        final data = await WavWriter.repair(audio);
        if (data == null || data < minBytes) {
          await _delete(audio);
          await _delete(entry.value);
          continue;
        }
        rec = rec.copyWith(
          status: RecordingStatus.recovered,
          durationMs: RecordingFormat.msForBytes(data),
          sizeBytes: RecordingFormat.headerBytes + data,
        );
        await _writeSidecar(entry.value, rec);
      } else if (rec.sizeBytes <= 0) {
        rec = rec.copyWith(sizeBytes: await _lengthOf(audio) ?? 0);
      }
      out.add(rec);
    }
    // Yon faylsiz ovoz (yon fayl yozilmay qolgan) — nomsiz, tiklangan.
    for (final entry in audios.entries) {
      final id = entry.key;
      if (id == activeId || !idPattern.hasMatch(id)) continue;
      final data = await WavWriter.repair(entry.value);
      if (data == null || data < minBytes) {
        await _delete(entry.value);
        continue;
      }
      DateTime created;
      try {
        created = _dateOfId(id) ?? (await entry.value.lastModified()).toUtc();
      } catch (_) {
        created = _now().toUtc();
      }
      final rec = MeetingRecording(
        id: id,
        fileName: '$id.${RecordingFormat.extension}',
        createdAt: created,
        durationMs: RecordingFormat.msForBytes(data),
        sizeBytes: RecordingFormat.headerBytes + data,
        status: RecordingStatus.recovered,
      );
      await _writeSidecar(File('${dir.path}/$id.json'), rec);
      out.add(rec);
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  /// Yozuvning ovoz fayli (yo'q yoki id noto'g'ri bo'lsa — null).
  Future<File?> audioOf(String userId, String id) async {
    if (userId.isEmpty || !_safeId(id)) return null;
    final dir = await folderFor(userId);
    final f = File('${dir.path}/$id.${RecordingFormat.extension}');
    return await f.exists() ? f : null;
  }

  /// Yozuvni o'chiradi (ikkala fayl).
  Future<void> delete(String userId, String id) async {
    if (userId.isEmpty || !_safeId(id)) throw ArgumentError.value(id, 'id');
    final dir = await folderFor(userId);
    await _delete(File('${dir.path}/$id.${RecordingFormat.extension}'), strict: true);
    await _delete(File('${dir.path}/$id.json'), strict: true);
  }

  /// Hisob yozuvlarining jami hajmi (bayt).
  Future<int> totalBytes(String userId) async {
    if (userId.isEmpty) return 0;
    final dir = await folderFor(userId);
    var total = 0;
    await for (final e in dir.list(followLinks: false)) {
      if (e is File && e.path.endsWith('.${RecordingFormat.extension}')) total += await _lengthOf(e) ?? 0;
    }
    return total;
  }

  static bool _safeId(String id) => RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(id);

  String _newId(DateTime utc) {
    String two(int v) => v.toString().padLeft(2, '0');
    final hex = _random.nextInt(0x10000).toRadixString(16).padLeft(4, '0');
    return '${utc.year.toString().padLeft(4, '0')}${two(utc.month)}${two(utc.day)}-'
        '${two(utc.hour)}${two(utc.minute)}${two(utc.second)}-$hex';
  }

  static DateTime? _dateOfId(String id) {
    final m = RegExp(r'^(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})(\d{2})-').firstMatch(id);
    if (m == null) return null;
    int g(int i) => int.parse(m.group(i)!);
    return DateTime.utc(g(1), g(2), g(3), g(4), g(5), g(6));
  }

  static Future<void> _writeSidecar(File file, MeetingRecording rec) async {
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(rec.toJson()), flush: true);
    await tmp.rename(file.path);
  }

  static Future<MeetingRecording?> _readSidecar(File file) async {
    try {
      final j = jsonDecode(await file.readAsString());
      if (j is! Map) return null;
      final rec = MeetingRecording.fromJson(dict(j));
      return rec.id.isEmpty ? null : rec;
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

/// Yozuvlar ildizi: iOS — Application Support (papka iCloud zaxirasidan
/// chiqariladi); Android — ilova ma'lumotlari ichidagi `no_backup`
/// (`Context.getNoBackupFilesDir()` bilan bir xil joy: `files` ning yonida) —
/// Auto Backup va telefondan telefonga ko'chirish uni hech qachon olmaydi,
/// manifest qoidasi kerak emas.
Future<Directory> recordingsRootDirectory({bool? android, Future<Directory> Function()? support}) async {
  final base = await (support ?? getApplicationSupportDirectory)();
  if (!(android ?? Platform.isAndroid)) return base;
  return Directory('${base.parent.path}/no_backup');
}

final recordingsStoreProvider = Provider<RecordingsStore>(
  (ref) => RecordingsStore(root: recordingsRootDirectory, platform: ref.read(recordingsPlatformProvider)),
);
