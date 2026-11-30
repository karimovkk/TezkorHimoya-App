// Qo'ng'iroq ekranlari — ilovadagi haqiqiy vidjetlar, egasi tanlagan "iPhone"
// uslubi (prototip `variants/call_v1`, 2026-11-21):
//   flutter test test_preview/call_screens_preview_test.dart
//   → build/previews/call_{393,375,375_ru,375_x13}_*.png
//   (03 — ilova ichidagi banner, 17 — "Xabar bilan javob berish", 18–20 — ilova
//   qulfi ustidagi qo'ng'iroq: jiringlash, suhbat, PIN va «Qo'ng'iroqqa qaytish»)
//
// Haqiqiy `CallScreen` / `IncomingCallScreen` / `CallHost` kapsulasi; holat —
// soxta boshqaruvchilardan (LiveKit, tarmoq va kamerasiz). Video kadrlari
// o'rnida bosh sahifa banneridagi rasm bo'laklari (`CallVideoScope`). Status
// bar, Dynamic Island / "qosh" va uy chizig'i — faqat rasm ramkasi.
// Halqalar "Harakatni kamaytirish"dagi harakatsiz kadrda (prototipdagidek).
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_screen.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ringing_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/locked_call_layer.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_room_buttons.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/waiting_call_capsule.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_entry.dart';
import 'package:tezkor_himoya_app/features/chat/ui/widgets/chat_call_line.dart';

import '../test/features/calls/modules/module_fakes.dart';
import 'fakes/app_lock_fakes.dart';
import 'fakes/call_frame.dart';
import 'preview_harness.dart';

const _lawyer = 'Dilnoza Rahimova';
const _client = 'Aziz Karimov';

// ── Soxta holat ────────────────────────────────────────────────────────────

/// Kirgan mijoz.
class _Client extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-client', 'role': 'client', 'name': _client}),
  );
}

/// LiveKit'siz qo'ng'iroq — holat qotirilgan.
class _Call extends CallController {
  _Call(super.session, this.fixed);

  final CallViewState fixed;

  @override
  CallViewState build() => fixed;

  @override
  Future<void> toggleSpeaker() async {}
}

/// Jiringlash — holat qotirilgan (ohang, taymer va tarmoqsiz).
class _Ring extends IncomingRingController {
  _Ring(super.call, this.fixed);

  final RingState fixed;

  @override
  RingState build() => fixed;
}

class _NoWatcher extends IncomingCallWatcher {
  @override
  IncomingCall? build() => null;
}

class _Waiting extends WaitingCallController {
  _Waiting(this.fixed);

  final WaitingCall fixed;

  @override
  WaitingCall? build() => fixed;
}

class _Ringing extends RingingCallController {
  _Ringing(this.fixed);

  final RingingCall fixed;

  @override
  RingingCall? build() => fixed;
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
final _remote = _FakeTrack(const Rect.fromLTWH(905, 0, 186, 400));
final _self = _FakeTrack(const Rect.fromLTWH(704, 2, 180, 240));

/// Rasmning [src] bo'lagi qutini to'liq to'ldiradi.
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

CallSession _session({bool caller = false, String title = _lawyer}) => CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example',
  token: 'preview',
  room: 'lk-room',
  callType: 'audio',
  title: title,
  roomId: 'room-1',
  isCaller: caller,
);

const _peer = CallPeer(identity: 'u-adv', name: _lawyer, speaking: false, micMuted: false);

DateTime _ago(int m, int s) => DateTime.now().subtract(Duration(minutes: m, seconds: s));

List<Override> _base() => [
  sessionProvider.overrideWith(_Client.new),
  incomingCallWatcherProvider.overrideWith(_NoWatcher.new),
];

List<Override> _call(CallViewState state, {CallHeadset headset = const CallHeadset()}) => [
  ..._base(),
  callControllerProvider.overrideWith2((s) => _Call(s, state)),
  callHeadsetProvider.overrideWith((ref) => Stream.value(headset)),
];

Widget _videoScope(Widget child) =>
    CallVideoScope(builder: (_, track) => _crop(track is _FakeTrack ? track.src : Rect.zero), child: child);

// ── Rasmlar ────────────────────────────────────────────────────────────────

Future<void> _shot(
  WidgetTester tester,
  CallPreviewDevice d,
  String name,
  Widget page, {
  List<Override> overrides = const [],
  bool light = false,
  String time = '14:05',
  String lang = 'uz',
  double textScale = 1,
  Future<void> Function(WidgetTester tester)? then,
}) async {
  final file =
      'call_${d.tag}${lang == 'uz' ? '' : '_$lang'}${textScale == 1 ? '' : '_x${textScale.toString().replaceAll('.', '')}'}_$name';
  await savePreview(
    tester,
    file,
    CallPreviewFrame(device: d, light: light, time: time, child: page),
    overrides: overrides,
    size: d.size,
    dark: !light,
    lang: lang,
    textScale: textScale,
  );
  if (then != null) {
    await then(tester);
    await captureCurrent(tester, file);
  }
  expect(tester.takeException(), isNull, reason: '$file: no overflow');
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

Map<String, dynamic> _ring({bool video = false}) => {
  'room_id': 'room-1',
  'call_id': 'call-1',
  'call_type': video ? 'video' : 'audio',
  'caller_name': _lawyer,
  'caller_user_id': 'u-adv',
};

Future<void> _all(WidgetTester tester, CallPreviewDevice d, {String lang = 'uz', double textScale = 1}) async {
  Future<void> shot(
    String name,
    Widget page, {
    List<Override> overrides = const [],
    bool light = false,
    String time = '14:05',
    Future<void> Function(WidgetTester tester)? then,
  }) => _shot(
    tester,
    d,
    name,
    page,
    overrides: overrides,
    light: light,
    time: time,
    lang: lang,
    textScale: textScale,
    then: then,
  );

  for (final video in const [false, true]) {
    final payload = _ring(video: video);
    final call = IncomingCall.fromJson(payload);
    await shot(
      video ? '02_incoming_video' : '01_incoming_audio',
      IncomingCallScreen(payload: payload),
      overrides: [
        ..._base(),
        incomingRingProvider.overrideWith2(
          (c) => _Ring(c, const RingState(phase: RingPhase.ringing, callerName: _lawyer, isMeeting: false)),
        ),
      ],
    );
    expect(call.isValid, isTrue);
  }
  final ringing = IncomingCall.fromJson(_ring());
  List<Override> rings() => [
    ..._base(),
    ringingCallProvider.overrideWith(() => _Ringing(RingingCall(ringing))),
    incomingRingProvider.overrideWith2(
      (c) => _Ring(c, const RingState(phase: RingPhase.ringing, callerName: _lawyer, isMeeting: false)),
    ),
  ];
  // 03 — ilova ochiq: tepada banner (`CallHost`), bosilsa — to'liq ekran.
  await shot('03_banner', CallHost(child: _chatList()), overrides: rings(), light: true);
  // 17 — "Xabar": tayyor qisqa javoblar.
  await shot(
    '17_quick_reply',
    IncomingCallScreen(payload: _ring()),
    overrides: rings(),
    then: (tester) async {
      final l = lookupAppLocalizations(previewLocale(lang));
      await tester.tap(find.byTooltip(l.callsMessage));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    },
  );
  // 18 — ilova qulfi ustida: faqat "Rad etish" / "Qabul qilish".
  await shot('18_lock_incoming', LockedCallLayer(onUnlock: () {}), overrides: rings());
  await shot(
    '04_outgoing',
    CallScreen(session: _session(caller: true)),
    overrides: _call(const CallViewState(phase: CallPhase.waiting, micOn: true, canSwitchSpeaker: true)),
  );
  final live = CallViewState(
    phase: CallPhase.live,
    micOn: true,
    speakerOn: true,
    canSwitchSpeaker: true,
    startedAt: _ago(4, 12),
    peers: const [_peer],
  );
  await shot(
    '05_live_audio',
    CallScreen(session: _session()),
    overrides: _call(live),
    time: '14:09',
  );
  await shot(
    '06_audio_route',
    CallScreen(session: _session()),
    overrides: _call(live.copyWith(speakerOn: false), headset: const CallHeadset(connected: true, name: 'AirPods Pro')),
    time: '14:09',
    then: (tester) async {
      final l = lookupAppLocalizations(previewLocale(lang));
      await tester.tap(find.byTooltip(l.callsAudioOut));
    },
  );
  await shot(
    '07_live_video',
    _videoScope(CallScreen(session: _session())),
    overrides: _call(
      live.copyWith(
        videoAllowed: true,
        camOn: true,
        canSwitchCamera: true,
        localVideo: _self,
        peers: [CallPeer(identity: 'u-adv', name: _lawyer, speaking: false, micMuted: false, video: _remote)],
      ),
    ),
    time: '14:09',
  );
  await shot(
    '08_reconnecting',
    CallScreen(session: _session()),
    overrides: _call(live.copyWith(phase: CallPhase.reconnecting)),
    time: '14:09',
  );
  await shot(
    '09_ended',
    CallScreen(session: _session()),
    overrides: _call(
      CallViewState(
        phase: CallPhase.ended,
        endReason: CallEndReason.remoteEnded,
        startedAt: _ago(12, 34),
        canSwitchSpeaker: true,
      ),
    ),
    time: '14:18',
  );
  await shot(
    '09b_failed',
    CallScreen(session: _session()),
    overrides: _call(CallViewState(phase: CallPhase.failed, dropped: true, startedAt: _ago(3, 5))),
    time: '14:09',
  );
  await shot(
    '10_chat_missed',
    Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChatCallLine(
                entry: CallLineEntry(
                  key: 'c0',
                  at: DateTime(2026, 11, 20, 18, 40),
                  order: 0,
                  kind: CallLineKind.ended,
                  video: false,
                  callId: 'c0',
                  duration: const Duration(minutes: 12),
                ),
                onCallBack: () {},
              ),
              const SizedBox(height: 12),
              ChatCallLine(
                entry: CallLineEntry(
                  key: 'c1',
                  at: DateTime(2026, 11, 21, 14, 5),
                  order: 1,
                  kind: CallLineKind.ended,
                  video: false,
                  callId: 'c1',
                  missed: true,
                ),
                onCallBack: () {},
              ),
            ],
          ),
        ),
      ),
    ),
    overrides: _base(),
    light: true,
    time: '14:07',
  );
  // 19 — ilova qulfi ustida: suhbat (Chat va "Kichraytirish" yo'q, "Qulfni ochish").
  final onLock = ActiveCall(id: 1, session: _session());
  await shot(
    '19_lock_call',
    LockedCallLayer(onUnlock: () {}),
    overrides: [..._call(live), activeCallProvider.overrideWith(() => _Active(onLock))],
    time: '14:09',
  );
  // 20 — "Qulfni ochish": PIN klaviatura, tepada «Qo'ng'iroqqa qaytish · 03:21».
  await shot(
    '20_lock_pin',
    Material(
      type: MaterialType.transparency,
      child: LockScreen(callBanner: LockedCallReturnPill(onTap: () {})),
    ),
    overrides: [
      ..._call(live.copyWith(startedAt: _ago(3, 21))),
      activeCallProvider.overrideWith(() => _Active(onLock)),
      ...appLockTestOverrides(
        config: fakeLockConfig(uid: 'u-client'),
        fakeBio: FakeBio(outcomes: [BioOutcome.systemCanceled, BioOutcome.systemCanceled]),
      ),
    ],
    time: '14:12',
  );
  await shot(
    '14_minimized',
    CallHost(child: _chatList()),
    overrides: [
      ..._call(live.copyWith(startedAt: _ago(3, 21))),
      activeCallProvider.overrideWith(() => _Active(ActiveCall(id: 1, session: _session(), screen: false))),
    ],
    light: true,
    time: '14:12',
  );
  final waiting = WaitingCall(
    call: IncomingCall.fromJson(const {
      'room_id': 'room-2',
      'call_id': 'call-2',
      'call_type': 'audio',
      'caller_name': _client,
      'caller_user_id': 'u-2',
    }),
    since: DateTime.now(),
  );
  await shot(
    '15_second_call',
    Builder(
      builder: (context) => Stack(
        fit: StackFit.expand,
        children: [
          CallScreen(session: _session()),
          IgnorePointer(child: ColoredBox(color: AppColors.callShade.withValues(alpha: 0.38))),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 4,
            left: 8,
            right: 8,
            child: WaitingCallCapsule(waiting: waiting, onDecline: () {}, onAccept: () {}),
          ),
        ],
      ),
    ),
    overrides: [..._call(live), waitingCallProvider.overrideWith(() => _Waiting(waiting))],
    time: '14:11',
  );
}

/// Chatlar ro'yxati (banner va kapsula ostidagi sahifa).
Widget _chatList() => Scaffold(
  appBar: AppBar(title: const Text('Xabarlar')),
  body: ListView(
    children: [
      for (final (n, t) in const [
        (_lawyer, "Hujjatlaringizni ko'rib chiqdim…"),
        ('Tezkor Himoya yordam', "Murojaatingiz ko'rib chiqilmoqda"),
        ('Javohir Tursunov', 'Sud majlisi 25-noyabr, soat 10:00 da'),
      ])
        ListTile(title: Text(n), subtitle: Text(t)),
    ],
  ),
);

// ── Qo'ng'iroq modullari (2026-11-23): qolgan vaqt, "Yana", ishtirokchilar,
// taklif, uzaytirish, mijozga uzaytirish kartasi, uchrashuv chati ────────────

const _host = 'u-adv';

/// Advokat (tashkilotchi) yoki mijoz hisobida modullar — soxta tarmoq va
/// LiveKit data kanali ([FakeDataChannel]) bilan.
List<Override> _room(
  CallViewState state,
  CallInfo info, {
  bool client = false,
  FakeDataChannel? data,
  List<InviteCandidate> candidates = const [],
}) => [
  ...moduleOverrides(
    api: FakeCallApi(),
    data: data ?? FakeDataChannel(),
    info: info,
    call: state,
    me: client ? 'u-client' : _host,
    role: client ? 'client' : 'advokat',
  ),
  incomingCallWatcherProvider.overrideWith(_NoWatcher.new),
  callHeadsetProvider.overrideWith((ref) => Stream.value(const CallHeadset())),
  inviteSearchProvider.overrideWith((ref) => FakeInviteSearch(candidates)),
];

const _roomPeople = [
  {'user_id': _host, 'name': _lawyer, 'role': 'host', 'status': 'joined'},
  {'user_id': 'u-client', 'name': _client, 'role': 'participant', 'status': 'joined'},
  {'user_id': 'u-3', 'name': 'Javohir Tursunov', 'role': 'participant', 'status': 'invited'},
  {'user_id': 'u-4', 'name': 'Malika Ergasheva', 'role': 'participant', 'status': 'declined'},
];

Future<void> _rooms(WidgetTester tester, CallPreviewDevice d, {String lang = 'uz', double textScale = 1}) async {
  final l = lookupAppLocalizations(previewLocale(lang));
  Future<void> shot(
    String name,
    Widget page,
    List<Override> overrides, {
    Future<void> Function(WidgetTester)? then,
  }) async {
    final file =
        'calls_room_${d.tag}${lang == 'uz' ? '' : '_$lang'}${textScale == 1 ? '' : '_x${textScale.toString().replaceAll('.', '')}'}_$name';
    await savePreview(
      tester,
      file,
      CallPreviewFrame(device: d, time: '14:20', child: page),
      overrides: overrides,
      size: d.size,
      dark: true,
      lang: lang,
      textScale: textScale,
    );
    if (then != null) {
      await then(tester);
      await captureCurrent(tester, file);
    }
    expect(tester.takeException(), isNull, reason: '$file: no overflow');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.tap(f);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> more(WidgetTester tester) => tap(tester, find.byType(CallMoreButton));

  final hostSession = _session(caller: true, title: _client);
  final live = CallViewState(
    phase: CallPhase.live,
    micOn: true,
    speakerOn: true,
    canSwitchSpeaker: true,
    startedAt: _ago(35, 26),
    peers: const [CallPeer(identity: 'u-client', name: _client, speaking: true, micMuted: false)],
  );
  final timed = callInfo(remaining: 754, participants: _roomPeople);

  // 21 — vaqti cheklangan uchrashuv: "Qoldi 12:34", tepada chapda "Yana".
  await shot('21_timed', CallScreen(session: hostSession), _room(live, timed));
  // 22 — 2 daqiqa qoldi: qizil sanoq va xabar (ohang va tebranish — telefonda).
  await shot(
    '22_low',
    CallScreen(session: hostSession),
    _room(live, callInfo(remaining: 95, participants: _roomPeople)),
  );
  // 23 — "Yana" (tashkilotchi).
  await shot('23_more', CallScreen(session: hostSession), _room(live, timed), then: more);
  // 24 — "Ishtirokchilar".
  await shot(
    '24_people',
    CallScreen(session: hostSession),
    _room(live, timed),
    then: (tester) async {
      await more(tester);
      await tap(tester, find.text(l.callRoomPeopleCount(2)));
    },
  );
  // 25 — "Odam qo'shish": qidiruv natijasi va tanlangan.
  await shot(
    '25_invite',
    CallScreen(session: hostSession),
    _room(
      live,
      timed,
      candidates: const [
        InviteCandidate(id: 'u-7', name: 'Nodira Saidova', role: InviteRole.advokat, publicId: '100700'),
        InviteCandidate(id: 'u-8', name: 'Nodir Aliyev', role: InviteRole.client, maskedPhone: '+998 90 *** ** 67'),
        InviteCandidate(id: 'u-9', name: 'Nodirbek Yusupov', role: InviteRole.yurist, publicId: '100912'),
      ],
    ),
    then: (tester) async {
      await more(tester);
      await tap(tester, find.text(l.callRoomInvite));
      await tester.enterText(find.byType(TextField), 'nod');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      await tap(tester, find.text('Nodira Saidova'));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 300));
    },
  );
  // 29 — uchrashuv chati: tizim qatori, mijoz xabari, meniki; xona chati havolasi.
  final data = FakeDataChannel();
  await shot(
    '29_chat',
    CallScreen(session: hostSession),
    _room(live, timed, data: data),
    then: (tester) async {
      data.receive('u-client', {
        't': 'chat',
        'text': "Assalomu alaykum! Shartnomaning 4-bandini yana bir marta tushuntirib bera olasizmi?",
        'at': DateTime.now().subtract(const Duration(minutes: 2)).millisecondsSinceEpoch,
      });
      await tester.pump();
      await tap(tester, find.byTooltip(l.callsChat));
      await tester.enterText(find.byType(TextField), "Albatta, hozir ekranda ko'rsataman.");
      await tester.pump();
      await tap(tester, find.byTooltip(l.commonSend));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 300));
    },
  );
  // 30 — vaqt tugadi (backend o'zi yopdi).
  await shot(
    '30_time_up',
    CallScreen(session: hostSession),
    _room(
      CallViewState(phase: CallPhase.ended, endReason: CallEndReason.timeLimit, startedAt: _ago(60, 0)),
      callInfo(remaining: 0, participants: _roomPeople),
    ),
  );
  // 31 — video: "Yana" — "Kichraytirish" ostida, sanoq tepada.
  await shot(
    '31_video',
    _videoScope(CallScreen(session: hostSession)),
    _room(
      live.copyWith(
        videoAllowed: true,
        camOn: true,
        canSwitchCamera: true,
        localVideo: _self,
        peers: [CallPeer(identity: 'u-client', name: _client, speaking: false, micMuted: false, video: _remote)],
      ),
      timed,
    ),
  );
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('call screens · 393', (tester) => _all(tester, CallPreviewDevice.pro));
  testWidgets('call screens · 375', (tester) => _all(tester, CallPreviewDevice.mini));
  testWidgets('call screens · 375 · ru', (tester) => _all(tester, CallPreviewDevice.mini, lang: 'ru'));
  testWidgets('call screens · 375 · text ×1.3', (tester) => _all(tester, CallPreviewDevice.mini, textScale: 1.3));
  testWidgets('call room modules · 393', (tester) => _rooms(tester, CallPreviewDevice.pro));
  testWidgets('call room modules · 375 · ru', (tester) => _rooms(tester, CallPreviewDevice.mini, lang: 'ru'));
  testWidgets(
    'call room modules · 375 · text ×1.3',
    (tester) => _rooms(tester, CallPreviewDevice.mini, textScale: 1.3),
  );
  testWidgets('call room modules · 393 · uz_Cyrl', (tester) => _rooms(tester, CallPreviewDevice.pro, lang: 'uz_Cyrl'));
}
