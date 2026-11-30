import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_file_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/workspace_transcript_screen.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_grid_cell.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_select_bar.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';
import '../../../test_preview/fakes/workspace_stt_fakes.dart';
import 'ws_test_app.dart';

// "Fayllar" — matnga o'girish (MOBILE STT 2026-11-23 §6 "Files screen"):
// holat belgilari, bosib turib tanlash (≤ 20, audio bo'lmaganlar xira), til
// oynasi va so'rov tanasi, 415 "Audio emas", 429 sanog'i, xatoni qayta urinish,
// "Matn tayyor ›" → matn sahifasi, "⋮" amallari, mijoz va tasdiqlanmagan
// hisobda — hech narsa; yuklash: `.oga` → `.ogg`, `.caf` — sababi, taklif.

final _l = lookupAppLocalizations(const Locale('uz'));

Finder _tile(String name) => find.byWidgetPredicate((w) => w is WsGridCell && w.item.name == name);

WsGridCell _tileOf(WidgetTester tester, String id) =>
    tester.widgetList<WsGridCell>(find.byType(WsGridCell)).firstWhere((t) => t.item.id == id);

Future<void> _longPress(WidgetTester tester, String name) async {
  await tester.ensureVisible(_tile(name));
  await wsFrames(tester, 2);
  await tester.longPress(_tile(name));
  await wsFrames(tester, 4);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await wsFrames(tester, 2);
  await tester.tap(f);
  await wsFrames(tester, 4);
}

void main() {
  testWidgets('badges: queued, converting, text ready, failed with retry; none for new and PDFs', (tester) async {
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: wsSttOverrides(), height: 2400);
    expect(
      find.descendant(of: _tile('Sud majlisi yozuvi.mp3'), matching: find.text(_l.workspaceSttQueued)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _tile('Guvoh suhbati.amr'), matching: find.text(_l.workspaceSttProcessing)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _tile('Ijara shartnomasi muhokamasi.m4a'), matching: find.text(_l.workspaceSttReady)),
      findsOneWidget,
    );
    final failed = _tile('Ovozli xabar (buzilgan).ogg');
    expect(find.descendant(of: failed, matching: find.text(_l.workspaceSttFailed)), findsOneWidget);
    expect(find.descendant(of: failed, matching: find.text(_l.workspaceSttErrUnreadable)), findsOneWidget);
    expect(find.descendant(of: failed, matching: find.text(_l.commonRetry)), findsOneWidget);
    for (final quiet in [
      "Mijoz bilan qo'ng'iroq 21-noyabr.m4a",
      'Dalolatnoma videosi.mov',
      'Sud qarori 12-11-2026.pdf',
    ]) {
      expect(_tileOf(tester, _idOf(tester, quiet)).footer, isNull, reason: quiet);
    }
    await closeWsScreen(tester);
  });

  testWidgets('long press starts selection; folders dim; empty selection ends it; back clears it', (tester) async {
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: wsSttOverrides(), height: 2400);
    await _longPress(tester, "Mijoz bilan qo'ng'iroq 21-noyabr.m4a");
    expect(find.text(_l.workspaceSttSelected(1)), findsOneWidget);
    expect(find.byType(WsSelectBar), findsOneWidget);
    final scansLock = find.ancestor(of: find.byKey(const ValueKey('ws-scans')), matching: find.byType(IgnorePointer));
    expect(tester.widget<IgnorePointer>(scansLock.first).ignoring, isTrue, reason: 'scans folder dims while selecting');
    expect(_tileOf(tester, 'a-new').selected, isTrue);
    // 2026-11-28: har qanday fayl tanlanadi (ko'chirish uchun); papka — yo'q.
    expect(_tileOf(tester, 'd-8').onOpen, isNotNull, reason: 'a PDF can be selected to move it');
    expect(_tileOf(tester, 'f-court').onOpen, isNull, reason: 'a folder cannot be selected');
    expect(find.byKey(const ValueKey('ws-stt-convert')), findsOneWidget, reason: 'audio only → convert is offered');
    expect(find.byTooltip(_l.workspaceActions), findsNothing, reason: 'no ⋮ while selecting');

    await _tap(tester, _tile('Dalolatnoma videosi.mov'));
    expect(find.text(_l.workspaceSttSelected(2)), findsOneWidget);
    await _tap(tester, _tile('Dalolatnoma videosi.mov'));
    await _tap(tester, _tile("Mijoz bilan qo'ng'iroq 21-noyabr.m4a"));
    expect(find.byType(WsSelectBar), findsNothing, reason: 'nothing selected → normal page');

    await _longPress(tester, "Mijoz bilan qo'ng'iroq 21-noyabr.m4a");
    final pop = tester.state<NavigatorState>(find.byType(Navigator).first);
    await pop.maybePop();
    await wsFrames(tester, 4);
    expect(find.byType(WsSelectBar), findsNothing, reason: 'system back clears the selection');
    expect(find.byType(WorkspaceScreen), findsOneWidget);

    // PDF'ni bosib turish — ham tanlash (ko'chirish); audio bilan aralash — «Matnga o'girish» yo'q.
    await _longPress(tester, 'Sud qarori 12-11-2026.pdf');
    expect(find.byType(WsSelectBar), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-select-move')), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-stt-convert')), findsNothing, reason: 'a PDF is in the selection');
    await closeWsScreen(tester);
  });

  testWidgets('convert: language sheet → POST with ids and language → queued badges and a short message', (
    tester,
  ) async {
    final api = wsSttApi();
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: wsSttOverrides(api: api), height: 2400);
    await _longPress(tester, "Mijoz bilan qo'ng'iroq 21-noyabr.m4a");
    await _tap(tester, _tile('Dalolatnoma videosi.mov'));
    await tester.tap(find.byKey(const ValueKey('ws-stt-convert')));
    await wsFrames(tester, 6);
    expect(find.text(_l.workspaceSttSheetLead(2)), findsOneWidget);
    expect(find.text(_l.workspaceSttLangRuHint), findsOneWidget);
    expect(find.text(_l.workspaceSttHint), findsOneWidget);
    await tester.tap(find.text(_l.workspaceSttLangRu));
    await wsFrames(tester, 2);
    await tester.tap(find.widgetWithText(FilledButton, _l.workspaceSttConvert).last);
    await wsFrames(tester, 8);
    expect(api.bodies['POST /workspace/files/transcribe'], {
      'file_ids': ['a-new', 'a-video'],
      'language': 'ru',
    });
    expect(find.text(_l.workspaceSttSent(2)), findsOneWidget);
    expect(find.byType(WsSelectBar), findsNothing);
    expect(
      find.descendant(of: _tile('Dalolatnoma videosi.mov'), matching: find.text(_l.workspaceSttQueued)),
      findsOneWidget,
    );
    expect(api.unexpected.where((c) => c.contains('transcri')), isEmpty);
    await closeWsScreen(tester);
  });

  testWidgets('415: the listed file says "Not audio", the rest goes out', (tester) async {
    var posts = 0;
    final api = wsSttApi(
      transcribe: (body) {
        posts++;
        if (posts == 1) {
          throw ApiError(
            415,
            code: 'audio_file_required',
            data: {
              'detail': {
                'code': 'audio_file_required',
                'file_ids': ['a-video'],
              },
            },
          );
        }
        return {
          'items': [wsTranscriptJson(fileId: 'a-new', status: 'queued', jobId: 'j-2')],
          'queued': 1,
        };
      },
    );
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: wsSttOverrides(api: api), height: 2400);
    await _longPress(tester, "Mijoz bilan qo'ng'iroq 21-noyabr.m4a");
    await _tap(tester, _tile('Dalolatnoma videosi.mov'));
    await tester.tap(find.byKey(const ValueKey('ws-stt-convert')));
    await wsFrames(tester, 6);
    await tester.tap(find.widgetWithText(FilledButton, _l.workspaceSttConvert).last);
    await wsFrames(tester, 8);
    expect(posts, 2);
    expect(find.text('${_l.workspaceSttSent(1)} ${_l.workspaceSttSkipped(1)}'), findsOneWidget);
    expect(
      find.descendant(of: _tile('Dalolatnoma videosi.mov'), matching: find.text(_l.workspaceSttNotAudio)),
      findsOneWidget,
    );
    // "Audio emas" — ko'chirish uchun tanlanadi, lekin matnga o'girish taklif qilinmaydi.
    await _longPress(tester, 'Dalolatnoma videosi.mov');
    expect(find.byType(WsSelectBar), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-stt-convert')), findsNothing);
    await closeWsScreen(tester);
  });

  testWidgets('429: the sheet counts down; the bar keeps the button off until the time is up', (tester) async {
    final api = wsSttApi(
      transcribe: (_) => throw ApiError(
        429,
        code: 'transcription_rate_limit',
        retryAfter: 2,
        data: {
          'detail': {'code': 'transcription_rate_limit', 'retry_after': 2, 'limit_per_hour': 60},
        },
      ),
    );
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: wsSttOverrides(api: api), height: 2400);
    await _longPress(tester, "Mijoz bilan qo'ng'iroq 21-noyabr.m4a");
    await tester.tap(find.byKey(const ValueKey('ws-stt-convert')));
    await wsFrames(tester, 6);
    await tester.tap(find.widgetWithText(FilledButton, _l.workspaceSttConvert).last);
    await wsFrames(tester, 6);
    expect(find.textContaining(_l.workspaceSttRateText), findsWidgets, reason: 'in the sheet and the bar behind it');
    expect(find.textContaining(RegExp(r'0:0[12]\sdan keyin')), findsOneWidget, reason: 'seconds left in the sheet');
    final confirm = tester.widget<FilledButton>(find.widgetWithText(FilledButton, _l.workspaceSttConvert).last);
    expect(confirm.onPressed, isNull);
    Navigator.of(tester.element(find.text(_l.workspaceSttLangTitle))).pop();
    await wsFrames(tester, 4);
    expect(find.byKey(const ValueKey('ws-stt-limit')), findsOneWidget);
    final convert = find.byKey(const ValueKey('ws-stt-convert'));
    expect(
      tester.widget<FilledButton>(find.descendant(of: convert, matching: find.byType(FilledButton))).onPressed,
      isNull,
    );
    // Sanoq haqiqiy soat bilan (DateTime.now) — 2 soniya kutiladi.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2200)));
    await tester.pump(const Duration(seconds: 1));
    await wsFrames(tester, 2);
    expect(find.byKey(const ValueKey('ws-stt-limit')), findsNothing);
    expect(
      tester.widget<FilledButton>(find.descendant(of: convert, matching: find.byType(FilledButton))).onPressed,
      isNotNull,
    );
    expect(api.count('POST /workspace/files/transcribe'), 1);
    await closeWsScreen(tester);
  });

  testWidgets('failed → retry sends the same file again; ready → the text page', (tester) async {
    final api = wsSttApi();
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: wsSttOverrides(api: api), height: 2400);
    await _tap(tester, find.descendant(of: _tile('Ovozli xabar (buzilgan).ogg'), matching: find.text(_l.commonRetry)));
    await wsFrames(tester, 4);
    expect(api.bodies['POST /workspace/files/transcribe'], {
      'file_ids': ['a-failed'],
      'language': 'auto',
    });
    expect(
      find.descendant(of: _tile('Ovozli xabar (buzilgan).ogg'), matching: find.text(_l.workspaceSttQueued)),
      findsOneWidget,
    );

    await _tap(tester, find.byKey(const ValueKey('ws-stt-open')));
    await wsFrames(tester, 6);
    expect(find.byType(WorkspaceTranscriptScreen), findsOneWidget);
    expect(find.textContaining('Assalomu alaykum, Dilnoza opa.'), findsWidgets);
    await closeWsScreen(tester);
  });

  testWidgets('⋮: convert for new and failed files, view for ready and active ones', (tester) async {
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: wsSttOverrides(), height: 2400);
    Future<void> menu(String name) async {
      final button = find.descendant(of: _tile(name), matching: find.byTooltip(_l.workspaceActions));
      await _tap(tester, button);
    }

    await menu("Mijoz bilan qo'ng'iroq 21-noyabr.m4a");
    expect(find.text(_l.workspaceSttConvert), findsOneWidget);
    expect(find.text(_l.workspaceSttMenuView), findsNothing);
    await tester.tap(find.text(_l.workspaceSttConvert));
    await wsFrames(tester, 6);
    expect(find.text(_l.workspaceSttSheetLead(1)), findsOneWidget, reason: 'the language sheet for one file');
    Navigator.of(tester.element(find.text(_l.workspaceSttLangTitle))).pop();
    await wsFrames(tester, 4);

    await menu('Sud majlisi yozuvi.mp3');
    expect(find.text(_l.workspaceSttMenuView), findsOneWidget);
    expect(find.text(_l.workspaceSttConvert), findsNothing);
    await tester.tap(find.text(_l.workspaceSttMenuView));
    await wsFrames(tester, 6);
    expect(find.text(_l.workspaceSttQueuedTitle), findsOneWidget);
    await closeWsScreen(tester);
  });

  testWidgets('20 at a time: "select all" stops at 20 and says so', (tester) async {
    final api = wsSttApi(
      tree: wsSttTreeJson(
        audio: [for (var i = 0; i < 24; i++) wsAudioJson('m-$i', 'Yozuv ${i.toString().padLeft(2, '0')}.m4a')],
      ),
    );
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: wsSttOverrides(api: api), height: 2400);
    await _longPress(tester, 'Yozuv 00.m4a');
    await tester.tap(find.byKey(const ValueKey('ws-select-all')));
    await wsFrames(tester, 2);
    expect(find.text(_l.workspaceSttSelected(20)), findsOneWidget);
    expect(find.text(_l.workspaceSttSelectLimit(20)), findsOneWidget);
    await _tap(tester, _tile('Yozuv 23.m4a'));
    expect(find.text(_l.workspaceSttSelected(20)), findsOneWidget, reason: 'the 21st is not taken');
    await closeWsScreen(tester);
  });

  testWidgets('client and unverified lawyer: no badges, selection only to move, no convert anywhere', (tester) async {
    for (final (role, limited) in [('client', false), ('advokat', true)]) {
      await pumpWsScreen(
        tester,
        const WorkspaceScreen(),
        overrides: wsSttOverrides(
          session: () => WsSttSession(role: role, limited: limited),
        ),
        height: 2400,
      );
      expect(find.text(_l.workspaceSttQueued), findsNothing, reason: role);
      expect(find.text(_l.workspaceSttReady), findsNothing, reason: role);
      await _longPress(tester, "Mijoz bilan qo'ng'iroq 21-noyabr.m4a");
      expect(find.byType(WsSelectBar), findsOneWidget, reason: '$role: files can still be moved');
      expect(find.byKey(const ValueKey('ws-stt-convert')), findsNothing, reason: role);
      expect(find.text(_l.workspaceSttConvert), findsNothing, reason: 'no convert ($role)');
      await closeWsScreen(tester);
    }
  });

  testWidgets('visible active files are polled every 5 s; a page on top stops it', (tester) async {
    final api = wsSttApi();
    await pumpWsScreen(tester, const WorkspaceScreen(), overrides: wsSttOverrides(api: api), height: 2400);
    final before = api.count('GET /workspace/files/a-queued/transcript');
    await tester.pump(const Duration(seconds: 5));
    await wsFrames(tester, 2);
    expect(api.count('GET /workspace/files/a-queued/transcript'), before + 1);
    expect(api.count('GET /workspace/files/a-proc/transcript'), greaterThanOrEqualTo(1));
    expect(api.count('GET /workspace/files/a-ready/transcript'), 0, reason: 'ready files are not polled');

    // Ustida sahifa — ro'yxatdagilar so'ralmaydi.
    await tester.tap(find.text('Sud ishlari'));
    await wsFrames(tester, 6);
    final atPush = api.count('GET /workspace/files/a-queued/transcript');
    await tester.pump(const Duration(seconds: 12));
    expect(api.count('GET /workspace/files/a-queued/transcript'), atPush);
    await closeWsScreen(tester);
  });

  testWidgets('upload: .oga goes as .ogg, .caf is explained; recordings get a convert offer', (tester) async {
    final api = wsSttApi();
    var n = 0;
    api.onUpload = (up, progress, cancel) async {
      n++;
      return wsAudioJson('up-$n', up.files['file']!);
    };
    final picker = WsFakePicker(picked: [wsPicked('Ovoz.oga'), wsPicked('Qayd.caf')]);
    await pumpWsScreen(
      tester,
      const WorkspaceScreen(),
      overrides: wsSttOverrides(api: api, picker: picker),
      height: 2400,
    );
    await tester.tap(find.byKey(const ValueKey('ws-upload')));
    await wsFrames(tester, 4);
    await tester.tap(find.text(_l.workspaceUploadFiles));
    await wsFrames(tester, 8);
    expect(picker.lastExtensions, containsAll(['m4a', 'amr', 'opus', 'oga', 'caf']));
    expect(api.uploads.map((u) => u.files['file']), ['Ovoz.ogg']);
    expect(find.text(_l.workspaceSttCaf), findsOneWidget);
    expect(find.byKey(const ValueKey('ws-stt-offer')), findsOneWidget);
    expect(find.text(_l.workspaceSttOfferText(1)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ws-stt-offer-convert')));
    await wsFrames(tester, 6);
    expect(find.text(_l.workspaceSttSheetLead(1)), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, _l.workspaceSttConvert).last);
    await wsFrames(tester, 8);
    expect(api.bodies['POST /workspace/files/transcribe'], {
      'file_ids': ['up-1'],
      'language': 'auto',
    });
    expect(find.byKey(const ValueKey('ws-stt-offer')), findsNothing);
    await closeWsScreen(tester);
  });

  testWidgets('link from a notification (?file=) opens that file\'s text over the list', (tester) async {
    await pumpWsScreen(tester, const WorkspaceScreen(fileId: 'a-ready'), overrides: wsSttOverrides(), height: 1600);
    await wsFrames(tester, 6);
    expect(find.byType(WorkspaceTranscriptScreen), findsOneWidget);
    expect(find.textContaining('Assalomu alaykum, Dilnoza opa.'), findsWidgets);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    await wsFrames(tester, 6);
    expect(find.byType(WorkspaceScreen), findsOneWidget, reason: 'back → the files list');
    await closeWsScreen(tester);
  });

  testWidgets('file page: convert for a new recording, view for a ready one', (tester) async {
    final api = wsSttApi();
    await pumpWsScreen(
      tester,
      const WorkspaceFileScreen(fileId: 'a-new'),
      overrides: wsSttOverrides(api: api),
      height: 1600,
    );
    expect(find.widgetWithText(InkWell, _l.workspaceSttConvert), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ws-file-stt')));
    await wsFrames(tester, 6);
    await tester.tap(find.widgetWithText(FilledButton, _l.workspaceSttConvert).last);
    await wsFrames(tester, 6);
    expect(api.bodies['POST /workspace/files/transcribe'], {
      'file_ids': ['a-new'],
      'language': 'auto',
    });
    expect(find.text(_l.workspaceSttMenuView), findsOneWidget, reason: 'queued → view the status');
    await closeWsScreen(tester);

    await pumpWsScreen(tester, const WorkspaceFileScreen(fileId: 'a-ready'), overrides: wsSttOverrides(), height: 1600);
    await tester.tap(find.byKey(const ValueKey('ws-file-stt')));
    await wsFrames(tester, 6);
    expect(find.byType(WorkspaceTranscriptScreen), findsOneWidget);
    await closeWsScreen(tester);
  });
}

String _idOf(WidgetTester tester, String name) =>
    tester.widgetList<WsGridCell>(find.byType(WsGridCell)).firstWhere((t) => t.item.name == name).item.id;
