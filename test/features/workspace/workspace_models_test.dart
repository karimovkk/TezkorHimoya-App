import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart' show DocScanState;
import 'package:tezkor_himoya_app/features/workspace/data/models/file_comment.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/file_version.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_folder.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_policy.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_quota.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_tree.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';

// Ish fayllari modellari: `GET /workspace/tree` (tekis, parent_id bilan),
// xotira, siyosat, versiya va izohlar — web `normFolder`/`normFile`/`normQuota`/
// `normPolicies`/`normVersion`/`normComment` shakllari va zaxira kalitlari.

void main() {
  group('WorkspaceFolder', () {
    test('reads the web shape; null parent → top level', () {
      final f = WorkspaceFolder.fromJson(wsFolderJson('f-1', ' Sud ishlari ', starred: true));
      expect(f.id, 'f-1');
      expect(f.name, 'Sud ishlari');
      expect(f.parentId, '');
      expect(f.starred, isTrue);
      expect(f.createdAt, DateTime.utc(2026, 11, 2, 8));
      final child = WorkspaceFolder.fromJson(wsFolderJson('f-2', 'Dalillar', parent: 'f-1', caseId: 'c-9'));
      expect(child.parentId, 'f-1');
      expect(child.caseId, 'c-9');
    });

    test('fallback keys: title, "1"/"true" star, numeric strings', () {
      final f = WorkspaceFolder.fromJson({
        'id': 7,
        'title': 'Arxiv',
        'starred': 'true',
        'file_count': '3',
        'folder_count': 2,
      });
      expect(f.id, '7');
      expect(f.name, 'Arxiv');
      expect(f.starred, isTrue);
      expect(f.fileCount, 3);
      expect(f.folderCount, 2);
    });
  });

  group('WorkspaceFile', () {
    test('reads the web shape: dotted extension, scan status, urls', () {
      final f = WorkspaceFile.fromJson(wsFileJson('d-1', "Da'vo arizasi.pdf", folder: 'f-1', size: 2048));
      expect(f.fileName, "Da'vo arizasi.pdf");
      expect(f.folderId, 'f-1');
      expect(f.extension, 'pdf');
      expect(f.typeLabel, 'PDF');
      expect(f.size, 2048);
      expect(f.kind, WorkspaceFileKind.pdf);
      expect(f.scan, DocScanState.clean);
      expect(f.downloadUrl, startsWith('https://'));
    });

    test('extension from the name when the field is missing; kinds', () {
      expect(WorkspaceFile.fromJson({'id': 'x', 'file_name': 'Hisob.XLSX'}).kind, WorkspaceFileKind.sheet);
      expect(WorkspaceFile.fromJson({'id': 'x', 'file_name': 'Ishonchnoma.docx'}).kind, WorkspaceFileKind.word);
      expect(WorkspaceFile.fromJson({'id': 'x', 'file_name': 'IMG_1.heic'}).kind, WorkspaceFileKind.image);
      expect(
        WorkspaceFile.fromJson({'id': 'x', 'file_name': 'rasm', 'mime_type': 'image/png'}).kind,
        WorkspaceFileKind.image,
      );
      expect(WorkspaceFile.fromJson({'id': 'x', 'file_name': 'arxiv.zip'}).kind, WorkspaceFileKind.other);
      expect(WorkspaceFile.extensionOf('papka.v2/fayl'), '');
      expect(WorkspaceFile.extensionOf('fayl.'), '');
      expect(WorkspaceFile.extensionOf('juda.uzunkengaytma'), '');
    });

    test('scan states: pending and blocked (status or scan_status)', () {
      expect(WorkspaceFile.fromJson(wsFileJson('a', 'a.pdf', scan: 'pending')).scan, DocScanState.pending);
      expect(
        WorkspaceFile.fromJson({
          'id': 'b',
          'file_name': 'b.pdf',
          'scan': {'status': 'infected'},
        }).scan,
        DocScanState.blocked,
      );
      expect(
        WorkspaceFile.fromJson({'id': 'c', 'file_name': 'c.pdf', 'scan_status': 'clean'}).scan,
        DocScanState.clean,
      );
    });

    test('rename keeps the extension field in sync', () {
      final f = WorkspaceFile.fromJson(wsFileJson('d', 'a.pdf'));
      expect(f.copyWith(fileName: 'b.docx').extension, 'docx');
      expect(f.copyWith(fileName: 'b').extension, 'pdf');
    });
  });

  group('WorkspaceQuota', () {
    test('1 GB quota, used and remaining', () {
      final q = WorkspaceQuota.fromJson({
        'quota_bytes': 1073741824,
        'used_bytes': 104857600,
        'remaining_bytes': 968884224,
        'limit_gb': 1,
      });
      expect(q.totalBytes, 1073741824);
      expect(q.fraction, closeTo(0.0977, 0.001));
      expect(q.full, isFalse);
      expect(q.almostFull, isFalse);
    });

    test('only limit_gb; missing remaining is computed; full and almost full', () {
      final q = WorkspaceQuota.fromJson({'used_bytes': 1000, 'limit_gb': 1});
      expect(q.totalBytes, 1073741824);
      expect(q.remainingBytes, 1073741824 - 1000);
      expect(q.full, isFalse);
      final almost = WorkspaceQuota.fromJson({'quota_bytes': 1000, 'used_bytes': 950, 'remaining_bytes': 50});
      expect(almost.almostFull, isTrue);
      final full = WorkspaceQuota.fromJson({'quota_bytes': 1000, 'used_bytes': 1000, 'remaining_bytes': 0});
      expect(full.full, isTrue);
      expect(full.almostFull, isFalse);
      expect(WorkspaceQuota.fromJson(const {}).limitGb, 1);
    });
  });

  group('WorkspaceTree', () {
    test('flat folders and files with parent ids, quota; deleted and id-less dropped', () {
      final tree = WorkspaceTree.fromJson({
        ...wsPreviewTreeJson(),
        'folders': [
          ...wsPreviewTreeJson()['folders'] as List,
          {'id': '', 'name': 'id yo\'q'},
          {...wsFolderJson('gone', 'Eski'), 'status': 'deleted'},
        ],
      });
      expect(tree.folders.map((f) => f.id), [
        'f-court',
        'f-court-2026',
        'f-court-evidence',
        'f-contracts',
        'f-clients',
      ]);
      expect(tree.files, hasLength(9));
      expect(tree.folders[1].parentId, 'f-court');
      expect(tree.quota.usedBytes, 312 * 1024 * 1024);
    });

    test('nested under data; empty body', () {
      final tree = WorkspaceTree.fromJson({
        'data': {
          'folders': [wsFolderJson('a', 'A')],
          'files': <Object>[],
        },
      });
      expect(tree.folders.single.name, 'A');
      expect(WorkspaceTree.fromJson(null).folders, isEmpty);
    });

    test('local edits: withFolder, withFile, without (folder takes its files)', () {
      final tree = WorkspaceTree.fromJson(wsPreviewTreeJson());
      final renamed = tree.withFolder(tree.folders.first.copyWith(name: 'Sud'));
      expect(renamed.folders.first.name, 'Sud');
      expect(renamed.folders, hasLength(tree.folders.length));
      final added = tree.withFile(WorkspaceFile.fromJson(wsFileJson('new', 'yangi.pdf')));
      expect(added.files, hasLength(tree.files.length + 1));
      final cut = tree.without(folderIds: {'f-contracts'});
      expect(cut.folders.any((f) => f.id == 'f-contracts'), isFalse);
      expect(cut.files.any((f) => f.folderId == 'f-contracts'), isFalse);
    });
  });

  group('WorkspacePolicy', () {
    test('items.workspace: dotted lists normalized, blocked removed', () {
      final p = WorkspacePolicy.fromJson(wsPolicyJson());
      expect(p.fileMaxMb, 50);
      // Server 200 desa ham — bitta fayl ko'pi bilan 100 MiB (MD 2026-11-26 §15).
      expect(p.videoMaxMb, 100);
      expect(p.extensions, containsAll(['pdf', 'docx', 'jpg', 'heic']));
      expect(p.extensions, isNot(contains('exe')));
      expect(p.check(ext: 'pdf', size: 10), isNull);
      expect(p.check(ext: 'exe', size: 10), WorkspacePickProblem.type);
      expect(p.check(ext: 'zip', size: 10), WorkspacePickProblem.type, reason: 'not in the allowed list');
      expect(p.check(ext: 'pdf', size: 0), WorkspacePickProblem.empty);
      expect(p.check(ext: 'pdf', size: 51 * 1024 * 1024), WorkspacePickProblem.tooBig);
    });

    test('sections shape; no list → app defaults; video limit', () {
      final p = WorkspacePolicy.fromJson({
        'sections': {
          'workspace': {'file_max_mb': '20', 'video_max_mb': 100},
        },
      });
      expect(p.fileMaxMb, 20);
      expect(p.extensions, contains('mp4'));
      expect(p.extensions, isNot(contains('exe')));
      expect(
        p.check(ext: 'mp4', size: 60 * 1024 * 1024),
        isNull,
        reason: 'video limit is 100 MB',
      );
      expect(p.check(ext: 'pdf', size: 21 * 1024 * 1024), WorkspacePickProblem.tooBig);
      expect(p.maxMbFor('mov'), 100);
    });

    test('unreadable policy → defaults; blocked always wins', () {
      expect(WorkspacePolicy.fromJson(null).fileMaxMb, 50);
      expect(WorkspacePolicy.fromJson('oops').extensions, WorkspacePolicy.defaultExtensions);
      final p = WorkspacePolicy.fromJson({
        'workspace': {
          'allowed_extensions': ['pdf', 'apk'],
          'blocked_extensions': <String>[],
        },
      });
      // Audio va video (MOBILE STT §3) backend ro'yxatiga qo'shiladi.
      expect(p.extensions, ['pdf', ...WorkspacePolicy.mediaExtensions]);
      expect(p.check(ext: '', size: 5), WorkspacePickProblem.type);
    });
  });

  group('versions and comments', () {
    test('versions: newest first, list keys', () {
      final list = FileVersion.listFromBody({
        'versions': [
          {'id': 'v1', 'version': 1, 'note': 'birinchi', 'created_at': '2026-11-20T09:00:00Z'},
          {'id': 'v3', 'version': '3', 'file_url': '/f/3'},
          {'id': '', 'version': 9},
          {'id': 'v2', 'version_number': 2, 'download_url': '/f/2'},
        ],
      });
      expect(list.map((v) => v.id), ['v3', 'v2', 'v1']);
      expect(list.last.note, 'birinchi');
      expect(list.first.fileUrl, '/f/3');
    });

    test('comments: oldest first, author fallback, empty text dropped', () {
      final list = FileComment.listFromBody([
        {'id': 'c2', 'text': 'ikkinchi', 'created_at': '2026-11-22T10:00:00Z', 'author_name': 'Dilnoza'},
        {
          'id': 'c1',
          'content': 'birinchi',
          'created_at': '2026-11-21T10:00:00Z',
          'author': {'name': 'Aziz'},
        },
        {'id': 'c3', 'text': '  '},
      ]);
      expect(list.map((c) => c.id), ['c1', 'c2']);
      expect(list.first.authorName, 'Aziz');
      expect(list.first.text, 'birinchi');
    });
  });
}
