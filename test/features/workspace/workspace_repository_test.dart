import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_repository.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_controller.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/ws_file_opener.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';

// Ish fayllari API shartnomasi (web `backend.ts`): yo'llar, tanalar, null
// bilan eng yuqori darajaga ko'chirish, imzolangan havolaning domen
// tekshiruvi va daraxt boshqaruvchisi amallari (soxta API, tarmoqsiz).

void main() {
  late WsFakeApi api;
  late ProviderContainer c;

  setUp(() {
    api = wsPreviewApi();
    c = ProviderContainer(overrides: [apiClientProvider.overrideWithValue(api)], retry: (_, _) => null);
    addTearDown(c.dispose);
  });

  WorkspaceRepository repo() => c.read(workspaceRepositoryProvider);

  test('tree sends case_id only when given', () async {
    await repo().tree();
    await repo().tree(caseId: 'case-7');
    expect(api.queries['GET /workspace/tree'], [
      {'case_id': ''},
      {'case_id': 'case-7'},
    ]);
  });

  test('folder: create with parent and case, rename, star, move to the top (null), delete counts', () async {
    api.routes['POST /workspace/folders'] = (b, _) => {...wsFolderJson('n', 'Yangi'), 'parent_id': 'f-court'};
    api.routes['PATCH /workspace/folders/f-court'] = (b, _) => wsFolderJson('f-court', 'Sud');
    api.routes['DELETE /workspace/folders/f-court'] = (b, _) => {
      'deleted': true,
      'deleted_folders': 3,
      'deleted_files': 4,
    };
    final made = await repo().createFolder(name: 'Yangi', parentId: 'f-court', caseId: 'case-7');
    expect(made.parentId, 'f-court');
    expect(api.bodies['POST /workspace/folders'], {'name': 'Yangi', 'parent_id': 'f-court', 'case_id': 'case-7'});
    await repo().createFolder(name: 'Top');
    expect(api.bodies['POST /workspace/folders'], {'name': 'Top'});

    await repo().renameFolder('f-court', 'Sud');
    expect(api.bodies['PATCH /workspace/folders/f-court'], {'name': 'Sud'});
    await repo().starFolder('f-court', false);
    expect(api.bodies['PATCH /workspace/folders/f-court'], {'starred': false});
    await repo().moveFolder('f-court', '');
    expect(api.bodies['PATCH /workspace/folders/f-court'], {'parent_id': null});
    expect(await repo().deleteFolder('f-court'), (folders: 3, files: 4));
  });

  test('file: rename uses file_name, move uses folder_id, delete', () async {
    api.routes['PATCH /workspace/files/d-1'] = (b, _) => wsFileJson('d-1', 'yangi.pdf');
    api.routes['DELETE /workspace/files/d-1'] = (b, _) => null;
    await repo().renameFile('d-1', 'yangi.pdf');
    expect(api.bodies['PATCH /workspace/files/d-1'], {'file_name': 'yangi.pdf'});
    await repo().moveFile('d-1', 'f-clients');
    expect(api.bodies['PATCH /workspace/files/d-1'], {'folder_id': 'f-clients'});
    await repo().moveFile('d-1', '');
    expect(api.bodies['PATCH /workspace/files/d-1'], {'folder_id': null});
    await repo().deleteFile('d-1');
    expect(api.count('DELETE /workspace/files/d-1'), 1);
  });

  test('upload: multipart with folder_id and case_id; response may be wrapped in file', () async {
    api.routes['UPLOAD /workspace/files/upload'] = (b, _) => {'file': wsFileJson('u-1', 'skan.pdf', folder: 'f-court')};
    final f = await repo().upload(wsPicked('skan.pdf'), folderId: 'f-court', caseId: 'case-7');
    expect(f.id, 'u-1');
    expect(api.uploads.single.fields, {'folder_id': 'f-court', 'case_id': 'case-7'});
    expect(api.uploads.single.files, {'file': 'skan.pdf'});
    await repo().upload(wsPicked('b.pdf'));
    expect(api.uploads.last.fields, isEmpty, reason: 'top level: no folder_id or case_id');
  });

  group('signed url', () {
    test('relative_url is used; foreign host and path tricks are refused', () async {
      api.routes['POST /workspace/files/d-1/signed-url'] = (_, _) => {
        'url': 'https://evil.example/workspace/files/d-1?sig=1',
        'relative_url': '/api/backend/workspace/files/d-1/download?sig=abc',
      };
      expect(await repo().signedPath('d-1'), '/workspace/files/d-1/download?sig=abc');

      api.routes['POST /workspace/files/d-1/signed-url'] = (_, _) => {
        'url': 'https://evil.example/x',
        'relative_url': '//evil.example/x',
        'download_url': '/workspace/../secrets',
      };
      expect(await repo().signedPath('d-1'), isNull);
    });

    test('opener fetch: signed path first, then the file urls (same host only)', () async {
      final file = WorkspaceFile.fromJson(wsFileJson('d-1', "Da'vo.pdf"));
      api.routes['POST /workspace/files/d-1/signed-url'] = (_, _) => {
        'relative_url': '/workspace/files/d-1/download?sig=1',
      };
      api.routes['DOWNLOAD /workspace/files/d-1/download'] = (_, _) =>
          const DownloadedFile(bytes: [0x25, 0x50, 0x44, 0x46], fileName: 'server-name.pdf');
      final got = await WsFileOpener.fetch(repo(), file);
      expect(got.fileName, 'Da_vo.pdf', reason: 'the name the lawyer sees, safe for the disk');
      expect(api.calls, contains('DOWNLOAD /workspace/files/d-1/download'));

      // Imzolangan havola yo'li yo'q (eski backend) — faylning o'z havolasi (o'z domenimiz).
      api.routes['POST /workspace/files/d-1/signed-url'] = (_, _) => throw ApiError(404, message: 'Not Found');
      api.calls.clear();
      await WsFileOpener.fetch(repo(), file);
      expect(api.calls.last, 'DOWNLOAD /workspace/files/d-1/download');

      // Internet yo'q — boshqa havolaga urinilmaydi.
      api.routes['POST /workspace/files/d-1/signed-url'] = (_, _) => throw ApiError.network();
      api.calls.clear();
      await expectLater(WsFileOpener.fetch(repo(), file), throwsA(isA<ApiError>()));
      expect(api.calls.where((c) => c.startsWith('DOWNLOAD')), isEmpty);
    });
  });

  group('tree controller', () {
    Future<WorkspaceController> ready() async {
      await c.read(workspaceProvider('').future);
      return c.read(workspaceProvider('').notifier);
    }

    WorkspaceIndex index() => WorkspaceIndex(c.read(workspaceProvider('')).requireValue);

    test('create folder appears in place; rename and star update in place', () async {
      final sub = c.listen(workspaceProvider(''), (_, _) {});
      addTearDown(sub.close);
      api.routes['POST /workspace/folders'] = (b, _) => {'id': 'n-1', 'name': 'Yangi'};
      api.routes['PATCH /workspace/folders/f-clients'] = (b, _) => {'id': 'f-clients'};
      api.routes['PATCH /workspace/files/d-8'] = (b, _) => wsFileJson('d-8', 'Sud qarori.pdf');
      final ctrl = await ready();
      await ctrl.createFolder('Yangi', parentId: 'f-court');
      expect(index().children('f-court').map((i) => i.id), containsAll(['n-1', 'f-court-2026']));

      final clients = index().children('').firstWhere((i) => i.id == 'f-clients');
      await ctrl.rename(clients, 'Mijozlar');
      expect(index().folders['f-clients']!.name, 'Mijozlar', reason: 'short reply keeps the typed name');
      expect(index().parentOf(WsItem.folder(index().folders['f-clients']!)), '', reason: 'place is kept');

      await ctrl.toggleStar(clients);
      expect(index().folders['f-clients']!.starred, isTrue);
      expect(api.bodies['PATCH /workspace/folders/f-clients'], {'starred': true});

      final file = index().children('').firstWhere((i) => i.id == 'd-8');
      await ctrl.rename(file, 'Sud qarori.pdf');
      expect(index().children('').any((i) => i.name == 'Sud qarori.pdf'), isTrue);
    });

    test('move and delete (folder with its subtree), then a quiet refresh', () async {
      final sub = c.listen(workspaceProvider(''), (_, _) {});
      addTearDown(sub.close);
      api.routes['PATCH /workspace/files/d-9'] = (b, _) => null;
      api.routes['DELETE /workspace/folders/f-court'] = (b, _) => {
        'deleted': true,
        'deleted_folders': 3,
        'deleted_files': 4,
      };
      final ctrl = await ready();
      final img = index().children('').firstWhere((i) => i.id == 'd-9');
      await ctrl.move(img, 'f-clients');
      expect(index().children('f-clients').map((i) => i.id), contains('d-9'));

      final before = api.count('GET /workspace/tree');
      final court = index().children('').firstWhere((i) => i.id == 'f-court');
      await ctrl.delete(court);
      expect(index().folders.keys, isNot(contains('f-court-evidence')), reason: 'the subtree goes too');
      await Future<void>.delayed(Duration.zero);
      expect(api.count('GET /workspace/tree'), before + 1, reason: 'quota is re-read in the background');
    });

    test('a failed action throws and leaves the tree as it was', () async {
      final sub = c.listen(workspaceProvider(''), (_, _) {});
      addTearDown(sub.close);
      api.routes['PATCH /workspace/folders/f-court'] = (b, _) => throw ApiError(409, message: 'Bunday papka bor');
      final ctrl = await ready();
      final court = index().children('').firstWhere((i) => i.id == 'f-court');
      await expectLater(ctrl.rename(court, 'Shartnomalar'), throwsA(isA<ApiError>()));
      expect(index().folders['f-court']!.name, 'Sud ishlari');
    });

    test('403 on the tree is an error state (the screen shows "not open yet")', () async {
      api.routes['GET /workspace/tree'] = (_, _) => throw ApiError(403, message: "Ruxsat yo'q");
      final sub = c.listen(workspaceProvider(''), (_, _) {});
      addTearDown(sub.close);
      await expectLater(c.read(workspaceProvider('').future), throwsA(isA<ApiError>()));
      expect((c.read(workspaceProvider('')).error! as ApiError).isForbidden, isTrue);
    });
  });
}
