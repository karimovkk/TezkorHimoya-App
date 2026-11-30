import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_file_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_grid_cell.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';
import 'ws_test_app.dart';

// "Fayllar" sahifasi: papkalar bo'ylab yurish (sahifa — papka, joylashuv
// bo'lagi — ostidagi sahifaga qaytish), filtr va qidiruv, "Yuklash" oynasi
// (skaner bo'lmasa qatori yo'q), navbat (413), amallar oynalari, 403 va xato.

final _l = lookupAppLocalizations(const Locale('uz'));

Finder _tile(String name) => find.byWidgetPredicate((w) => w is WsGridCell && w.item.name == name);

/// Filtr kapsulasi: qator bitta (sig'masa suriladi) — avval ko'rinadigan joyga.
Future<void> _pill(WidgetTester tester, String label) async {
  final pill = find.descendant(of: find.byType(CapsuleFilterBar<WsFilter>), matching: find.text(label));
  await tester.ensureVisible(pill);
  await wsFrames(tester, 2);
  await tester.tap(pill);
  await wsFrames(tester);
}

Future<void> _menu(WidgetTester tester, String name) async {
  final button = find.descendant(of: _tile(name), matching: find.byTooltip(_l.workspaceActions));
  await tester.ensureVisible(button);
  await wsFrames(tester, 2);
  await tester.tap(button);
  await wsFrames(tester, 4);
}

void main() {
  testWidgets('root: folders first, storage line, enter a folder and come back by the path', (tester) async {
    final api = wsPreviewApi();
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides(api: api));
    final names = tester.widgetList<WsGridCell>(find.byType(WsGridCell)).map((t) => t.item.id).toList();
    expect(names, ['f-clients', 'f-contracts', 'f-court', 'd-9', 'd-8']);
    expect(find.text(_l.workspaceStorage('312 MB', '1 GB')), findsOneWidget);
    expect(find.text(_l.workspaceItems(1)), findsNWidgets(2));

    await tester.tap(find.text('Sud ishlari'));
    await wsFrames(tester, 6);
    expect(find.text('Karimov A. — mehnat nizosi'), findsWidgets);
    await tester.tap(find.text('Karimov A. — mehnat nizosi'));
    await wsFrames(tester, 6);
    expect(find.text(WorkspaceNames.breakable("Da'vo arizasi — Karimov A.pdf")), findsOneWidget);
    // Joylashuv: ota papkalar (joriysi — sarlavhada).
    expect(find.byKey(const ValueKey('ws-crumb-')), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-crumb-f-court')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ws-crumb-')));
    await wsFrames(tester, 8);
    expect(find.byType(WorkspaceScreen), findsOneWidget, reason: 'back to the first page');
    expect(api.count('GET /workspace/tree'), 1, reason: 'one tree for all pages');
    expect(api.unexpected, isEmpty);
  });

  testWidgets('deep link into a folder: the path switches this page in place', (tester) async {
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(folderId: 'f-court-evidence'),
      overrides: workspacePreviewOverrides(),
    );
    expect(find.text('Dalillar'), findsOneWidget, reason: 'title');
    // Uzoq yo'l suriladi: bo'lak avval ko'rinadigan joyga keltiriladi.
    await tester.ensureVisible(find.byKey(const ValueKey('ws-crumb-f-court')));
    await wsFrames(tester, 2);
    await tester.tap(find.byKey(const ValueKey('ws-crumb-f-court')));
    await wsFrames(tester, 6);
    expect(find.byType(WorkspaceScreen), findsOneWidget);
    expect(_tile('Karimov A. — mehnat nizosi'), findsOneWidget);
  });

  testWidgets('filters and search show locations; empty results explain themselves', (tester) async {
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides());
    await _pill(tester, _l.workspaceFilterStarred);
    expect(tester.widgetList<WsGridCell>(find.byType(WsGridCell)).map((t) => t.item.id), ['f-court', 'd-1']);
    expect(
      find.text(WorkspaceNames.breakable('${_l.workspaceTitle} › Sud ishlari › Karimov A. — mehnat nizosi')),
      findsOneWidget,
    );
    await _pill(tester, _l.workspaceFilterRecent);
    expect(tester.widgetList<WsGridCell>(find.byType(WsGridCell)).first.item.id, 'd-8', reason: 'newest first');
    await _pill(tester, _l.commonAll);
    await tester.enterText(find.byType(TextField), 'шартнома');
    await wsFrames(tester);
    expect(_tile('Ijara shartnomasi namunasi.docx'), findsOneWidget, reason: 'Cyrillic query finds Latin names');
    await tester.enterText(find.byType(TextField), 'topilmaydi');
    await wsFrames(tester);
    expect(find.text(_l.workspaceSearchEmpty('topilmaydi')), findsOneWidget);
  });

  testWidgets('upload sheet: scanner row only when there is a scanner; files go to the open folder', (tester) async {
    final api = wsPreviewApi();
    final picker = WsFakePicker(scanner: false, picked: [wsPicked('a.pdf'), wsPicked('b.docx')]);
    var n = 0;
    // Backend daraxti yuklanganlarni ham qaytaradi (navbat tugagach qayta o'qiladi).
    final uploaded = <Map<String, dynamic>>[];
    api.routes['GET /workspace/tree'] = (_, _) {
      final t = wsPreviewTreeJson();
      return {
        ...t,
        'files': [...t['files'] as List, ...uploaded],
      };
    };
    api.onUpload = (up, progress, cancel) async {
      n++;
      final json = wsFileJson('u-$n', up.files['file']!, folder: up.fields['folder_id'] ?? '');
      uploaded.add(json);
      return json;
    };
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(folderId: 'f-contracts'),
      overrides: workspacePreviewOverrides(api: api, picker: picker),
    );
    await tester.tap(find.byKey(const ValueKey('ws-upload')));
    await wsFrames(tester, 4);
    expect(find.text(_l.workspaceUploadScan), findsNothing);
    expect(find.text(_l.workspaceUploadGallery), findsOneWidget);
    await tester.tap(find.text(_l.workspaceUploadFiles));
    await wsFrames(tester, 8);
    expect(api.uploads.map((u) => u.fields['folder_id']), ['f-contracts', 'f-contracts']);
    expect(picker.lastExtensions, contains('pdf'));
    expect(find.text(_l.workspaceUploaded(2)), findsOneWidget, reason: 'short message when all went through');
    expect(_tile('a.pdf'), findsOneWidget);
    await closeWsScreen(tester);

    // Skaner bor: qator ko'rinadi, skan nomi "Skan <sana vaqt>".
    picker
      ..scanner = true
      ..scanned = wsPicked('Skan.pdf', source: DocPickSource.scan);
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(),
      overrides: workspacePreviewOverrides(api: api, picker: picker),
    );
    await tester.tap(find.byKey(const ValueKey('ws-upload')));
    await wsFrames(tester, 4);
    await tester.tap(find.text(_l.workspaceUploadScan));
    await wsFrames(tester, 8);
    expect(picker.scanTitles.single, startsWith('Skan '));
    expect(api.uploads.last.files['file'], 'Skan.pdf');
  });

  testWidgets('413: the failed card says storage is full and offers a retry', (tester) async {
    final api = wsPreviewApi();
    api.onUpload = (up, progress, cancel) async => throw ApiError(413);
    final picker = WsFakePicker(picked: [wsPicked('katta.pdf')]);
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(),
      overrides: workspacePreviewOverrides(api: api, picker: picker),
    );
    await tester.tap(find.byKey(const ValueKey('ws-upload')));
    await wsFrames(tester, 4);
    await tester.tap(find.text(_l.workspaceUploadFiles));
    await wsFrames(tester, 8);
    expect(find.text(_l.workspaceUploadFailed(1)), findsOneWidget);
    expect(find.text(_l.workspaceErrQuota), findsOneWidget);
    api.onUpload = (up, progress, cancel) async => wsFileJson('ok', 'katta.pdf');
    await tester.tap(find.byKey(const ValueKey('ws-upload-retry')));
    await wsFrames(tester, 8);
    expect(find.text(_l.workspaceUploadFailed(1)), findsNothing);
    expect(api.uploads, hasLength(2));
  });

  testWidgets('actions: new folder, rename (keeps the extension), star, move, delete', (tester) async {
    final api = wsPreviewApi();
    api.routes['POST /workspace/folders'] = (b, _) => {'id': 'n-1', 'name': (b! as Map)['name']};
    api.routes['PATCH /workspace/files/d-8'] = (b, _) => {'id': 'd-8'};
    api.routes['PATCH /workspace/folders/f-clients'] = (b, _) => {'id': 'f-clients'};
    api.routes['DELETE /workspace/folders/f-clients'] = (b, _) => {
      'deleted': true,
      'deleted_folders': 1,
      'deleted_files': 1,
    };
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides(api: api));

    await tester.tap(find.byKey(const ValueKey('ws-new-folder')));
    await wsFrames(tester, 4);
    await tester.enterText(find.byType(TextField).last, '  Arxiv  2025 ');
    await tester.tap(find.text(_l.workspaceCreate));
    await wsFrames(tester, 6);
    expect(api.bodies['POST /workspace/folders'], {'name': 'Arxiv 2025'});
    expect(_tile('Arxiv 2025'), findsOneWidget);

    await _menu(tester, 'Sud qarori 12-11-2026.pdf');
    await tester.tap(find.text(_l.workspaceMenuRename));
    await wsFrames(tester, 4);
    await tester.enterText(find.byType(TextField).last, 'Sud qarori');
    await tester.tap(find.text(_l.commonSave));
    await wsFrames(tester, 6);
    expect(api.bodies['PATCH /workspace/files/d-8'], {'file_name': 'Sud qarori.pdf'});
    expect(_tile('Sud qarori.pdf'), findsOneWidget);

    await _menu(tester, 'Mijozlar hujjatlari');
    await tester.tap(find.text(_l.workspaceMenuStar));
    await wsFrames(tester, 4);
    expect(api.bodies['PATCH /workspace/folders/f-clients'], {'starred': true});

    await _menu(tester, 'Mijozlar hujjatlari');
    await tester.tap(find.text(_l.workspaceMenuMove));
    await wsFrames(tester, 4);
    await tester.tap(find.text('Shartnomalar').last);
    await wsFrames(tester, 6);
    expect(api.bodies['PATCH /workspace/folders/f-clients'], {'parent_id': 'f-contracts'});
    expect(find.text(_l.workspaceMovedTo('Mijozlar hujjatlari', 'Shartnomalar')), findsOneWidget);
    expect(_tile('Mijozlar hujjatlari'), findsNothing, reason: 'moved out of the top level');

    await _menu(tester, 'Sud qarori.pdf');
    await tester.tap(find.text(_l.workspaceMenuMove));
    await wsFrames(tester, 4);
    await tester.tap(find.text('Shartnomalar').last);
    await wsFrames(tester, 6);
    expect(api.bodies['PATCH /workspace/files/d-8'], {'folder_id': 'f-contracts'});

    await tester.tap(find.text('Shartnomalar'));
    await wsFrames(tester, 6);
    await _menu(tester, 'Mijozlar hujjatlari');
    await tester.tap(find.text(_l.commonDelete));
    await wsFrames(tester, 4);
    expect(find.text(_l.workspaceDeleteInside(_l.workspaceFilesCount(1))), findsOneWidget);
    await tester.tap(find.text(_l.commonDelete).last);
    await wsFrames(tester, 6);
    expect(api.count('DELETE /workspace/folders/f-clients'), 1);
    expect(find.text(_l.workspaceDeleted('Mijozlar hujjatlari')), findsOneWidget);
  });

  testWidgets('a failed rename stays in the sheet with the reason and the typed name', (tester) async {
    final api = wsPreviewApi();
    api.routes['PATCH /workspace/folders/f-court'] = (b, _) => throw ApiError(409, message: 'Bunday nomli papka bor');
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides(api: api));
    await _menu(tester, 'Sud ishlari');
    await tester.tap(find.text(_l.workspaceMenuRename));
    await wsFrames(tester, 4);
    await tester.enterText(find.byType(TextField).last, 'Shartnomalar');
    await tester.tap(find.text(_l.commonSave));
    await wsFrames(tester, 6);
    expect(find.text('Bunday nomli papka bor'), findsOneWidget);
    expect(find.text('Shartnomalar'), findsWidgets);
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('opening: a file under scan is not downloaded; a failed download says why', (tester) async {
    final api = wsPreviewApi();
    api.routes['POST /workspace/files/d-8/signed-url'] = (_, _) => {
      'relative_url': '/workspace/files/d-8/download?s=1',
    };
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(folderId: 'f-clients'),
      overrides: workspacePreviewOverrides(api: api),
    );
    await tester.tap(_tile('Pasport nusxasi.jpg'));
    await wsFrames(tester, 4);
    expect(find.text(_l.workspaceScanPendingOpen), findsOneWidget);
    expect(api.calls.where((c) => c.contains('signed-url')), isEmpty);
    await closeWsScreen(tester);

    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides(api: api));
    await tester.tap(_tile('Sud qarori 12-11-2026.pdf'));
    await wsFrames(tester, 6);
    expect(
      api.calls,
      containsAllInOrder(['POST /workspace/files/d-8/signed-url', 'DOWNLOAD /workspace/files/d-8/download']),
    );
    expect(find.textContaining(_l.workspaceOpenFailed), findsOneWidget);
  });

  testWidgets('403 → "not open yet"; other errors → retry', (tester) async {
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(),
      overrides: workspacePreviewOverrides(
        api: WsFakeApi({'GET /workspace/tree': (_, _) => throw ApiError(403, message: "Ruxsat yo'q")}),
      ),
    );
    expect(find.text(_l.workspaceForbiddenTitle), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-upload')), findsNothing);
    await closeWsScreen(tester);

    var fail = true;
    final api = wsPreviewApi();
    api.routes['GET /workspace/tree'] = (_, _) {
      if (fail) throw ApiError(500);
      return wsPreviewTreeJson();
    };
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides(api: api));
    expect(find.text(_l.commonRetry), findsOneWidget);
    fail = false;
    await tester.tap(find.text(_l.commonRetry));
    await wsFrames(tester, 6);
    expect(find.byType(WsGridCell), findsWidgets);
  });

  testWidgets('file page: comments list and add; versions list and save with a note', (tester) async {
    final api = wsPreviewApi();
    api.routes['POST /workspace/files/d-1/comments'] = (b, _) => {
      'id': 'c-9',
      'text': (b! as Map)['text'],
      'author_name': 'Dilnoza Rahimova',
      'created_at': '2026-11-23T10:00:00Z',
    };
    api.routes['POST /workspace/files/d-1/versions'] = (b, _) => {
      'id': 'v-3',
      'version': 3,
      'note': (b! as Map)['note'],
      'created_at': '2026-11-23T10:05:00Z',
    };
    await pumpWsScreen(
      tester,
      const WorkspaceFileScreen(fileId: 'd-1'),
      overrides: workspacePreviewOverrides(api: api),
      height: 1400,
    );
    expect(find.text(_l.workspaceCommentsCount(2)), findsOneWidget);
    await tester.enterText(find.byType(TextField), "Majlisga asl nusxasini olib kelish");
    await wsFrames(tester, 2);
    await tester.tap(find.byKey(const ValueKey('ws-comment-add')));
    await wsFrames(tester, 6);
    expect(api.bodies['POST /workspace/files/d-1/comments'], {'text': 'Majlisga asl nusxasini olib kelish'});
    expect(find.text(_l.workspaceCommentsCount(3)), findsOneWidget);

    await tester.tap(find.text(_l.workspaceMenuVersions));
    await wsFrames(tester, 6);
    expect(find.text(_l.workspaceVersionNumber(2)), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('ws-version-add')));
    await tester.tap(find.byKey(const ValueKey('ws-version-add')));
    await wsFrames(tester, 4);
    await tester.enterText(find.byType(TextField).last, 'Sudga topshirilgan nusxa');
    await tester.tap(find.text(_l.commonSave));
    await wsFrames(tester, 6);
    expect(api.bodies['POST /workspace/files/d-1/versions'], {'note': 'Sudga topshirilgan nusxa'});
    expect(find.text(_l.workspaceVersionsCount(3)), findsOneWidget);
    expect(api.unexpected, isEmpty);
  });
}
