// MD 2026-11-26 §15: bo'laklab yuklash — SHA-256, 5 MiB bo'laklar (0 dan, oxirgisi qoldiq), uzilishdan keyin faqat
// yetishmagan bo'laklar, saqlangan sessiyadan davom etish (boshidan boshlanmaydi), muddati o'tgan sessiya (410) —
// yangisi, backendda yo'l yo'q (404) — oddiy yuklashga o'tish, sessiya ombori. Tarmoq yo'q — soxta API.
import 'dart:io';

import 'package:crypto/crypto.dart' show sha256;
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/workspace/data/resumable_upload.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_api.dart';

const _part = 5242880;

class _Api extends WorkspaceApi {
  _Api() : super(ApiClient(tokens: SecureStore()));

  final starts = <Map<String, dynamic>>[];
  final statusReads = <String>[];
  final parts = <(String, int, int)>[];
  final received = <String, Set<int>>{};
  int completes = 0;
  int _seq = 0;

  /// Shu bo'lak birinchi marta yuborilganda internet "uziladi".
  int? dropOnce;

  /// Birinchi yakunlash 410 qaytaradi.
  bool expireOnce = false;
  bool unsupported = false;

  @override
  Future<dynamic> startUpload(Map<String, dynamic> body) async {
    if (unsupported) throw ApiError(404, message: 'Not Found');
    starts.add(body);
    final id = 'up-${++_seq}';
    received[id] = {};
    final size = body['size'] as int;
    return {
      'upload_id': id,
      'part_size': _part,
      'parts_count': (size / _part).ceil(),
      'expires_at': DateTime.now().add(const Duration(hours: 24)).toUtc().toIso8601String(),
      'received_parts': <int>[],
    };
  }

  @override
  Future<dynamic> uploadStatus(String uploadId) async {
    statusReads.add(uploadId);
    final r = received[uploadId];
    if (r == null) throw ApiError(404, message: 'Not Found');
    return {'upload_id': uploadId, 'part_size': _part, 'parts_count': 3, 'received_parts': r.toList()};
  }

  @override
  Future<dynamic> uploadPart(String uploadId, int part, List<int> bytes, {CancelToken? cancelToken}) async {
    if (dropOnce == part) {
      dropOnce = null;
      throw ApiError.network();
    }
    parts.add((uploadId, part, bytes.length));
    received[uploadId]!.add(part);
    return {'ok': true};
  }

  @override
  Future<dynamic> completeUpload(String uploadId) async {
    completes++;
    if (expireOnce) {
      expireOnce = false;
      received.remove(uploadId);
      throw ApiError(410, code: 'upload_expired');
    }
    return {
      'file': {'id': 'f-$uploadId', 'file_name': 'video.mp4'},
    };
  }
}

void main() {
  late Directory dir;
  late PickedDocFile file;
  late String hash;
  const size = _part * 2 + 1234;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('resumable');
    final f = File('${dir.path}/video.mp4');
    await f.writeAsBytes(List<int>.generate(size, (i) => i % 251));
    file = PickedDocFile(path: f.path, name: 'video.mp4', size: size, source: DocPickSource.files);
    hash = sha256.convert(await f.readAsBytes()).toString();
  });

  tearDownAll(() async => dir.delete(recursive: true));

  test(
    'session: name, mime, size, sha256, folder; parts 0..2 — 5 MiB, 5 MiB, the rest; complete; store cleared',
    () async {
      final api = _Api();
      final store = MemoryResumableUploadStore();
      final progress = <double>[];
      final body = await ResumableUploader(
        api,
        store,
      ).upload(file, folderId: 'fo-1', caseId: 'c-1', onProgress: progress.add);
      expect(body['id'], 'f-up-1');
      expect(api.starts.single, {
        'file_name': 'video.mp4',
        'mime_type': 'video/mp4',
        'size': size,
        'sha256': hash,
        'folder_id': 'fo-1',
        'case_id': 'c-1',
      });
      expect(api.parts, [('up-1', 0, _part), ('up-1', 1, _part), ('up-1', 2, 1234)]);
      expect(api.completes, 1);
      expect(progress.last, 1);
      expect(await store.read(ResumableUploader.keyOf(hash, size, 'fo-1', 'c-1')), isNull);
    },
  );

  test('a dropped connection: status is re-read and only the missing parts are sent', () async {
    final api = _Api()..dropOnce = 1;
    await ResumableUploader(api, MemoryResumableUploadStore()).upload(file);
    expect(api.starts, hasLength(1), reason: 'never restarted');
    expect(api.statusReads, ['up-1']);
    expect(api.parts.map((p) => p.$2), [0, 1, 2], reason: 'part 0 not sent twice');
  });

  test('a saved session continues after the app was closed: no new session, only the rest', () async {
    final api = _Api();
    final store = MemoryResumableUploadStore();
    api.received['up-77'] = {0, 1};
    await store.write(ResumableUploader.keyOf(hash, size, '', ''), 'up-77');
    await ResumableUploader(api, store).upload(file);
    expect(api.starts, isEmpty);
    expect(api.parts, [('up-77', 2, 1234)]);
  });

  test('expired session (410): a new one; a missing saved session (404): a new one', () async {
    final api = _Api()..expireOnce = true;
    await ResumableUploader(api, MemoryResumableUploadStore()).upload(file);
    expect(api.starts, hasLength(2));
    expect(api.completes, 2);

    final api2 = _Api();
    final store = MemoryResumableUploadStore();
    await store.write(ResumableUploader.keyOf(hash, size, '', ''), 'gone');
    await ResumableUploader(api2, store).upload(file);
    expect(api2.starts, hasLength(1));
  });

  test('no resumable route on the backend: ResumableUnsupported (the caller uses the old upload)', () async {
    final api = _Api()..unsupported = true;
    expect(
      () => ResumableUploader(api, MemoryResumableUploadStore()).upload(file),
      throwsA(isA<ResumableUnsupported>()),
    );
  });

  test('stop: a cancelled token stops before the next part', () async {
    final api = _Api();
    final cancel = CancelToken()..cancel();
    await expectLater(
      ResumableUploader(api, MemoryResumableUploadStore()).upload(file, cancelToken: cancel),
      throwsA(isA<ApiError>().having((e) => e.isAborted, 'aborted', isTrue)),
    );
    expect(api.parts, isEmpty);
  });

  test('json store: ids with expiry; expired ones dropped; nothing but ids saved', () async {
    String? saved;
    var now = DateTime(2026, 11, 26, 12);
    final store = JsonResumableUploadStore(() => saved, (j) async => saved = j, now: () => now);
    await store.write('k', 'up-1', expiresAt: now.add(const Duration(hours: 1)));
    expect(await store.read('k'), 'up-1');
    expect(saved, isNot(contains('video')));
    now = now.add(const Duration(hours: 2));
    expect(await store.read('k'), isNull);
    await store.write('k', null);
    expect(saved, isNull);
  });
}
