// «Fayllarim» — fayllarni papkalarga ko'chirish (2026-11-28, egasi: "fayllarni papkalar ichiga ko'chira olish"):
// bosib turib tanlash → «Ko'chirish», oynada «Yangi papka», faylni papka ustiga sudrab tashlash.
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_grid_cell.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';
import 'ws_test_app.dart';

final _l = lookupAppLocalizations(const Locale('uz'));

const _pdf = 'Sud qarori 12-11-2026.pdf';
const _jpg = 'IMG_20261121_093512.jpg';

Finder _cell(String name) => find.byWidgetPredicate((w) => w is WsGridCell && w.item.name == name);

Finder _name(String name) => find.text(WorkspaceNames.breakable(name));

Future<void> _longPress(WidgetTester tester, String name) async {
  await tester.ensureVisible(_cell(name));
  await wsFrames(tester, 2);
  await tester.longPress(_name(name));
  await wsFrames(tester, 4);
}

void main() {
  testWidgets('long press any file → selection with «Ko\'chirish» (no «Matnga o\'girish» for a PDF); moved with one '
      'message', (tester) async {
    final api = wsPreviewApi();
    api.routes['PATCH /workspace/files/d-8'] = (b, _) => {'id': 'd-8'};
    api.routes['PATCH /workspace/files/d-9'] = (b, _) => {'id': 'd-9'};
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides(api: api));

    await _longPress(tester, _pdf);
    expect(find.byKey(const ValueKey('ws-select-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-select-move')), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-stt-convert')), findsNothing, reason: 'a PDF is not audio');
    expect(find.text(_l.workspaceSttSelected(1)), findsOneWidget);
    await tester.tap(_name(_jpg));
    await wsFrames(tester, 2);
    expect(find.text(_l.workspaceSttSelected(2)), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ws-select-move')));
    await wsFrames(tester, 4);
    expect(find.text(_l.workspaceMoveTitle), findsOneWidget);
    // Tepada «Yangi papka»; joriy joy (eng yuqori daraja) ro'yxatda yo'q.
    expect(find.text(_l.workspaceMoveNewFolderHint), findsOneWidget);
    expect(find.text(_l.workspaceMoveTop), findsNothing);
    await tester.tap(find.text('Shartnomalar').last);
    await wsFrames(tester, 6);
    expect(api.bodies['PATCH /workspace/files/d-8'], {'folder_id': 'f-contracts'});
    expect(api.bodies['PATCH /workspace/files/d-9'], {'folder_id': 'f-contracts'});
    expect(find.text(_l.workspaceMovedMany(2)), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-select-bar')), findsNothing, reason: 'selection is cleared');
    expect(_cell(_pdf), findsNothing, reason: 'moved out of the top level');
    await closeWsScreen(tester);
  });

  testWidgets('«Yangi papka» in the move sheet: created here and the file goes into it', (tester) async {
    final api = wsPreviewApi();
    api.routes['POST /workspace/folders'] = (b, _) => {'id': 'n-1', 'name': (b! as Map)['name']};
    api.routes['PATCH /workspace/files/d-8'] = (b, _) => {'id': 'd-8'};
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides(api: api));

    final menu = find.descendant(of: _cell(_pdf), matching: find.byTooltip(_l.workspaceActions));
    await tester.ensureVisible(menu);
    await wsFrames(tester, 2);
    await tester.tap(menu);
    await wsFrames(tester, 4);
    await tester.tap(find.text(_l.workspaceMenuMove));
    await wsFrames(tester, 4);
    await tester.tap(find.text(_l.workspaceMoveNewFolderHint));
    await wsFrames(tester, 4);
    await tester.enterText(find.byType(TextField).last, 'Qarorlar');
    await tester.tap(find.text(_l.workspaceCreate));
    await wsFrames(tester, 6);
    expect((api.bodies['POST /workspace/folders']! as Map)['name'], 'Qarorlar');
    expect(api.bodies['PATCH /workspace/files/d-8'], {'folder_id': 'n-1'});
    expect(find.text(_l.workspaceMovedTo(_pdf, 'Qarorlar')), findsOneWidget);
    await closeWsScreen(tester);
  });

  testWidgets('drag a file onto a folder: it moves there; a long press without moving still selects', (tester) async {
    final api = wsPreviewApi();
    api.routes['PATCH /workspace/files/d-8'] = (b, _) => {'id': 'd-8'};
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: workspacePreviewOverrides(api: api));

    await tester.ensureVisible(_cell(_pdf));
    await wsFrames(tester, 2);
    final from = tester.getCenter(_name(_pdf));
    final to = tester.getCenter(_name('Shartnomalar'));
    final g = await tester.startGesture(from);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await g.moveBy(const Offset(0, -20));
    await tester.pump();
    await g.moveTo(to);
    await tester.pump();
    // Papka ustida — ramka bilan ajraladi.
    expect(
      tester.widget<WsGridCell>(_cell('Shartnomalar')).dropHover,
      isTrue,
      reason: 'the folder under the finger is highlighted',
    );
    await g.up();
    await wsFrames(tester, 6);
    expect(api.bodies['PATCH /workspace/files/d-8'], {'folder_id': 'f-contracts'});
    expect(find.text(_l.workspaceMovedTo(_pdf, 'Shartnomalar')), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-select-bar')), findsNothing, reason: 'a drag is not a selection');

    await _longPress(tester, _jpg);
    expect(find.byKey(const ValueKey('ws-select-bar')), findsOneWidget);
    await closeWsScreen(tester);
  });
}
