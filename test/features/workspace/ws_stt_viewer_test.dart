import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_transcript_screen.dart';

import '../../../test_preview/fakes/workspace_stt_fakes.dart';
import 'ws_test_app.dart';

// "Yozuv matni" (MOBILE STT 2026-11-23 §6 "Transcript viewer"): ochilganda
// GET, belgilanadigan matn, "Matn | Vaqt bo'yicha", nusxa, vaqt belgisi
// bosilsa pleer o'sha joyga o'tadi, "Nutq topilmadi", avtomatik yozuv,
// navbat → hodisa bilan tayyor, xato → qayta urinish, so'ralmagan → oyna,
// 404/403.

final _l = lookupAppLocalizations(const Locale('uz'));

WorkspaceFile _ready() => WorkspaceFile.fromJson(
  wsAudioJson(
    'a-ready',
    'Ijara shartnomasi muhokamasi.m4a',
    transcript: wsTranscriptJson(status: 'ready', jobId: 'j-r', duration: 84.4),
  ),
);

void main() {
  testWidgets('ready: text first, then by time; copy puts the whole text on the clipboard', (tester) async {
    final api = wsSttApi();
    String? clip;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clip = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpWsScreen(
      tester,
      WorkspaceTranscriptScreen(fileId: 'a-ready', file: _ready()),
      overrides: wsSttOverrides(api: api),
      height: 2000,
    );
    expect(api.count('GET /workspace/files/a-ready/transcript'), 1, reason: 'loaded when the page opens');
    expect(find.text(_l.workspaceSttMachine), findsOneWidget);
    expect(find.textContaining(_l.workspaceSttLangNameUz), findsOneWidget);
    expect(find.textContaining('1:24'), findsWidgets, reason: 'duration (meta line and player)');
    expect(find.textContaining('Shartnoma loyihasini'), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-stt-player')), findsOneWidget);

    await tester.tap(find.text(_l.workspaceSttTabTimes));
    await wsFrames(tester, 2);
    expect(find.text('0:00'), findsOneWidget);
    expect(find.text('0:04'), findsOneWidget);
    expect(find.text("Shartnoma loyihasini ko'rib chiqdim."), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ws-stt-copy')));
    await wsFrames(tester, 2);
    expect(clip, wsSampleText);
    expect(find.text(_l.workspaceSttCopied), findsOneWidget);
    await closeWsScreen(tester);
  });

  testWidgets('tap a time: the player loads the file and jumps there; the segment is marked', (tester) async {
    final semantics = tester.ensureSemantics();
    final player = WsFakeVoicePlatform()..length = const Duration(milliseconds: 84400);
    final api = wsSttApi();
    await pumpWsScreen(
      tester,
      WorkspaceTranscriptScreen(fileId: 'a-ready', file: _ready()),
      overrides: wsSttOverrides(api: api, player: player),
      height: 2000,
    );
    await tester.tap(find.text(_l.workspaceSttTabTimes));
    await wsFrames(tester, 2);
    // Ekran o'quvchi: "0:21 dan tinglash" va bo'lak matni bitta tugunda.
    expect(tester.getSemantics(find.text('0:21')).label, startsWith(_l.workspaceSttSeek('0:21')));
    await tester.tap(find.text('0:21'));
    await wsFrames(tester, 6);
    expect(api.calls, contains('DOWNLOAD /workspace/files/a-ready/download'), reason: 'Bearer download, own host');
    expect(player.calls, containsAllInOrder(['load m4a', 'seek 21', 'play']));
    // Joriy bo'lak (21,5 — 24,0) ajralib turadi.
    player.position = const Duration(milliseconds: 22000);
    await tester.pump(const Duration(milliseconds: 300));
    await wsFrames(tester, 2);
    final row = find.ancestor(of: find.text('Buni tuzatish kerak.'), matching: find.byType(DecoratedBox)).first;
    final box = tester.widget<DecoratedBox>(row).decoration as BoxDecoration;
    expect(box.color, isNotNull);
    await closeWsScreen(tester);
    expect(player.calls.last, 'release', reason: 'leaving the page stops the sound');
    semantics.dispose();
  });

  testWidgets('ready but empty: "No speech detected"; no copy or share', (tester) async {
    final api = wsSttApi(
      transcripts: {'a-ready': () => wsTranscriptJson(fileId: 'a-ready', status: 'ready', jobId: 'j-r', text: '')},
    );
    await pumpWsScreen(
      tester,
      WorkspaceTranscriptScreen(fileId: 'a-ready', file: _ready()),
      overrides: wsSttOverrides(api: api),
    );
    expect(find.text(_l.workspaceSttNoSpeech), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-stt-copy')), findsNothing);
    await closeWsScreen(tester);
  });

  testWidgets('queued: status and hint; the event turns it into text without a reload', (tester) async {
    final api = wsSttApi();
    final socket = WsSttSocket(api);
    await pumpWsScreen(
      tester,
      const WorkspaceTranscriptScreen(fileId: 'a-queued'),
      overrides: wsSttOverrides(api: api, socket: socket),
    );
    expect(find.text(_l.workspaceSttQueuedTitle), findsOneWidget);
    expect(find.text(_l.workspaceSttHint), findsOneWidget);
    socket.frames.add({
      'event': 'workspace.file_transcript_updated',
      'file_id': 'a-queued',
      'file_name': 'Sud majlisi yozuvi.mp3',
      'status': 'ready',
      'text': "Majlis 10:00 da boshlandi. Sudya ishni ko'rib chiqdi.",
      'lang': 'uz_latn',
      'segments': <Object>[],
      'job_id': 'j-q',
      'error_code': '',
      'completed_at': '2026-11-23T10:20:00Z',
      'retry_after': null,
    });
    await wsFrames(tester, 3);
    expect(find.textContaining('Majlis 10:00 da boshlandi.'), findsOneWidget);
    expect(find.text(_l.workspaceSttTabTimes), findsNothing, reason: 'no segments → text only');
    expect(
      find.text(WorkspaceNames.breakable('Sud majlisi yozuvi.mp3')),
      findsOneWidget,
      reason: 'name from the event',
    );
    await closeWsScreen(tester);
  });

  testWidgets('failed: reason and retry; not requested: convert opens the language sheet', (tester) async {
    final api = wsSttApi();
    await pumpWsScreen(
      tester,
      const WorkspaceTranscriptScreen(fileId: 'a-failed'),
      overrides: wsSttOverrides(api: api),
    );
    expect(find.text(_l.workspaceSttFailedTitle), findsOneWidget);
    expect(find.text(_l.workspaceSttErrUnreadable), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ws-stt-viewer-retry')));
    await wsFrames(tester, 4);
    expect(api.bodies['POST /workspace/files/transcribe'], {
      'file_ids': ['a-failed'],
      'language': 'auto',
    });
    expect(find.text(_l.workspaceSttQueuedTitle), findsOneWidget);
    await closeWsScreen(tester);

    await pumpWsScreen(tester, const WorkspaceTranscriptScreen(fileId: 'a-new'), overrides: wsSttOverrides());
    expect(find.text(_l.workspaceSttNotRequested), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ws-stt-viewer-convert')));
    await wsFrames(tester, 6);
    expect(find.text(_l.workspaceSttSheetLead(1)), findsOneWidget);
    await closeWsScreen(tester);
  });

  testWidgets('404 → not found; 403 → locked; other errors → retry', (tester) async {
    for (final (error, text) in [
      (ApiError(404, code: 'file_not_found'), _l.workspaceSttFileNotFound),
      (ApiError(403, message: 'Workspace faqat advokat va yuristlar uchun'), _l.workspaceSttForbidden),
      (ApiError.network(), _l.commonRetry),
    ]) {
      final api = wsSttApi(transcripts: {'a-x': () => throw error});
      await pumpWsScreen(
        tester,
        const WorkspaceTranscriptScreen(fileId: 'a-x'),
        overrides: wsSttOverrides(api: api),
      );
      expect(find.text(text), findsOneWidget, reason: '$error');
      await closeWsScreen(tester);
    }
  });
}
