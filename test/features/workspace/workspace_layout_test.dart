import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_file_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_grid_cell.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'ws_test_app.dart';

// "Fayllar" haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl / ru / en ×
// tizim matni ×1 / ×1,3 / ×2, yorug' va qorong'i tema — hech narsa "…" bilan
// kesilmaydi, so'z o'rtasidan bo'linmaydi, toshmaydi; tugmalar ≥ 48 pt.
// Oynalar (amallar, yuklash, yangi papka, o'chirish) — chekka o'lchamlarda.

void main() {
  setUpAll(loadPreviewFonts);

  for (final width in wsWidths) {
    for (final lang in wsLangs) {
      for (final scale in wsScales) {
        final dark = (wsLangs.indexOf(lang) + wsScales.indexOf(scale)).isOdd;
        testWidgets('root, folder and file page: nothing cut ($width pt, $lang, ×$scale${dark ? ', dark' : ''})', (
          tester,
        ) async {
          final api = wsPreviewApi();
          await pumpWsScreen(
            tester,
            const WorkspaceScreen(),
            overrides: workspacePreviewOverrides(api: api),
            width: width,
            height: 1700 * scale,
            lang: lang,
            scale: scale,
            dark: dark,
          );
          expect(find.byType(WsGridCell), findsNWidgets(5));
          expectWsWhole(tester, 'root');
          expectWsTargets(tester, 'root');
          await closeWsScreen(tester);

          await pumpWsScreen(
            tester,
            const WorkspaceScreen(folderId: 'f-court-evidence'),
            overrides: workspacePreviewOverrides(api: wsPreviewApi()),
            width: width,
            height: 1200 * scale,
            lang: lang,
            scale: scale,
            dark: dark,
          );
          expectWsWhole(tester, 'folder');
          await closeWsScreen(tester);

          await pumpWsScreen(
            tester,
            const WorkspaceFileScreen(fileId: 'd-1'),
            overrides: workspacePreviewOverrides(api: wsPreviewApi()),
            width: width,
            height: 2000 * scale,
            lang: lang,
            scale: scale,
            dark: dark,
          );
          expectWsWhole(tester, 'file page');
          expectWsTargets(tester, 'file page');
          await closeWsScreen(tester);
        });
      }
    }
  }

  for (final width in [320.0, 430.0]) {
    for (final lang in wsLangs) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('sheets: nothing cut ($width pt, $lang, ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          await pumpWsScreen(
            tester,
            const WorkspaceScreen(),
            overrides: workspacePreviewOverrides(),
            width: width,
            height: 1700 * scale,
            lang: lang,
            scale: scale,
          );
          Future<void> close() async {
            Navigator.of(tester.element(find.byType(BottomSheet))).pop();
            await wsFrames(tester, 6);
          }

          await tester.tap(find.byTooltip(l.workspaceActions).last);
          await wsFrames(tester, 6);
          expectWsWhole(tester, 'file menu');
          await close();

          await tester.tap(find.byKey(const ValueKey('ws-upload')));
          await wsFrames(tester, 6);
          expectWsWhole(tester, 'upload sheet');
          await close();

          await tester.tap(find.byKey(const ValueKey('ws-new-folder')));
          await wsFrames(tester, 6);
          expectWsWhole(tester, 'new folder sheet');
          await close();

          await tester.tap(find.byTooltip(l.workspaceActions).first);
          await wsFrames(tester, 6);
          await tester.tap(find.text(l.commonDelete));
          await wsFrames(tester, 6);
          expectWsWhole(tester, 'delete sheet');
          await close();
          await closeWsScreen(tester);
        });
      }
    }
  }
}
