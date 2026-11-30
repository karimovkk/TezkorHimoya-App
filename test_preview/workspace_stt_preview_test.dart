// "Fayllar" — matnga o'girish (MOBILE STT 2026-11-23) ko'rinishlari →
// build/previews/ws_stt_*.png
//
//   flutter test test_preview/workspace_stt_preview_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_transcript_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_item_tile.dart';

import 'fakes/workspace_fakes.dart';
import 'fakes/workspace_stt_fakes.dart';
import 'preview_harness.dart';

const _folder = 'f-audio';

WorkspaceFile _ready() => WorkspaceFile.fromJson(
  wsAudioJson(
    'a-ready',
    'Ijara shartnomasi muhokamasi.m4a',
    folder: _folder,
    transcript: wsTranscriptJson(status: 'ready', jobId: 'j-r', duration: 84.4),
  ),
);

Finder _tile(String name) =>
    find.ancestor(of: find.text(WorkspaceNames.breakable(name)), matching: find.byType(WsItemTile));

void main() {
  setUpAll(loadPreviewFonts);

  AppLocalizations lookup(String lang) => lookupAppLocalizations(previewLocale(lang));

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget screen, {
    WsFakeApi? api,
    WsFakePicker? picker,
    WsFakeVoicePlatform? player,
    String lang = 'uz',
    bool dark = false,
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await savePreview(
      tester,
      name,
      screen,
      overrides: wsSttOverrides(
        api: api ?? wsSttApi(tree: wsSttTreeJson(folder: _folder)),
        picker: picker,
        player: player,
      ),
      lang: lang,
      dark: dark,
      size: size,
      textScale: textScale,
    );
  }

  testWidgets('files: badges, light and dark, other scripts', (tester) async {
    const page = WorkspaceScreen(folderId: _folder);
    await shot(tester, 'ws_stt_files', page);
    await shot(tester, 'ws_stt_files_dark', page, dark: true);
    await shot(tester, 'ws_stt_files_ru', page, lang: 'ru');
    await shot(tester, 'ws_stt_files_cyrl', page, lang: 'uz_Cyrl', size: const Size(375, 812));
    await shot(tester, 'ws_stt_files_320_x2', page, size: const Size(320, 700), textScale: 2);
  });

  testWidgets('selection, language sheet, 429', (tester) async {
    final l = lookup('uz');
    const page = WorkspaceScreen(folderId: _folder);
    await shot(tester, 'ws_stt_select', page);
    await tester.longPress(_tile("Mijoz bilan qo'ng'iroq 21-noyabr.m4a"));
    await captureCurrent(tester, 'ws_stt_select', frames: 2);
    await tester.tap(_tile('Dalolatnoma videosi.mov'));
    await captureCurrent(tester, 'ws_stt_select');
    await tester.tap(find.byKey(const ValueKey('ws-stt-convert')));
    await captureCurrent(tester, 'ws_stt_sheet');
    await tester.tap(find.text(l.workspaceSttLangRu));
    await captureCurrent(tester, 'ws_stt_sheet_ru_choice');

    final limited = wsSttApi(
      tree: wsSttTreeJson(folder: _folder),
      transcribe: (_) => throw ApiError(
        429,
        code: 'transcription_rate_limit',
        retryAfter: 300,
        data: {
          'detail': {'code': 'transcription_rate_limit', 'retry_after': 300},
        },
      ),
    );
    await shot(tester, 'ws_stt_sheet_429', page, api: limited);
    await tester.longPress(_tile("Mijoz bilan qo'ng'iroq 21-noyabr.m4a"));
    await captureCurrent(tester, 'ws_stt_sheet_429', frames: 2);
    await tester.tap(find.byKey(const ValueKey('ws-stt-convert')));
    await captureCurrent(tester, 'ws_stt_sheet_429', frames: 2);
    await tester.tap(find.widgetWithText(FilledButton, l.workspaceSttConvert).last);
    await captureCurrent(tester, 'ws_stt_sheet_429');
    Navigator.of(tester.element(find.text(l.workspaceSttLangTitle))).pop();
    await captureCurrent(tester, 'ws_stt_select_429');

    await shot(tester, 'ws_stt_sheet_dark', page, dark: true, lang: 'en');
    await tester.longPress(_tile("Mijoz bilan qo'ng'iroq 21-noyabr.m4a"));
    await captureCurrent(tester, 'ws_stt_sheet_dark', frames: 2);
    await tester.tap(find.byKey(const ValueKey('ws-stt-convert')));
    await captureCurrent(tester, 'ws_stt_sheet_dark');
  });

  testWidgets('after an upload: the offer card and a .caf explained', (tester) async {
    final api = wsSttApi(tree: wsSttTreeJson(folder: _folder));
    var n = 0;
    api.onUpload = (up, progress, cancel) async {
      n++;
      return wsAudioJson('up-$n', up.files['file']!, folder: _folder);
    };
    final picker = WsFakePicker(picked: [wsPicked('Ovozli eslatma.oga'), wsPicked('iPhone yozuvi.caf')]);
    const page = WorkspaceScreen(folderId: _folder);
    await shot(tester, 'ws_stt_offer', page, api: api, picker: picker);
    await tester.tap(find.byKey(const ValueKey('ws-upload')));
    await captureCurrent(tester, 'ws_stt_offer', frames: 2);
    await tester.tap(find.text(lookup('uz').workspaceUploadFiles));
    await captureCurrent(tester, 'ws_stt_offer');
  });

  testWidgets('text page: text, by time with the player, states', (tester) async {
    final l = lookup('uz');
    final page = WorkspaceTranscriptScreen(fileId: 'a-ready', file: _ready());
    await shot(tester, 'ws_stt_viewer_text', page);
    await tester.tap(find.text(l.workspaceSttTabTimes));
    await captureCurrent(tester, 'ws_stt_viewer_times');
    await shot(tester, 'ws_stt_viewer_text_dark', page, dark: true);

    final player = WsFakeVoicePlatform()..length = const Duration(milliseconds: 84400);
    await shot(tester, 'ws_stt_viewer_playing', page, player: player);
    await tester.tap(find.text(l.workspaceSttTabTimes));
    await captureCurrent(tester, 'ws_stt_viewer_playing', frames: 2);
    await tester.tap(find.text('0:21'));
    player.position = const Duration(milliseconds: 22500);
    await captureCurrent(tester, 'ws_stt_viewer_playing');

    await shot(tester, 'ws_stt_viewer_times_320_x2_ru', page, lang: 'ru', size: const Size(320, 700), textScale: 2);
    await tester.scrollUntilVisible(
      find.text(lookup('ru').workspaceSttTabTimes),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(lookup('ru').workspaceSttTabTimes));
    await captureCurrent(tester, 'ws_stt_viewer_times_320_x2_ru');

    await shot(tester, 'ws_stt_viewer_queued', const WorkspaceTranscriptScreen(fileId: 'a-queued'));
    await shot(tester, 'ws_stt_viewer_processing', const WorkspaceTranscriptScreen(fileId: 'a-proc'));
    await shot(tester, 'ws_stt_viewer_failed', const WorkspaceTranscriptScreen(fileId: 'a-failed'));
    await shot(tester, 'ws_stt_viewer_new', const WorkspaceTranscriptScreen(fileId: 'a-new'));
    await shot(
      tester,
      'ws_stt_viewer_nospeech',
      WorkspaceTranscriptScreen(fileId: 'a-ready', file: _ready()),
      api: wsSttApi(
        transcripts: {'a-ready': () => wsTranscriptJson(fileId: 'a-ready', status: 'ready', jobId: 'j-r', text: '')},
      ),
    );
  });
}
