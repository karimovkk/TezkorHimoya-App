// "Fayllar" (advokat/yurist ish fayllari) ko'rinishlari → build/previews/workspace_*.png
//
//   flutter test test_preview/workspace_preview_test.dart
//
// 2026-11-24: «Mijozlar» va mijoz papkalari (o'z glifi va izohi), bo'sh
// holat — glifli karta, filtr — bitta qator; iPhone 11 Pro o'lchamida
// (375 × 812, xavfsiz hudud 44 / 34) `workspace_clients_*.png` va OLDIN /
// KEYIN taxtasi `workspace_before_after_root.png`.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_file_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_screen.dart';

import 'fakes/workspace_fakes.dart';
import 'preview_harness.dart';

void main() {
  setUpAll(loadPreviewFonts);

  AppLocalizations lookup(String lang) => lookupAppLocalizations(previewLocale(lang));

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget screen, {
    WsFakeApi? api,
    WsFakePicker? picker,
    String lang = 'uz',
    bool dark = false,
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    // Oldingi daraxt (va provayder holati) yopiladi — har rasm o'z ma'lumoti bilan.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await savePreview(
      tester,
      name,
      screen,
      overrides: workspacePreviewOverrides(api: api, picker: picker),
      lang: lang,
      dark: dark,
      size: size,
      textScale: textScale,
    );
  }

  testWidgets('root, light and dark', (tester) async {
    await shot(tester, 'workspace_root', const WorkspaceScreen());
    await shot(tester, 'workspace_root_dark', const WorkspaceScreen(), dark: true);
  });

  testWidgets('inside a folder: path bar', (tester) async {
    await shot(tester, 'workspace_folder', const WorkspaceScreen(folderId: 'f-court-2026'));
    await shot(tester, 'workspace_folder_deep_ru', const WorkspaceScreen(folderId: 'f-court-evidence'), lang: 'ru');
  });

  /// Filtr kapsulasi (qator bitta — kerak bo'lsa avval ko'rinadigan joyga suriladi).
  Future<void> pill(WidgetTester tester, String label) async {
    final f = find.descendant(of: find.byType(CapsuleFilterBar<WsFilter>), matching: find.text(label));
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
  }

  testWidgets('filters and search', (tester) async {
    final l = lookup('uz');
    await shot(tester, 'workspace_recent', const WorkspaceScreen());
    await pill(tester, l.workspaceFilterRecent);
    await captureCurrent(tester, 'workspace_recent');
    await pill(tester, l.workspaceFilterStarred);
    await captureCurrent(tester, 'workspace_starred');
    await pill(tester, l.commonAll);
    await tester.enterText(find.byType(TextField), 'shartnoma');
    await captureCurrent(tester, 'workspace_search');
    await tester.enterText(find.byType(TextField), 'yoq narsa');
    await captureCurrent(tester, 'workspace_search_empty');
  });

  testWidgets('sheets: upload, item menu, new folder, move, delete', (tester) async {
    final l = lookup('uz');
    await shot(tester, 'workspace_sheet_upload', const WorkspaceScreen());
    await tester.tap(find.byKey(const ValueKey('ws-upload')));
    await captureCurrent(tester, 'workspace_sheet_upload');
    Navigator.of(tester.element(find.text(l.workspaceUploadTitle))).pop();
    await captureCurrent(tester, 'workspace_sheet_upload_closed', frames: 2);

    await tester.tap(find.byTooltip(l.workspaceActions).last);
    await captureCurrent(tester, 'workspace_sheet_menu');
    await tester.tap(find.text(l.workspaceMenuMove));
    await captureCurrent(tester, 'workspace_sheet_move');
    Navigator.of(tester.element(find.text(l.workspaceMoveTitle))).pop();
    await captureCurrent(tester, 'workspace_sheet_move_closed', frames: 2);

    await tester.tap(find.byTooltip(l.workspaceActions).first);
    await captureCurrent(tester, 'workspace_sheet_menu_folder');
    await tester.tap(find.text(l.commonDelete));
    await captureCurrent(tester, 'workspace_sheet_delete');
    Navigator.of(tester.element(find.text(l.workspaceDeleteFolderLead))).pop();
    await captureCurrent(tester, 'workspace_sheet_delete_closed', frames: 2);

    await tester.tap(find.byKey(const ValueKey('ws-new-folder')));
    await captureCurrent(tester, 'workspace_sheet_new_folder');
  });

  testWidgets('upload queue: running and failed', (tester) async {
    final l = lookup('uz');
    final api = wsPreviewApi();
    final gate = Completer<Object?>();
    api.onUpload = (up, progress, cancel) {
      progress?.call(0.46);
      return gate.future;
    };
    final picker = WsFakePicker(
      picked: [wsPicked("Da'vo arizasi (yangi).pdf"), wsPicked('Guvoh ko\'rsatmasi.docx'), wsPicked('Video.exe')],
    );
    await shot(tester, 'workspace_uploading', const WorkspaceScreen(), api: api, picker: picker);
    await tester.tap(find.byKey(const ValueKey('ws-upload')));
    await captureCurrent(tester, 'workspace_uploading', frames: 2);
    await tester.tap(find.text(l.workspaceUploadFiles));
    await captureCurrent(tester, 'workspace_uploading');

    // Birinchisi — 413, ikkinchisi — internet yo'q, uchinchisi — taqiqlangan tur.
    api.onUpload = (up, progress, cancel) async => throw ApiError.network();
    gate.completeError(ApiError(413));
    await captureCurrent(tester, 'workspace_upload_failed');
  });

  testWidgets('empty, forbidden and error', (tester) async {
    await shot(
      tester,
      'workspace_empty',
      const WorkspaceScreen(),
      api: wsPreviewApi(tree: wsPreviewTreeJson(empty: true)),
    );
    await shot(
      tester,
      'workspace_forbidden',
      const WorkspaceScreen(),
      api: WsFakeApi({'GET /workspace/tree': (_, _) => throw ApiError(403, message: 'Ruxsat yo\'q')}),
    );
    await shot(
      tester,
      'workspace_error',
      const WorkspaceScreen(),
      api: WsFakeApi({'GET /workspace/tree': (_, _) => throw ApiError.network()}),
    );
    await shot(
      tester,
      'workspace_almost_full',
      const WorkspaceScreen(),
      api: wsPreviewApi(tree: wsPreviewTreeJson(usedMb: 960)),
    );
  });

  testWidgets('file details: comments and versions', (tester) async {
    await shot(tester, 'workspace_file_comments', const _FileDetails(focus: WsFileFocus.comments));
    await shot(tester, 'workspace_file_versions', const _FileDetails(focus: WsFileFocus.versions), dark: true);
  });

  testWidgets('narrow screen, large text, other scripts', (tester) async {
    await shot(
      tester,
      'workspace_320_x2_ru',
      const WorkspaceScreen(folderId: 'f-court-2026'),
      lang: 'ru',
      size: const Size(320, 700),
      textScale: 2,
    );
    await shot(tester, 'workspace_root_cyrl', const WorkspaceScreen(), lang: 'uz_Cyrl');
    await shot(tester, 'workspace_root_en', const WorkspaceScreen(), lang: 'en', size: const Size(375, 812));
    await shot(tester, 'workspace_case', const WorkspaceScreen(caseId: 'case-7'), lang: 'uz');
  });

  // ── 2026-11-24: mijoz papkalari va dizayn qoidalari (telefon ramkasida) ──
  const phone = Size(375, 812);
  void insets(WidgetTester tester) {
    final p = FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
    tester.view.padding = p;
    tester.view.viewPadding = p;
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
  }

  Map<String, dynamic> clientsTree() {
    final t = wsPreviewTreeJson();
    return {
      ...t,
      'folders': [
        ...t['folders'] as List,
        wsFolderJson('f-mijozlar', 'Mijozlar'),
        wsFolderJson('f-k', 'Karimova Dilfuza · TH-418205', parent: 'f-mijozlar'),
        wsFolderJson('f-s', 'Saidova Madina · 3F2A9C1E', parent: 'f-mijozlar'),
        wsFolderJson('f-t', 'Toshmatov Akmal · TH-402117', parent: 'f-mijozlar'),
      ],
      'files': [
        ...t['files'] as List,
        wsFileJson('k-1', 'Pasport nusxasi.pdf', folder: 'f-k', size: 420 * 1024),
        wsFileJson('k-2', 'Nikoh guvohnomasi.jpg', folder: 'f-k', size: 1800 * 1024),
      ],
    };
  }

  testWidgets('clients folders: «Mijozlar» in Fayllarim, inside it one folder per client (uz, ru, dark)', (
    tester,
  ) async {
    insets(tester);
    await shot(
      tester,
      'workspace_clients_root',
      const WorkspaceScreen(),
      api: wsPreviewApi(tree: clientsTree()),
      size: phone,
    );
    await shot(
      tester,
      'workspace_clients_folder',
      const WorkspaceScreen(folderId: 'f-mijozlar'),
      api: wsPreviewApi(tree: clientsTree()),
      size: phone,
    );
    await shot(
      tester,
      'workspace_clients_folder_ru',
      const WorkspaceScreen(folderId: 'f-mijozlar'),
      api: wsPreviewApi(tree: clientsTree()),
      size: phone,
      lang: 'ru',
    );
    await shot(
      tester,
      'workspace_clients_root_cyrl_dark',
      const WorkspaceScreen(),
      api: wsPreviewApi(tree: clientsTree()),
      size: phone,
      lang: 'uz_Cyrl',
      dark: true,
    );
  });

  testWidgets('empty results are glyph cards with one action; filter switches smoothly', (tester) async {
    final l = lookup('uz');
    insets(tester);
    final tree = wsPreviewTreeJson();
    for (final f in [...tree['folders'] as List, ...tree['files'] as List]) {
      (f as Map)['starred'] = false;
    }
    await shot(
      tester,
      'workspace_empty_starred',
      const WorkspaceScreen(),
      api: wsPreviewApi(tree: tree),
      size: phone,
    );
    await pill(tester, l.workspaceFilterStarred);
    await tester.pump(const Duration(milliseconds: 120));
    await captureCurrent(tester, 'workspace_switch_mid', frames: 0);
    await captureCurrent(tester, 'workspace_empty_starred');
    await shot(
      tester,
      'workspace_empty_root',
      const WorkspaceScreen(),
      api: wsPreviewApi(tree: wsPreviewTreeJson(empty: true)),
      size: phone,
    );
  });

  testWidgets('before / after: Fayllarim root', (tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    Widget pane(String label, String path) => Expanded(
      child: Column(
        children: [
          Text(label),
          const SizedBox(height: 8),
          Expanded(
            child: File(path).existsSync()
                ? Image.memory(File(path).readAsBytesSync(), fit: BoxFit.contain, alignment: Alignment.topCenter)
                : const SizedBox(),
          ),
        ],
      ),
    );
    await savePreview(
      tester,
      'workspace_before_after_root',
      ColoredBox(
        color: const Color(0xFFE9ECF2),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              pane('Oldin', 'build/previews/before_2026_11_24/workspace_root.png'),
              const SizedBox(width: 16),
              pane('Keyin', 'build/previews/workspace_clients_root.png'),
            ],
          ),
        ),
      ),
      size: const Size(860, 1000),
    );
  });
}

/// Fayl haqida sahifasi: daraxt avval yuklanadi (Fayllar ro'yxatidan ochilgandek).
class _FileDetails extends StatelessWidget {
  const _FileDetails({required this.focus});

  final WsFileFocus focus;

  @override
  Widget build(BuildContext context) => WorkspaceFileScreen(fileId: 'd-1', focus: focus);
}
