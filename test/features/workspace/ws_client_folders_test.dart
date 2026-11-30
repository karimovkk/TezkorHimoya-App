import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folder_memory.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folders.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_empty_card.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_grid_cell.dart';

import '../../../test_preview/fakes/seller_clients_fakes.dart' show ClientsSellerSession;
import '../../../test_preview/fakes/workspace_fakes.dart';
import 'ws_test_app.dart';

// "Fayllarim" (2026-11-24): kirishda «Hammasi», filtr — bitta qator, bo'sh
// natija — glifli karta va qaytish amali; «Mijozlar» va mijoz papkalari —
// o'z glifi va izohi; ildiz ochilganda yangi mijozlarga papka (fonda) va
// daraxt jim yangilanadi.

final _l = lookupAppLocalizations(const Locale('uz'));

WsGridCell _tile(WidgetTester tester, String id) =>
    tester.widgetList<WsGridCell>(find.byType(WsGridCell)).firstWhere((t) => t.item.id == id);

/// Mijoz papkalari bor daraxt.
Map<String, dynamic> _treeWithClients() {
  final t = wsPreviewTreeJson();
  return {
    ...t,
    'folders': [
      ...t['folders'] as List,
      wsFolderJson('f-mijozlar', 'Mijozlar'),
      wsFolderJson('f-k', 'Karimova Dilfuza · TH-418205', parent: 'f-mijozlar'),
    ],
  };
}

List<Override> _folderOverrides(MemoryClientFolderMemory memory) => [
  sessionProvider.overrideWith(ClientsSellerSession.new),
  clientFolderSyncEnabledProvider.overrideWithValue(true),
  clientFolderDebounceProvider.overrideWithValue(Duration.zero),
  clientFolderMemoryProvider.overrideWithValue(memory),
];

void main() {
  testWidgets('on entry «Hammasi» is selected; the filter row is one row', (tester) async {
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides(), width: 320);
    final bar = tester.widget<CapsuleFilterBar<WsFilter>>(find.byType(CapsuleFilterBar<WsFilter>));
    expect(bar.value, WsFilter.all);
    expect(bar.items.first.value, WsFilter.all);
    final tops = {
      for (final e
          in find.descendant(of: find.byType(CapsuleFilterBar<WsFilter>), matching: find.byType(InkWell)).evaluate())
        (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy.round(),
    };
    expect(tops, hasLength(1));
    await closeWsScreen(tester);
  });

  testWidgets('empty filter result: a glyph card whose action goes back to «Hammasi»', (tester) async {
    final tree = wsPreviewTreeJson();
    for (final f in [...tree['folders'] as List, ...tree['files'] as List]) {
      (f as Map)['starred'] = false;
    }
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(),
      overrides: workspacePreviewOverrides(api: wsPreviewApi(tree: tree)),
    );
    final pill = find.descendant(
      of: find.byType(CapsuleFilterBar<WsFilter>),
      matching: find.text(_l.workspaceFilterStarred),
    );
    await tester.ensureVisible(pill);
    await wsFrames(tester, 2);
    await tester.tap(pill);
    await wsFrames(tester);
    expect(find.byType(WsEmptyCard), findsOneWidget);
    expect(find.text(_l.workspaceStarredEmpty), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ws-empty-action')));
    await wsFrames(tester);
    expect(tester.widget<CapsuleFilterBar<WsFilter>>(find.byType(CapsuleFilterBar<WsFilter>)).value, WsFilter.all);
    expect(find.byType(WsEmptyCard), findsNothing);
    await closeWsScreen(tester);
  });

  testWidgets('«Mijozlar» gets the group glyph and its note; client folders — the person glyph', (tester) async {
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(),
      overrides: workspacePreviewOverrides(api: wsPreviewApi(tree: _treeWithClients())),
    );
    final root = _tile(tester, 'f-mijozlar');
    expect(
      tester.widgetList<WsGridCell>(find.byType(WsGridCell)).first.item.id,
      'f-mijozlar',
      reason: '«Mijozlar» is the first folder',
    );
    expect(root.badge, AppIcons.group);
    expect(root.tag, _l.workspaceClientsRootTag);
    expect(_tile(tester, 'f-court').badge, isNull, reason: 'ordinary folders keep the folder glyph');
    await tester.tap(find.text('Mijozlar'));
    await wsFrames(tester, 6);
    final client = _tile(tester, 'f-k');
    expect(client.badge, AppIcons.person);
    expect(client.tag, _l.workspaceClientFolderTag);
    await closeWsScreen(tester);
  });

  testWidgets('root opens: new clients get folders in the background and the list refreshes quietly', (tester) async {
    final tree = wsPreviewTreeJson();
    final folders = tree['folders'] as List;
    final api = wsPreviewApi(tree: tree);
    var n = 0;
    api.routes['GET /lawyers/me/clients'] = (_, _) => {
      'items': [
        {'id': 'c1', 'name': 'Karimova Dilfuza', 'lexgo_id': 'TH-418205', 'orders_count': 2},
      ],
    };
    api.routes['POST /workspace/folders'] = (body, _) {
      final b = body! as Map;
      final f = wsFolderJson('new-${++n}', b['name'] as String, parent: '${b['parent_id'] ?? ''}');
      folders.add(f);
      return f;
    };
    final memory = MemoryClientFolderMemory();
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(),
      overrides: [
        ...workspacePreviewOverrides(api: api),
        ..._folderOverrides(memory),
      ],
    );
    await wsFrames(tester, 6);
    expect(api.count('POST /workspace/folders'), 2);
    expect(api.count('GET /workspace/tree'), 2, reason: 'the open tree is reused, then one quiet refresh');
    expect(_tile(tester, 'new-1').badge, AppIcons.group);
    expect(api.unexpected, isEmpty);
    await closeWsScreen(tester);

    // Ichki papka sahifasi — tekshirmaydi.
    final api2 = wsPreviewApi();
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(folderId: 'f-court'),
      overrides: [
        ...workspacePreviewOverrides(api: api2),
        ..._folderOverrides(MemoryClientFolderMemory()),
      ],
    );
    await wsFrames(tester, 4);
    expect(api2.calls.where((c) => c.contains('/lawyers/') || c.startsWith('POST')), isEmpty);
    await closeWsScreen(tester);
  });
}
