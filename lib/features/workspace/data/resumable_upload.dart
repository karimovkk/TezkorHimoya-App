import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart' show sha256;
import 'package:dio/dio.dart' show CancelToken;

import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/workspace/data/workspace_api.dart';

/// Backendda bo'laklab yuklash yo'q (`POST /workspace/uploads` 404/405) — oddiy yuklash ishlatiladi.
class ResumableUnsupported implements Exception {
  const ResumableUnsupported();
}

/// Tugallanmagan yuklash sessiyalari ombori: kalit → `upload_id` (muddati bilan). Telefonda saqlanadi —
/// ilova yopilib, o'sha fayl qayta tanlansa ham davom etadi.
abstract class ResumableUploadStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? uploadId, {DateTime? expiresAt});
}

/// Xotiradagi ombor (testlar; telefon ombori o'qilmasa).
class MemoryResumableUploadStore implements ResumableUploadStore {
  final _map = <String, String>{};

  @override
  Future<String?> read(String key) async => _map[key];

  @override
  Future<void> write(String key, String? uploadId, {DateTime? expiresAt}) async {
    if (uploadId == null) {
      _map.remove(key);
    } else {
      _map[key] = uploadId;
    }
  }
}

/// JSON satrda saqlanadigan ombor (`Prefs.resumableUploads`); muddati o'tganlari o'qishda tashlanadi.
class JsonResumableUploadStore implements ResumableUploadStore {
  JsonResumableUploadStore(this._load, this._save, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final String? Function() _load;
  final Future<void> Function(String? json) _save;
  final DateTime Function() _now;

  Map<String, dynamic> _all() {
    try {
      final raw = _load();
      if (raw == null || raw.isEmpty) return {};
      final now = _now().millisecondsSinceEpoch;
      return {
        for (final e in dict(jsonDecode(raw)).entries)
          if (intOf(dict(e.value)['exp']) > now && str(dict(e.value)['id']).isNotEmpty) e.key: e.value,
      };
    } catch (_) {
      return {};
    }
  }

  @override
  Future<String?> read(String key) async {
    final v = _all()[key];
    return v == null ? null : str(dict(v)['id']);
  }

  @override
  Future<void> write(String key, String? uploadId, {DateTime? expiresAt}) async {
    final all = _all();
    if (uploadId == null) {
      all.remove(key);
    } else {
      final exp = expiresAt ?? _now().add(const Duration(hours: 24));
      all[key] = {'id': uploadId, 'exp': exp.millisecondsSinceEpoch};
    }
    try {
      await _save(all.isEmpty ? null : jsonEncode(all));
    } catch (_) {
      // Saqlanmadi — sessiya faqat shu yuklash davomida yashaydi.
    }
  }
}

/// Bo'laklab, uzilsa davom ettirib yuklash (MD 2026-11-26 §15):
/// 1) butun faylning SHA-256 (fon isolate'da, fayl oqim bilan o'qiladi);
/// 2) saqlangan sessiya bo'lsa — `GET /workspace/uploads/{id}` (faqat yetishmagan bo'laklar), bo'lmasa yoki muddati
///    o'tgan (404/410) — `POST /workspace/uploads`;
/// 3) har bo'lak `PUT …/parts/{n}` (0 dan; oxirgisidan boshqasi aynan `part_size`); internet uzilsa — holat qayta
///    o'qilib, yetishmagani yuboriladi (ko'pi bilan [retries] marta, katta yuklash boshidan boshlanmaydi);
/// 4) `POST …/complete` — oddiy fayl obyekti. Sessiya kaliti yakunlangach o'chiriladi.
class ResumableUploader {
  ResumableUploader(this._api, this._store);

  final WorkspaceApi _api;
  final ResumableUploadStore _store;

  static const retries = 3;

  /// Fayl xeshi (hex). Fayl o'zgartirilmaydi.
  static Future<String> hashOf(String path) =>
      Isolate.run(() async => (await sha256.bind(File(path).openRead()).first).toString());

  static String keyOf(String hash, int size, String folderId, String caseId) => '$hash:$size:$folderId:$caseId';

  Future<Map<String, dynamic>> upload(
    PickedDocFile file, {
    String folderId = '',
    String caseId = '',
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final size = file.size > 0 ? file.size : await File(file.path).length();
    final hash = await hashOf(file.path);
    _checkCancel(cancelToken);
    final key = keyOf(hash, size, folderId, caseId);
    var session = await _resume(key) ?? await _start(key, file, size, hash, folderId: folderId, caseId: caseId);
    var attempt = 0;
    while (true) {
      try {
        await _sendMissing(file.path, size, session, onProgress: onProgress, cancelToken: cancelToken);
        final body = dict(await _api.completeUpload(session.id));
        await _store.write(key, null);
        onProgress?.call(1);
        return body['file'] is Map ? dict(body['file']) : body;
      } on ApiError catch (e) {
        if (e.isAborted) rethrow;
        // Sessiya eskirgan — yangisi (eski bo'laklar yaroqsiz).
        if (e.status == 410 && attempt < retries) {
          attempt++;
          await _store.write(key, null);
          session = await _start(key, file, size, hash, folderId: folderId, caseId: caseId);
          continue;
        }
        // Uzilish yoki "bo'laklar yetishmaydi" — holat qayta o'qiladi, faqat yetishmagani yuboriladi.
        final resumable = e.isNetwork || e.status == 409 && e.code == 'upload_parts_missing' || e.status >= 500;
        if (!resumable || attempt >= retries) {
          // Xato qaytadi, sessiya saqlanib qoladi ("Qayta urinish" — o'sha joydan; tekshiruv xatosida — yangidan).
          if (e.status == 422 && e.code == 'upload_checksum_mismatch') await _store.write(key, null);
          rethrow;
        }
        attempt++;
        await Future<void>.delayed(Duration(seconds: attempt));
        _checkCancel(cancelToken);
        session = await _status(session.id) ?? session;
      }
    }
  }

  Future<_Session?> _resume(String key) async {
    final id = await _store.read(key);
    if (id == null || id.isEmpty) return null;
    try {
      return await _status(id);
    } on ApiError catch (e) {
      if (e.isNetwork || e.isAborted) rethrow;
      await _store.write(key, null);
      return null;
    }
  }

  Future<_Session?> _status(String id) async {
    final s = _Session.fromJson(dict(await _api.uploadStatus(id)), fallbackId: id);
    return s.id.isEmpty ? null : s;
  }

  Future<_Session> _start(
    String key,
    PickedDocFile file,
    int size,
    String hash, {
    required String folderId,
    required String caseId,
  }) async {
    final Map<String, dynamic> body;
    try {
      body = dict(
        await _api.startUpload({
          'file_name': file.name,
          'mime_type': WorkspaceApi.mimeOf(file.ext).isEmpty
              ? 'application/octet-stream'
              : WorkspaceApi.mimeOf(file.ext),
          'size': size,
          'sha256': hash,
          if (folderId.isNotEmpty) 'folder_id': folderId,
          if (caseId.isNotEmpty) 'case_id': caseId,
        }),
      );
    } on ApiError catch (e) {
      if (e.status == 404 || e.status == 405) throw const ResumableUnsupported();
      rethrow;
    }
    final s = _Session.fromJson(body);
    if (s.id.isEmpty || s.partSize <= 0) throw ApiError(502, message: 'upload session');
    await _store.write(key, s.id, expiresAt: s.expiresAt);
    return s;
  }

  Future<void> _sendMissing(
    String path,
    int size,
    _Session s, {
    void Function(double fraction)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final count = s.partsCount > 0 ? s.partsCount : (size / s.partSize).ceil();
    final done = {...s.received};
    int bytesOf(int part) => part == count - 1 ? size - s.partSize * (count - 1) : s.partSize;
    var sent = 0;
    for (final p in done) {
      if (p >= 0 && p < count) sent += bytesOf(p);
    }
    onProgress?.call(size == 0 ? 0 : sent / size);
    final raf = await File(path).open();
    try {
      for (var part = 0; part < count; part++) {
        if (done.contains(part)) continue;
        _checkCancel(cancelToken);
        await raf.setPosition(part * s.partSize);
        final bytes = await raf.read(bytesOf(part));
        await _api.uploadPart(s.id, part, bytes, cancelToken: cancelToken);
        sent += bytes.length;
        onProgress?.call(size == 0 ? 0 : (sent / size).clamp(0, 0.99));
      }
    } finally {
      await raf.close();
    }
  }

  static void _checkCancel(CancelToken? t) {
    if (t != null && t.isCancelled) throw ApiError.aborted();
  }
}

class _Session {
  const _Session({
    required this.id,
    required this.partSize,
    required this.partsCount,
    required this.received,
    this.expiresAt,
  });

  final String id;
  final int partSize;
  final int partsCount;
  final Set<int> received;
  final DateTime? expiresAt;

  factory _Session.fromJson(Map<String, dynamic> j, {String fallbackId = ''}) {
    final id = str(pick(j, const ['upload_id', 'id'])).trim();
    return _Session(
      id: id.isEmpty ? fallbackId : id,
      partSize: intOf(j['part_size'], 5242880),
      partsCount: intOf(j['parts_count']),
      received: {
        for (final p in listOf(j['received_parts']))
          if (p is num) p.toInt() else if (p is Map) intOf(dict(p)['part_number'] ?? dict(p)['number']),
      },
      expiresAt: dateOf(j['expires_at']),
    );
  }
}
