import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_transcript_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_grid_cell.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_select_bar.dart';

import '../../../test_preview/fakes/workspace_stt_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'ws_test_app.dart';

// Matnga o'girish haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl / ru /
// en × tizim matni ×1 / ×1,3 / ×2, yorug' va qorong'i — holat belgilari,
// tanlash rejimi (sarlavha va pastki panel), matn sahifasi (matn, vaqt
// bo'yicha, holatlar) va til oynasi (oddiy va 429): hech narsa "…" bilan
// kesilmaydi, so'z o'rtasidan bo'linmaydi, toshmaydi; tugmalar ≥ 48 pt.

Finder _tile(String name) =>
    find.byWidgetPredicate((w) => w is WsGridCell && w.item.name == name);

WorkspaceFile _ready() => WorkspaceFile.fromJson(
  wsAudioJson(
    'a-ready',
    'Ijara shartnomasi muhokamasi.m4a',
    transcript: wsTranscriptJson(status: 'ready', jobId: 'j-r', duration: 84.4),
  ),
);

void main() {
  setUpAll(loadPreviewFonts);

  for (final width in wsWidths) {
    for (final lang in wsLangs) {
      for (final scale in wsScales) {
        final dark = (wsLangs.indexOf(lang) + wsScales.indexOf(scale)).isEven;
        testWidgets(
          'files with badges, selection, text page: nothing cut ($width pt, $lang, ×$scale${dark ? ', dark' : ''})',
          (tester) async {
            final l = lookupAppLocalizations(previewLocale(lang));
            await pumpWsScreen(
              tester,
              const WorkspaceScreen(),
              overrides: wsSttOverrides(),
              width: width,
              height: 3200 * scale,
              lang: lang,
              scale: scale,
              dark: dark,
            );
            expect(find.text(l.workspaceSttReady), findsOneWidget);
            expectWsWhole(tester, 'badges');
            expectWsTargets(tester, 'badges');

            await tester.longPress(_tile("Mijoz bilan qo'ng'iroq 21-noyabr.m4a"));
            await wsFrames(tester, 4);
            await tester.tap(_tile('Dalolatnoma videosi.mov'));
            await wsFrames(tester, 4);
            expect(find.byType(WsSelectBar), findsOneWidget);
            expect(find.text(l.workspaceSttSelected(2)), findsOneWidget);
            expectWsWhole(tester, 'selection');
            expectWsTargets(tester, 'selection');
            await closeWsScreen(tester);

            await pumpWsScreen(
              tester,
              WorkspaceTranscriptScreen(fileId: 'a-ready', file: _ready()),
              overrides: wsSttOverrides(),
              width: width,
              height: 2600 * scale,
              lang: lang,
              scale: scale,
              dark: dark,
            );
            expectWsWhole(tester, 'text page');
            expectWsTargets(tester, 'text page');
            await tester.tap(find.text(l.workspaceSttTabTimes));
            await wsFrames(tester, 3);
            expectWsWhole(tester, 'text page by time');
            await closeWsScreen(tester);
          },
        );
      }
    }
  }

  for (final width in [320.0, 430.0]) {
    for (final lang in wsLangs) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('states, language sheet and 429: nothing cut ($width pt, $lang, ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          for (final id in ['a-queued', 'a-failed', 'a-new', 'a-x']) {
            final api = wsSttApi(
              transcripts: {
                ...wsSttDefaultTranscripts(),
                'a-x': () => throw ApiError(404, code: 'file_not_found'),
              },
            );
            await pumpWsScreen(
              tester,
              WorkspaceTranscriptScreen(fileId: id),
              overrides: wsSttOverrides(api: api),
              width: width,
              height: 900 * scale,
              lang: lang,
              scale: scale,
            );
            expectWsWhole(tester, 'state $id');
            expectWsTargets(tester, 'state $id');
            await closeWsScreen(tester);
          }

          final api = wsSttApi(
            transcribe: (_) => throw ApiError(
              429,
              code: 'transcription_rate_limit',
              retryAfter: 300,
              data: {
                'detail': {'code': 'transcription_rate_limit', 'retry_after': 300},
              },
            ),
          );
          await pumpWsScreen(
            tester,
            const WorkspaceScreen(),
            overrides: wsSttOverrides(api: api),
            width: width,
            height: 1600 * scale,
            lang: lang,
            scale: scale,
          );
          await tester.longPress(_tile("Mijoz bilan qo'ng'iroq 21-noyabr.m4a"));
          await wsFrames(tester, 4);
          await tester.tap(find.byKey(const ValueKey('ws-stt-convert')));
          await wsFrames(tester, 6);
          expect(find.text(l.workspaceSttLangTitle), findsOneWidget);
          expectWsWhole(tester, 'language sheet');
          expectWsTargets(tester, 'language sheet');
          final confirm = find.widgetWithText(FilledButton, l.workspaceSttConvert).last;
          await tester.ensureVisible(confirm);
          await wsFrames(tester, 2);
          await tester.tap(confirm);
          await wsFrames(tester, 6);
          expectWsWhole(tester, 'language sheet 429');
          Navigator.of(tester.element(find.text(l.workspaceSttLangTitle))).pop();
          await wsFrames(tester, 4);
          expect(find.byKey(const ValueKey('ws-stt-limit')), findsOneWidget);
          expectWsWhole(tester, 'select bar 429');
          await closeWsScreen(tester);
        });
      }
    }
  }
}
