import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_chat_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_room_buttons.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_duration_text.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_self_view.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_top_bar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_pulse.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/waiting_call_capsule.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'call_fakes.dart';
import 'modules/module_fakes.dart' show FixedMeta, callInfo;

// Qo'ng'iroq ekranlari — egasi tanlagan "iPhone" uslubi (2026-11-21,
// prototip `test_preview/variants/call_v1`): joylashuv (320–430 pt × 4 til ×
// matn ×1/1,3/2, haqiqiy shriftlar — tugmalar kesilmaydi, ≥ 48 pt, matn "…"
// bilan kesilmaydi) va xatti-harakat (holat qatorlari, tugash, kichraytirish,
// chat, ovoz chiqishi, sudraladigan o'z oynasi, qisqa xabarlar, ikkinchi
// qo'ng'iroq kapsulasi).

const _lawyer = 'Dilnoza Rahimova';

CallSession _session({bool caller = false, String roomId = 'room-1'}) => CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example',
  token: 'tok',
  room: 'lk-room',
  callType: 'audio',
  title: _lawyer,
  roomId: roomId,
  isCaller: caller,
);

const _peer = CallPeer(identity: 'u-adv', name: _lawyer, speaking: false, micMuted: false);

DateTime _ago(int m, int s) => DateTime.now().subtract(Duration(minutes: m, seconds: s));

/// Haqiqiy soat bilan hisoblangan vaqt matni ([m]:[s] dan [slack] soniyagacha
/// keyin): band (yuklangan) mashinada sahifa qurilishi bir necha soniya
/// cho'zilishi mumkin — sanoqning o'zi emas, ko'rinishi tekshiriladi.
Finder _clockText(String Function(String time) format, int m, int s, {int slack = 6}) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final t = w.data ?? '';
  for (var d = 0; d <= slack; d++) {
    if (t == format(callClock(Duration(seconds: m * 60 + s + d)))) return true;
  }
  return false;
});

/// LiveKit'siz qo'ng'iroq: holatni test beradi, amallar yoziladi.
class _Scripted extends CallController {
  _Scripted(super.session, this.initial, this.log);

  final CallViewState initial;
  final List<String> log;

  @override
  CallViewState build() => initial;

  void emit(CallViewState s) => state = s;

  @override
  Future<void> toggleMic() async {
    log.add('mic');
    state = state.copyWith(micOn: !state.micOn);
  }

  @override
  Future<void> toggleSpeaker() async {
    log.add('speaker');
    state = state.copyWith(speakerOn: !state.speakerOn);
  }

  @override
  Future<void> toggleCamera() async {
    log.add('camera');
    state = state.copyWith(camOn: !state.camOn);
  }

  @override
  Future<void> switchCamera() async => log.add('flip');

  @override
  Future<void> hangUp() async {
    log.add('hangUp');
    state = state.copyWith(phase: CallPhase.ended, endedByMe: true, endReason: CallEndReason.hungUp);
  }

  @override
  Future<void> retry() async {
    log.add('retry');
    state = state.copyWith(phase: CallPhase.connecting);
  }

  @override
  void leaveFailed() => log.add('leaveFailed');
}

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

/// Video kadri o'rnida (kamera va LiveKit'siz).
class _FakeTrack implements lk.VideoTrack {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Haqiqiy routerli ilova: bosh sahifa, chat; qo'ng'iroq — `CallHost` (ilovadagidek).
class _App {
  _App(this.tester, this.router, this.container, this.log, this.repo);

  final WidgetTester tester;
  final GoRouter router;
  final ProviderContainer container;
  final List<String> log;
  final FakeCallsRepository repo;

  /// Ochilgan qo'ng'iroqning boshqaruvchisi (provider kaliti — o'sha sessiya obyekti).
  _Scripted get ctrl => container.read(callControllerProvider(_open).notifier) as _Scripted;

  AppLocalizations get l => AppLocalizations.of(tester.element(find.byType(CallHost)));

  Future<void> settle([Duration d = const Duration(milliseconds: 600)]) async {
    await tester.pump();
    await tester.pump(d);
  }
}

late CallSession _open;

Future<_App> _start(
  WidgetTester tester,
  CallViewState initial, {
  CallSession? session,
  CallHeadset headset = const CallHeadset(),
  List<Override> overrides = const [],
}) async {
  final log = <String>[];
  final repo = FakeCallsRepository();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/c/chats/:id',
        builder: (_, s) => Scaffold(body: Text('chat ${s.pathParameters['id']}')),
      ),
    ],
  );
  await tester.pumpWidget(
    callTestApp(
      router,
      socket: FakeUserSocket(),
      repo: repo,
      // Video kadri o'rnida rang (LiveKit renderer'siz).
      builder: (_, child) => CallVideoScope(
        builder: (_, _) => const ColoredBox(color: AppColors.callShade),
        child: CallHost(navigatorKey: router.routerDelegate.navigatorKey, child: child!),
      ),
      overrides: [
        callControllerProvider.overrideWith2((s) => _Scripted(s, initial, log)),
        callHeadsetProvider.overrideWith((ref) => Stream.value(headset)),
        ...overrides,
      ],
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.text('home')), listen: false);
  _open = session ?? _session();
  unawaited(container.read(activeCallProvider.notifier).open(_open));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return _App(tester, router, container, log, repo);
}

/// Matn "…" bilan kesilmagan (hech bir paragraf qatorlardan oshmagan).
void _expectNoCutText(WidgetTester tester, String why) {
  for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
    expect(p.didExceedMaxLines, isFalse, reason: '$why: "${p.text.toPlainText()}" is cut');
  }
}

/// Har dumaloq tugma ekranda to'liq va ≥ 48 pt.
void _expectButtons(WidgetTester tester, Size screen, String why) {
  final buttons = find.byType(RingActionButton);
  expect(buttons, findsWidgets, reason: why);
  final bounds = Offset.zero & screen;
  for (final e in buttons.evaluate()) {
    final circle = find.descendant(of: find.byWidget(e.widget), matching: find.byType(InkWell)).first;
    final r = tester.getRect(circle);
    expect(r.width, greaterThanOrEqualTo(48), reason: '$why: ${(e.widget as RingActionButton).label}');
    expect(r.height, greaterThanOrEqualTo(48), reason: why);
    expect(bounds.inflate(0.5).contains(r.topLeft) && bounds.inflate(0.5).contains(r.bottomRight), isTrue, reason: why);
  }
}

void main() {
  group('layout (real fonts)', () {
    setUpAll(loadPreviewFonts);

    const screens = [
      (Size(320, 568), EdgeInsets.only(top: 20)),
      (Size(375, 667), EdgeInsets.only(top: 20)),
      (Size(393, 852), EdgeInsets.only(top: 59, bottom: 34)),
      (Size(430, 932), EdgeInsets.only(top: 59, bottom: 34)),
    ];

    Future<void> pump(
      WidgetTester tester,
      Size size,
      EdgeInsets pad,
      String lang,
      double scale,
      Widget page,
      List<Override> overrides,
    ) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          // Har holat — yangi konteyner (boshqa soxtalar bilan).
          key: UniqueKey(),
          retry: (_, _) => null,
          overrides: [
            sessionProvider.overrideWith(SignedInClient.new),
            userSocketProvider.overrideWithValue(FakeUserSocket()),
            callsRepositoryProvider.overrideWithValue(FakeCallsRepository()),
            incomingCallWatcherProvider.overrideWith(_NoWatcher.new),
            callHeadsetProvider.overrideWith((ref) => Stream.value(const CallHeadset())),
            ...overrides,
          ],
          child: MaterialApp(
            locale: previewLocale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            builder: (context, child) => CallVideoScope(
              builder: (_, _) => const ColoredBox(color: AppColors.callShade),
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  padding: pad,
                  viewPadding: pad,
                  disableAnimations: true,
                ),
                child: child!,
              ),
            ),
            home: page,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    final live = CallViewState(
      phase: CallPhase.live,
      micOn: true,
      speakerOn: true,
      canSwitchSpeaker: true,
      startedAt: DateTime(2026, 11, 21, 14, 5),
      peers: const [_peer],
    );
    final states = <String, CallViewState>{
      'outgoing': const CallViewState(phase: CallPhase.waiting, micOn: true, canSwitchSpeaker: true),
      'live': live,
      'reconnecting': live.copyWith(phase: CallPhase.reconnecting, micDenied: true),
      'ended': CallViewState(phase: CallPhase.ended, startedAt: DateTime(2026, 11, 21, 14, 5)),
      'failed': const CallViewState(phase: CallPhase.failed, dropped: true),
      'video': live.copyWith(
        videoAllowed: true,
        camOn: true,
        canSwitchCamera: true,
        localVideo: _FakeTrack(),
        peers: [CallPeer(identity: 'u-adv', name: _lawyer, speaking: false, micMuted: false, video: _FakeTrack())],
      ),
    };

    final moduleStates = <String, (CallViewState, CallInfo)>{
      'timed, 1:35 left': (live, callInfo(remaining: 95)),
      'host paused': (
        live.copyWith(paused: true),
        callInfo(paused: true, pausedRemaining: 400, permissions: const {'can_end': true}),
      ),
      'client, paused (video)': (
        states['video']!.copyWith(paused: true),
        callInfo(paused: true, pausedRemaining: 400, permissions: const {}),
      ),
    };

    for (final (size, pad) in screens) {
      for (final lang in const ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en']) {
        for (final scale in const [1.0, 1.3, 2.0]) {
          testWidgets('nothing is cut, every button is a whole ≥ 48 pt target '
              '(${size.width.toInt()}×${size.height.toInt()}, $lang, text ×$scale)', (tester) async {
            for (final video in const [false, true]) {
              final why = 'incoming ${video ? 'video' : 'audio'}';
              await pump(tester, size, pad, lang, scale, IncomingCallScreen(payload: _ringPayload(video: video)), [
                incomingRingProvider.overrideWith2(
                  (c) => _Ring(c, const RingState(phase: RingPhase.ringing, callerName: _lawyer, isMeeting: false)),
                ),
              ]);
              expect(tester.takeException(), isNull, reason: why);
              expect(find.text(_lawyer), findsOneWidget, reason: why);
              _expectButtons(tester, size, why);
              _expectNoCutText(tester, why);
            }
            for (final e in states.entries) {
              await pump(tester, size, pad, lang, scale, CallScreen(session: _session(caller: true)), [
                callControllerProvider.overrideWith2((s) => _Scripted(s, e.value, [])),
              ]);
              expect(tester.takeException(), isNull, reason: e.key);
              _expectButtons(tester, size, e.key);
              _expectNoCutText(tester, e.key);
              if (e.key == 'video') {
                expect(find.byType(CallTopBar), findsOneWidget);
                final self = tester.getRect(find.byType(CallSelfView));
                expect((Offset.zero & size).contains(self.center), isTrue, reason: 'self view on screen');
              } else {
                expect(find.text(_lawyer), findsOneWidget, reason: e.key);
              }
            }
            // Qo'ng'iroq modullari: qolgan vaqt (oz qoldi — qizil), "Yana" va pauza —
            // audio va video ko'rinishda.
            for (final e in moduleStates.entries) {
              await pump(tester, size, pad, lang, scale, CallScreen(session: _session(caller: true)), [
                callControllerProvider.overrideWith2((s) => _Scripted(s, e.value.$1, [])),
                callMetaProvider.overrideWith2((s) => FixedMeta(s, e.value.$2)),
              ]);
              final why = 'module ${e.key}';
              expect(tester.takeException(), isNull, reason: why);
              _expectButtons(tester, size, why);
              _expectNoCutText(tester, why);
              final more = tester.getRect(find.byType(CallMoreButton));
              expect(more.shortestSide, greaterThanOrEqualTo(48), reason: why);
              expect((Offset.zero & size).inflate(0.5).contains(more.bottomRight), isTrue, reason: '$why: More');
            }
            await tester.pumpWidget(const SizedBox());
          });
        }
      }
    }
  });

  group('call screen', () {
    testWidgets('outgoing: "Calling…" with waves in the ringback rhythm; the waves rest between beats (no frames)', (
      tester,
    ) async {
      final app = await _start(
        tester,
        const CallViewState(phase: CallPhase.waiting, micOn: true, canSwitchSpeaker: true),
        session: _session(caller: true),
      );
      expect(find.text(app.l.callsRinging), findsOneWidget);
      expect(tester.widget<RingPulse>(find.byType(RingPulse)).style, RingStyle.waves);
      // Bir gudok: to'lqinlar tarqaladi, keyin dam — kadr so'ralmaydi.
      await tester.pump(RingPulse.wavesActive + const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse, reason: 'resting between beats');
      await tester.pump(RingPulse.wavesRest);
      expect(SchedulerBinding.instance.hasScheduledFrame, isTrue, reason: 'the next beat');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('caller states: "No answer" (meeting, 60 s), "Declined" (1:1), then the ended reasons', (tester) async {
      final app = await _start(
        tester,
        const CallViewState(phase: CallPhase.waiting, micOn: true),
        session: _session(caller: true),
      );
      app.ctrl.emit(const CallViewState(phase: CallPhase.waiting, micOn: true, unanswered: true));
      await app.settle();
      expect(find.text(app.l.callsNoReply), findsOneWidget);
      expect(tester.widget<RingPulse>(find.byType(RingPulse)).style, RingStyle.none);
      app.ctrl.emit(const CallViewState(phase: CallPhase.waiting, micOn: true, rejected: true));
      await app.settle();
      expect(find.text(app.l.callsRejected), findsOneWidget);
      app.ctrl.emit(const CallViewState(phase: CallPhase.ended, endReason: CallEndReason.declined));
      await tester.pump();
      expect(find.text(app.l.callsRejected), findsOneWidget);
      await app.settle(const Duration(milliseconds: 1600));
      await app.settle();
      expect(find.byType(CallScreen), findsNothing, reason: 'closes by itself');
      expect(app.container.read(activeCallProvider), isNull);
    });

    testWidgets('live: the timer; Speaker, Mute and Video reach the controller and turn white when on', (tester) async {
      final app = await _start(
        tester,
        CallViewState(
          phase: CallPhase.live,
          micOn: true,
          canSwitchSpeaker: true,
          startedAt: _ago(4, 12),
          peers: const [_peer],
        ),
      );
      expect(_clockText((t) => t, 4, 12), findsOneWidget);
      RingActionButton button(String label) => tester.widget<RingActionButton>(
        find.ancestor(of: find.byTooltip(label), matching: find.byType(RingActionButton)),
      );
      expect(button(app.l.callsSpeaker).kind, CallButtonKind.glass);
      await tester.tap(find.byTooltip(app.l.callsSpeaker));
      await tester.tap(find.byTooltip(app.l.callsMute));
      await tester.tap(find.byTooltip(app.l.callsModeVideo));
      await app.settle();
      expect(app.log, ['speaker', 'mic', 'camera']);
      expect(button(app.l.callsSpeaker).kind, CallButtonKind.selected);
      expect(button(app.l.callsMute).kind, CallButtonKind.selected);
      expect(button(app.l.callsModeVideo).kind, CallButtonKind.selected);
      // Yozuv ham bosiladi.
      await tester.tap(find.text(app.l.callsMute));
      await app.settle();
      expect(app.log.last, 'mic');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the other side hangs up: "Call ended · 03:12" (frozen), everything dim, closes after 1.5 s', (
      tester,
    ) async {
      final app = await _start(
        tester,
        CallViewState(phase: CallPhase.live, micOn: true, startedAt: _ago(3, 12), peers: const [_peer]),
      );
      final started = _ago(3, 12);
      app.ctrl.emit(CallViewState(phase: CallPhase.ended, startedAt: started, endReason: CallEndReason.remoteEnded));
      await tester.pump();
      expect(_clockText(app.l.callsEndedTime, 3, 12), findsOneWidget);
      final frozen = tester.widget<Text>(_clockText(app.l.callsEndedTime, 3, 12)).data!;
      for (final b in tester.widgetList<RingActionButton>(find.byType(RingActionButton))) {
        expect(b.kind, CallButtonKind.off, reason: b.label);
        expect(b.onPressed, isNull, reason: b.label);
      }
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(frozen), findsOneWidget, reason: 'the duration does not run on');
      await app.settle(const Duration(milliseconds: 600));
      await app.settle();
      expect(find.byType(CallScreen), findsNothing);
      expect(app.container.read(activeCallProvider), isNull);
    });

    testWidgets('hung up elsewhere (the notification\'s End button): the screen still closes by itself', (
      tester,
    ) async {
      final app = await _start(
        tester,
        CallViewState(phase: CallPhase.live, micOn: true, startedAt: _ago(0, 40), peers: const [_peer]),
      );
      app.ctrl.emit(
        CallViewState(phase: CallPhase.ended, endedByMe: true, endReason: CallEndReason.hungUp, startedAt: _ago(0, 40)),
      );
      await tester.pump();
      expect(_clockText(app.l.callsEndedTime, 0, 40), findsOneWidget);
      await app.settle(const Duration(milliseconds: 1100));
      await app.settle();
      expect(find.byType(CallScreen), findsNothing);
      expect(app.container.read(activeCallProvider), isNull);
    });

    testWidgets('ends while the audio-route sheet is open: the sheet and the screen close by themselves', (
      tester,
    ) async {
      final app = await _start(
        tester,
        CallViewState(phase: CallPhase.live, micOn: true, startedAt: _ago(1, 0), peers: const [_peer]),
        headset: const CallHeadset(connected: true, name: 'AirPods Pro'),
      );
      await app.settle();
      await tester.tap(find.byTooltip(app.l.callsAudioOut));
      await app.settle();
      expect(find.byType(CallAudioRouteSheet), findsOneWidget);
      app.ctrl.emit(const CallViewState(phase: CallPhase.ended, endReason: CallEndReason.remoteEnded));
      await tester.pump();
      await app.settle(const Duration(milliseconds: 1600));
      await app.settle();
      expect(find.byType(CallAudioRouteSheet), findsNothing);
      expect(find.byType(CallScreen), findsNothing);
      expect(find.text('home'), findsOneWidget);
      expect(app.container.read(activeCallProvider), isNull);
    });

    testWidgets(
      'a headset turns "Speaker" into "Audio": the sheet shows its name; Speaker there turns the speaker on',
      (tester) async {
        final app = await _start(
          tester,
          CallViewState(phase: CallPhase.live, micOn: true, startedAt: _ago(1, 0), peers: const [_peer]),
          headset: const CallHeadset(connected: true, name: 'AirPods Pro'),
        );
        await app.settle();
        expect(find.byTooltip(app.l.callsSpeaker), findsNothing);
        await tester.tap(find.byTooltip(app.l.callsAudioOut));
        await app.settle();
        expect(find.text('AirPods Pro'), findsOneWidget);
        expect(find.text(app.l.callsRouteTitle), findsOneWidget);
        await tester.tap(
          find.descendant(of: find.byType(CallAudioRouteSheet), matching: find.text(app.l.callsSpeaker)),
        );
        await app.settle();
        expect(find.byType(CallAudioRouteSheet), findsNothing);
        expect(app.log, ['speaker']);
        expect(app.container.read(callControllerProvider(_open)).speakerOn, isTrue);
        // Yana ochilsa — karnay tanlangan; quloqchin tanlansa — karnay o'chadi.
        await tester.tap(find.byTooltip(app.l.callsAudioOut));
        await app.settle();
        await tester.tap(find.text('AirPods Pro'));
        await app.settle();
        expect(app.log, ['speaker', 'speaker']);
        expect(app.container.read(callControllerProvider(_open)).speakerOn, isFalse);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('Minimize and the system back keep the call going behind "Back to call"', (tester) async {
      final app = await _start(
        tester,
        CallViewState(phase: CallPhase.live, micOn: true, startedAt: _ago(3, 21), peers: const [_peer]),
      );
      await tester.tap(find.byTooltip(app.l.callsMinimize));
      await app.settle();
      expect(find.byType(CallScreen), findsNothing);
      expect(find.byType(CallReturnPill), findsOneWidget);
      expect(_clockText(app.l.callsBackToCallTime, 3, 21), findsOneWidget);
      expect(app.log, isEmpty, reason: 'nothing hung up');
      expect(app.container.read(activeCallProvider), isNotNull);

      await tester.tap(find.byType(CallReturnPill));
      await app.settle();
      expect(find.byType(CallScreen), findsOneWidget);
      // Tizimning "orqaga"si — ham kichraytirish (tasdiqsiz).
      final popped = await tester.binding.handlePopRoute();
      expect(popped, isTrue);
      await app.settle();
      expect(find.byType(CallScreen), findsNothing);
      expect(find.byType(CallReturnPill), findsOneWidget);
      expect(app.log, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Chat opens the meeting chat; inside, "Open the room chat" opens the room\'s chat over the call '
        '(the call goes on); back — the call screen again', (tester) async {
      final app = await _start(
        tester,
        CallViewState(phase: CallPhase.live, micOn: true, startedAt: _ago(1, 0), peers: const [_peer]),
      );
      // Xona a'zosi: qo'ng'iroq holati o'qilgan.
      app.container.read(callMetaProvider(_open).notifier).publish(fakeCallInfo(people: const {'u-client': 'joined'}));
      await tester.tap(find.byTooltip(app.l.callsChat));
      await app.settle();
      expect(find.byType(CallChatSheet), findsOneWidget);
      expect(find.text(app.l.callRoomChatEmpty), findsOneWidget);
      await tester.tap(find.text(app.l.callRoomRoomChat));
      await app.settle();
      expect(find.byType(CallChatSheet), findsNothing);
      expect(find.text('chat room-1'), findsOneWidget);
      expect(find.byType(CallReturnPill), findsOneWidget);
      expect(app.container.read(activeCallProvider), isNotNull);
      app.router.pop();
      await app.settle();
      expect(find.byType(CallScreen), findsOneWidget);
      expect(find.byType(CallReturnPill), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no chat room (or not a member) — the meeting chat still works, without the room chat link', (
      tester,
    ) async {
      final app = await _start(
        tester,
        CallViewState(phase: CallPhase.live, micOn: true, startedAt: _ago(1, 0), peers: const [_peer]),
        session: _session(roomId: ''),
      );
      final chat = tester.widget<RingActionButton>(
        find.ancestor(of: find.byTooltip(app.l.callsChat), matching: find.byType(RingActionButton)),
      );
      expect(chat.onPressed, isNotNull);
      await tester.tap(find.byTooltip(app.l.callsChat));
      await app.settle();
      expect(find.byType(CallChatSheet), findsOneWidget);
      expect(find.text(app.l.callRoomRoomChat), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
      'reconnecting: "Reconnecting…" with the hint and a dashed ring; a dropped call offers Reconnect / End',
      (tester) async {
        final app = await _start(
          tester,
          CallViewState(phase: CallPhase.reconnecting, micOn: true, startedAt: _ago(1, 0), peers: const [_peer]),
        );
        expect(find.text(app.l.callsReconnecting), findsOneWidget);
        expect(find.text(app.l.callsReconnectingHint), findsOneWidget);
        expect(tester.widget<RingPulse>(find.byType(RingPulse)).style, RingStyle.dashed);

        app.ctrl.emit(const CallViewState(phase: CallPhase.failed, dropped: true));
        await app.settle();
        expect(find.text(app.l.callsLost), findsOneWidget);
        expect(find.text(app.l.callsDroppedHint), findsOneWidget);
        await tester.tap(find.byTooltip(app.l.callsReconnect));
        await app.settle();
        expect(app.log, ['retry']);
        expect(find.text(app.l.callsConnecting), findsOneWidget);

        app.ctrl.emit(const CallViewState(phase: CallPhase.failed));
        await app.settle();
        expect(find.text(app.l.callsCantConnect), findsOneWidget);
        await tester.tap(find.byTooltip(app.l.callsEnd));
        await app.settle();
        expect(app.log, contains('leaveFailed'));
        expect(find.byType(CallScreen), findsNothing);
        expect(app.container.read(activeCallProvider), isNull);
      },
    );

    testWidgets('remote video: full-screen stage, name and timer on top, the panel; the own camera window is dragged '
        'and snaps to the nearest corner', (tester) async {
      final app = await _start(
        tester,
        CallViewState(
          phase: CallPhase.live,
          micOn: true,
          camOn: true,
          videoAllowed: true,
          speakerOn: true,
          canSwitchSpeaker: true,
          canSwitchCamera: true,
          startedAt: _ago(4, 12),
          localVideo: _FakeTrack(),
          peers: [CallPeer(identity: 'u-adv', name: _lawyer, speaking: false, micMuted: false, video: _FakeTrack())],
        ),
        overrides: const [],
      );
      expect(find.byType(CallTopBar), findsOneWidget);
      expect(find.byType(CallControlBar), findsOneWidget);
      final selfFinder = find.byType(CallSelfView);
      CallSelfViewState self() => tester.state<CallSelfViewState>(selfFinder);
      expect(self().corner, Alignment.bottomRight);
      await tester.drag(selfFinder, const Offset(-600, -400));
      await app.settle();
      expect(self().corner, Alignment.topLeft);
      // Tez otilsa — o'sha tomonga (qisqa siljish bo'lsa ham).
      await tester.fling(selfFinder, const Offset(150, 0), 2000);
      await app.settle();
      expect(self().corner, Alignment.topRight);

      await tester.tap(find.byTooltip(app.l.callsSwitchCam));
      await tester.tap(find.byTooltip(app.l.callsCamOff));
      await app.settle();
      expect(app.log, ['flip', 'camera']);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('"X joined / left" toasts: not for the first arrival, not for the last to leave', (tester) async {
      final app = await _start(tester, const CallViewState(phase: CallPhase.waiting, micOn: true));
      final t0 = _ago(1, 0);
      app.ctrl.emit(CallViewState(phase: CallPhase.live, micOn: true, startedAt: t0, peers: const [_peer]));
      await app.settle();
      expect(find.text(app.l.callsJoined(_lawyer)), findsNothing, reason: 'the first one is the answer');
      const second = CallPeer(identity: 'u-2', name: 'Aziz Karimov', speaking: false, micMuted: false);
      app.ctrl.emit(CallViewState(phase: CallPhase.live, micOn: true, startedAt: t0, peers: const [_peer, second]));
      await app.settle();
      expect(find.text(app.l.callsJoined('Aziz Karimov')), findsOneWidget);
      app.ctrl.emit(CallViewState(phase: CallPhase.live, micOn: true, startedAt: t0, peers: const [_peer]));
      await app.settle();
      expect(find.text(app.l.callsLeft('Aziz Karimov')), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text(app.l.callsLeft('Aziz Karimov')), findsNothing, reason: 'a toast goes away');
      app.ctrl.emit(CallViewState(phase: CallPhase.live, micOn: true, startedAt: t0, emptyLeft: 10));
      await app.settle();
      expect(find.text(app.l.callsLeft(_lawyer)), findsNothing, reason: 'the empty-room countdown says it');
      expect(find.text(app.l.callsEmptyEnding(10)), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    // MOBILE §7.2: `call.extended` endi ikkala tomonga keladi — uzaytirgan
    // tashkilotchi ham, to'lagan mijoz ham "Uchrashuv uzaytirildi" ni ko'radi.
    for (final caller in [true, false]) {
      testWidgets('"Meeting extended" shows on both sides (${caller ? 'host' : 'paying client'}), once per extension', (
        tester,
      ) async {
        final t0 = _ago(10, 0);
        final live = CallViewState(phase: CallPhase.live, micOn: true, startedAt: t0, peers: const [_peer]);
        final app = await _start(tester, live, session: _session(caller: caller));
        expect(find.text(app.l.callRoomExtendedToast), findsNothing);
        app.ctrl.emit(live.copyWith(extendedSeq: 1));
        await app.settle();
        expect(find.text(app.l.callRoomExtendedToast), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        expect(find.text(app.l.callRoomExtendedToast), findsNothing, reason: 'a toast goes away');
        // Boshqa o'zgarish — xabar qaytmaydi; yangi uzaytirish — yana.
        app.ctrl.emit(live.copyWith(extendedSeq: 1, micOn: false));
        await app.settle();
        expect(find.text(app.l.callRoomExtendedToast), findsNothing);
        app.ctrl.emit(live.copyWith(extendedSeq: 2));
        await app.settle();
        expect(find.text(app.l.callRoomExtendedToast), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('state notices: paused, muted by the host, no microphone permission', (tester) async {
      final app = await _start(
        tester,
        CallViewState(
          phase: CallPhase.live,
          startedAt: _ago(1, 0),
          peers: const [_peer],
          paused: true,
          hostMuted: true,
          micDenied: true,
        ),
      );
      expect(find.text(app.l.callsPaused), findsOneWidget);
      expect(find.text(app.l.callsMutedByHost), findsOneWidget);
      expect(find.text(app.l.callsMicDenied), findsOneWidget);
      final mute = tester.widget<RingActionButton>(
        find.ancestor(of: find.byTooltip(app.l.callsMute), matching: find.byType(RingActionButton)),
      );
      expect(mute.onPressed, isNull, reason: 'the host muted me — I cannot unmute');
      expect(mute.kind, CallButtonKind.selected);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('second call during a call', () {
    testWidgets('a card on top: Decline (PATCH declined) and Accept (ends the current call first)', (tester) async {
      final app = await _start(
        tester,
        CallViewState(phase: CallPhase.live, micOn: true, startedAt: _ago(1, 0), peers: const [_peer]),
      );
      final waiting = app.container.read(waitingCallProvider.notifier);
      waiting.offer(IncomingCall.fromJson(_ringPayload(callId: 'call-2', name: 'Aziz Karimov')));
      await app.settle();
      expect(find.byType(WaitingCallCapsule), findsOneWidget);
      expect(find.text('Aziz Karimov'), findsOneWidget);
      expect(find.text(app.l.callsEndsCurrent), findsOneWidget);
      await tester.tap(find.text(app.l.callsDecline));
      await app.settle();
      expect(find.byType(WaitingCallCapsule), findsNothing);
      expect(app.repo.declined, ['room-1/call-2/u-client']);
      expect(find.byType(CallScreen), findsOneWidget, reason: 'the current call goes on');

      waiting.offer(IncomingCall.fromJson(_ringPayload(callId: 'call-3', name: 'Aziz Karimov')));
      await app.settle();
      await tester.tap(find.text(app.l.callsAccept));
      await app.settle();
      await app.settle();
      expect(app.log, contains('hangUp'), reason: 'the current call is ended first');
      expect(app.repo.joined, ['room-1/call-3']);
      expect(app.container.read(activeCallProvider)?.session.sessionId, 'call-3');
      expect(find.byType(WaitingCallCapsule), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });
}

Map<String, dynamic> _ringPayload({bool video = false, String callId = 'call-1', String name = _lawyer}) => {
  'room_id': 'room-1',
  'call_id': callId,
  'call_type': video ? 'video' : 'audio',
  'caller_name': name,
  'caller_user_id': 'u-adv',
};
