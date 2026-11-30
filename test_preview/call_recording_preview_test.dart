// Uchrashuvni yozib olish (8-band) — YANGI ("iPhone" uslubidagi) qo'ng'iroq
// ekranida (2026-11-21, prototip `variants/call_v1`, 11–13):
//   flutter test test_preview/call_recording_preview_test.dart
//   → build/previews/call_recording_*.png va recordings_*.png
//
// Haqiqiy `CallScreen` / `LockedCallLayer`; holat — soxta boshqaruvchidan
// (LiveKit, tarmoq va mikrofonsiz). Tugma — tepada o'ngda (video'da — "Chat"
// ostida), "kim yozmoqda" — qizil nuqtali kapsula, menga kelgan so'rov —
// pastda qorong'i karta, o'zimning kutishim va "Saqlandi" — xabarlar qatorida.
import 'dart:math' as math;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/locked_call_layer.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_rec_chip.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_record_action.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_done_card.dart';
import 'package:tezkor_himoya_app/features/recordings/ui/recordings_screen.dart';

import 'fakes/call_frame.dart';
import 'fakes/recording_fakes.dart';
import 'preview_harness.dart';

const _lawyer = 'Salim Nazarov';
const _client = 'Aziz Karimov';

const _pro = CallPreviewDevice.pro;
const _mini = CallPreviewDevice.mini;
const _se = CallPreviewDevice('320', Size(320, 568), 20, 0, false);
const _max = CallPreviewDevice('430', Size(430, 932), 59, 34, true);

/// LiveKit'siz qo'ng'iroq — holat qotirilgan.
class _Call extends CallController {
  _Call(super.session, this.fixed);

  final CallViewState fixed;

  @override
  CallViewState build() => fixed;
}

class _NoWatcher extends IncomingCallWatcher {
  @override
  IncomingCall? build() => null;
}

class _Active extends ActiveCallController {
  _Active(this.fixed);

  final ActiveCall fixed;

  @override
  ActiveCall? build() => fixed;
}

/// Video kadri o'rnida rasm bo'lagi (bosh sahifa banneri).
class _FakeTrack implements lk.VideoTrack {
  _FakeTrack(this.src);

  final Rect src;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _framesAsset = 'assets/images/banners/lawyers.jpg';
const _framesSize = Size(1200, 400);

Widget _crop(Rect src) => LayoutBuilder(
  builder: (context, box) {
    final w = box.maxWidth;
    final h = box.maxHeight;
    final s = math.max(w / src.width, h / src.height);
    return ClipRect(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: -(src.center.dx * s - w / 2),
            top: -(src.center.dy * s - h / 2),
            width: _framesSize.width * s,
            height: _framesSize.height * s,
            child: Image.asset(_framesAsset, fit: BoxFit.fill, filterQuality: FilterQuality.high),
          ),
        ],
      ),
    );
  },
);

/// Qaysi tomon: advokat (suhbatdosh — mijoz) yoki mijoz (suhbatdosh — advokat).
CallSession _session({bool lawyer = true}) => CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example',
  token: 'preview',
  room: 'lk-room',
  callType: 'audio',
  title: lawyer ? _client : _lawyer,
  roomId: 'room-1',
);

CallViewState _live(CallRecState rec, {bool lawyer = true, List<CallPeer>? peers}) => CallViewState(
  phase: CallPhase.live,
  micOn: true,
  speakerOn: true,
  canSwitchSpeaker: true,
  startedAt: DateTime.now().subtract(const Duration(minutes: 4, seconds: 12)),
  peers:
      peers ??
      [
        lawyer
            ? const CallPeer(identity: 'c1', name: _client, speaking: false, micMuted: false)
            : const CallPeer(identity: 's1', name: _lawyer, speaking: false, micMuted: false),
      ],
  rec: rec,
);

List<Override> _overrides(CallViewState state, {bool lawyer = true, List<Override> more = const []}) => [
  ...recordingsOverrides(MemRecordingsStore(const []), role: lawyer ? 'advokat' : 'client'),
  incomingCallWatcherProvider.overrideWith(_NoWatcher.new),
  callHeadsetProvider.overrideWith((ref) => Stream.value(const CallHeadset())),
  callControllerProvider.overrideWith2((s) => _Call(s, state)),
  ...more,
];

Widget _video(Widget child) => CallVideoScope(
  builder: (_, track) => _crop(track is _FakeTrack ? track.src : const Rect.fromLTWH(905, 0, 186, 400)),
  child: child,
);

Future<void> _shot(
  WidgetTester tester,
  String name,
  Widget page,
  List<Override> overrides, {
  CallPreviewDevice device = _pro,
  String lang = 'uz',
  double scale = 1,
  bool light = false,
  Future<void> Function(WidgetTester tester)? then,
}) async {
  await savePreview(
    tester,
    name,
    _video(CallPreviewFrame(device: device, light: light, time: '14:09', child: page)),
    overrides: overrides,
    size: device.size,
    dark: !light,
    lang: lang,
    textScale: scale,
  );
  if (then != null) {
    await then(tester);
    await captureCurrent(tester, name);
  }
  expect(tester.takeException(), isNull, reason: '$name: no overflow');
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() {
    CallRecChip.debugClock = () => recPreviewNow;
    RecordingsScreen.debugClock = () => recPreviewNow;
  });
  tearDown(() {
    CallRecChip.debugClock = null;
    RecordingsScreen.debugClock = null;
  });

  // (nom, holat, advokatmi)
  final states = <(String, CallRecState, bool)>[
    ('idle', RecStates.idleSeller, true),
    ('waiting', RecStates.consentingSeller, true),
    ('waiting_client', RecStates.requestingClient, false),
    ('consent', RecStates.consentForClient, false),
    ('ask', RecStates.askForSeller, true),
    ('recording', RecStates.recording, true),
    ('others', RecStates.othersForClient, false),
    ('both', RecStates.both, false),
    ('done', RecStates.done, true),
  ];

  testWidgets('call recording states on the new call screen (393, uz)', (tester) async {
    for (final (name, rec, lawyer) in states) {
      await _shot(
        tester,
        'call_recording_$name',
        CallScreen(session: _session(lawyer: lawyer)),
        _overrides(_live(rec, lawyer: lawyer), lawyer: lawyer),
      );
    }
  });

  testWidgets('video: the record button under Chat, a red dot by the name in the grid', (tester) async {
    final rec = CallRecState(
      mine: RecRecording(startedAt: recPreviewNow.subtract(const Duration(minutes: 1, seconds: 23))),
      audience: RecAudience.sellerWithClients,
      canStart: true,
    );
    await _shot(
      tester,
      'call_recording_video',
      CallScreen(session: _session()),
      _overrides(
        _live(
          rec,
          peers: [
            CallPeer(
              identity: 'c1',
              name: _client,
              speaking: false,
              micMuted: false,
              video: _FakeTrack(const Rect.fromLTWH(905, 0, 186, 400)),
            ),
          ],
        ).copyWith(videoAllowed: true, camOn: true, localVideo: _FakeTrack(const Rect.fromLTWH(704, 2, 180, 240))),
      ),
    );
    await _shot(
      tester,
      'call_recording_video_grid',
      CallScreen(session: _session(lawyer: false)),
      _overrides(
        _live(
          const CallRecState(recBy: {'s1': _lawyer}, audience: RecAudience.client, canStart: true),
          lawyer: false,
          peers: [
            CallPeer(
              identity: 's1',
              name: _lawyer,
              speaking: true,
              micMuted: false,
              video: _FakeTrack(const Rect.fromLTWH(905, 0, 186, 400)),
            ),
            const CallPeer(identity: 'u2', name: 'Malika Yusupova', speaking: false, micMuted: true),
          ],
        ).copyWith(videoAllowed: true),
        lawyer: false,
      ),
    );
  });

  testWidgets('over the app lock: who records and the consent card, no record button', (tester) async {
    final rec = CallRecState(
      prompts: RecStates.consentForClient.prompts,
      recBy: const {'w1': 'Malika Yusupova'},
      audience: RecAudience.client,
      canStart: true,
    );
    await _shot(
      tester,
      'call_recording_locked',
      LockedCallLayer(onUnlock: () {}),
      _overrides(
        _live(rec, lawyer: false),
        lawyer: false,
        more: [activeCallProvider.overrideWith(() => _Active(ActiveCall(id: 1, session: _session(lawyer: false))))],
      ),
    );
  });

  testWidgets('after the call: «Uchrashuv yozuvi saqlandi · Ochish»', (tester) async {
    await _shot(
      tester,
      'call_recording_after_call',
      // Qo'ng'iroq yopildi — ostidagi sahifa (chat) ochildi, pastda xabar.
      Scaffold(
        appBar: AppBar(title: const Text(_client)),
        body: const SizedBox.expand(),
      ),
      recordingsOverrides(MemRecordingsStore(const [])),
      light: true,
      then: (tester) async {
        final context = tester.element(find.byType(Scaffold));
        showRecordingSavedSnack(
          ScaffoldMessenger.of(context),
          AppLocalizations.of(context),
          RecStates.done.done!,
          onOpen: () {},
        );
        await tester.pump();
      },
    );
  });

  testWidgets('tight screens and large text', (tester) async {
    await _shot(
      tester,
      'call_recording_consent_320_ru_x13',
      CallScreen(session: _session(lawyer: false)),
      _overrides(_live(RecStates.consentForClient, lawyer: false), lawyer: false),
      device: _se,
      lang: 'ru',
      scale: 1.3,
    );
    await _shot(
      tester,
      'call_recording_ask_375_cyrl_x2',
      CallScreen(session: _session()),
      _overrides(_live(RecStates.askForSeller)),
      device: _mini,
      lang: 'uz_Cyrl',
      scale: 2,
    );
    await _shot(
      tester,
      'call_recording_both_320_en',
      CallScreen(session: _session(lawyer: false)),
      _overrides(_live(RecStates.both, lawyer: false), lawyer: false),
      device: _se,
      lang: 'en',
    );
    await _shot(
      tester,
      'call_recording_done_430_uz_latn',
      CallScreen(session: _session()),
      _overrides(_live(RecStates.done)),
      device: _max,
      lang: 'uz_Latn',
    );
    await _shot(
      tester,
      'call_recording_waiting_320_ru_x2',
      CallScreen(session: _session()),
      _overrides(_live(RecStates.consentingSeller)),
      device: _se,
      lang: 'ru',
      scale: 2,
    );
  });

  Future<void> sheet(
    WidgetTester tester,
    String name,
    CallRecState rec, {
    bool lawyer = true,
    CallPreviewDevice device = _pro,
    String lang = 'uz',
    double scale = 1,
  }) => _shot(
    tester,
    name,
    CallScreen(session: _session(lawyer: lawyer)),
    _overrides(_live(rec, lawyer: lawyer), lawyer: lawyer),
    device: device,
    lang: lang,
    scale: scale,
    then: (tester) async {
      await tester.tap(find.byType(CallRecordAction));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('sheet: start (lawyer)', (tester) async {
    await sheet(tester, 'call_recording_start_sheet', RecStates.idleSeller);
  });

  testWidgets('sheet: start (client)', (tester) async {
    await sheet(tester, 'call_recording_start_sheet_client', RecStates.idleClient, lawyer: false);
  });

  testWidgets('sheet: stop', (tester) async {
    await sheet(tester, 'call_recording_stop_sheet', RecStates.recording);
  });

  testWidgets('sheet: start 320 ru x1.3', (tester) async {
    await sheet(
      tester,
      'call_recording_start_sheet_320_ru_x13',
      RecStates.idleSeller,
      device: _se,
      lang: 'ru',
      scale: 1.3,
    );
  });

  testWidgets('recordings screen', (tester) async {
    // Har ko'rinish o'z ProviderScope'ida (eski konteyner qayta ishlatilmasin).
    Future<void> fresh() => tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'recordings_list',
      const RecordingsScreen(),
      overrides: recordingsOverrides(MemRecordingsStore(recSamples())),
    );
    await fresh();
    await savePreview(
      tester,
      'recordings_empty',
      const RecordingsScreen(),
      overrides: recordingsOverrides(MemRecordingsStore(const [])),
    );
    await fresh();
    await savePreview(
      tester,
      'recordings_list_dark',
      const RecordingsScreen(),
      overrides: recordingsOverrides(MemRecordingsStore(recSamples())),
      dark: true,
    );
    await fresh();
    await savePreview(
      tester,
      'recordings_list_320_ru_x13',
      const RecordingsScreen(),
      overrides: recordingsOverrides(MemRecordingsStore(recSamples())),
      size: const Size(320, 640),
      lang: 'ru',
      textScale: 1.3,
    );
    await fresh();
    await savePreview(
      tester,
      'recordings_list_430_cyrl',
      const RecordingsScreen(),
      overrides: recordingsOverrides(MemRecordingsStore(recSamples())),
      size: const Size(430, 932),
      lang: 'uz_Cyrl',
    );
    await fresh();
    await savePreview(
      tester,
      'recordings_error',
      const RecordingsScreen(),
      overrides: recordingsOverrides(MemRecordingsStore(const [], fail: true)),
    );
  });

  testWidgets('recordings — actions and delete sheets', (tester) async {
    await savePreview(
      tester,
      'recordings_actions',
      const RecordingsScreen(),
      overrides: recordingsOverrides(MemRecordingsStore(recSamples())),
    );
    await tester.tap(find.text('Aziz Karimov'));
    await captureCurrent(tester, 'recordings_actions');
    await tester.tap(find.text("O'chirish").last);
    await captureCurrent(tester, 'recordings_delete');
  });
}
