import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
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
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/recording/recording_files.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_intents.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/locked_call_layer.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_notice.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_rec_chip.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/call_record_action.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_done_card.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_dot.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_prompt_card.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_waiting_notice.dart';

import '../../../../test_preview/fakes/recording_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../call_fakes.dart';
import 'rec_fakes.dart';

// Uchrashuvni yozib olish YANGI ("iPhone" uslubidagi) qo'ng'iroq ekranida
// (8-band, 2026-11-21): tugma tepada o'ngda (video'da — "Chat" ostida),
// "kim yozmoqda" kapsulasi, rozilik/ruxsat kartasi qo'ng'iroq ustida pastda,
// o'zimning kutishim va "Saqlandi" — xabarlar qatorida, ilova qulfi ustida,
// qo'ng'iroqdan keyin «Uchrashuv yozuvi saqlandi · Ochish».
// Joylashuv: 320–430 pt × uz / uz_Cyrl / ru / en (+ uz_Latn) × ×1 / ×1,3 / ×2,
// haqiqiy shriftlar — kesilmaydi, so'z bo'linmaydi, tugmalar ≥ 48 pt va
// ekranda, tugma avatar va ismga tegmaydi.

const _lawyer = 'Dilnoza Rahimova';

CallSession _session() => const CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example',
  token: 'tok',
  room: 'lk-room',
  callType: 'audio',
  title: _lawyer,
  roomId: 'room-1',
);

const _peer = CallPeer(identity: 's1', name: 'Salim Nazarov', speaking: false, micMuted: false);

/// Holat qotirilgan qo'ng'iroq; amallar (yozib olish ham) jurnalga.
class _Rec extends CallController {
  _Rec(super.session, this.initial, this.log);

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
  Future<void> hangUp() async {
    log.add('hangUp');
    state = state.copyWith(phase: CallPhase.ended, endedByMe: true, endReason: CallEndReason.hungUp);
  }

  @override
  void leaveFailed() => log.add('leaveFailed');

  @override
  RecIntents get recIntents => RecIntents(
    start: () async => log.add('rec.start'),
    stop: () async => log.add('rec.stop'),
    cancel: () => log.add('rec.cancel'),
    answerApprover: (id, ok) async => log.add('approver $id $ok'),
    answerConsent: (id, ok) async => log.add('consent $id $ok'),
    dismissDone: () => log.add('rec.dismiss'),
  );
}

class _NoWatcher extends IncomingCallWatcher {
  @override
  IncomingCall? build() => null;
}

/// Video kadri o'rnida (LiveKit renderer'siz).
class _FakeTrack implements lk.VideoTrack {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CallViewState _live(CallRecState rec, {List<CallPeer> peers = const [_peer]}) => CallViewState(
  phase: CallPhase.live,
  micOn: true,
  speakerOn: true,
  canSwitchSpeaker: true,
  startedAt: DateTime(2026, 11, 21, 14, 5),
  peers: peers,
  rec: rec,
);

/// "Ular yozmoqda" + menga rozilik so'rovi (qulf ustida).
final _othersAndConsent = CallRecState(
  prompts: RecStates.consentForClient.prompts,
  recBy: RecStates.othersForClient.recBy,
  audience: RecAudience.client,
  canStart: true,
);

/// Yozib olish vidjetidagi matnlar: "…" yo'q, so'z o'rtasidan bo'linmaydi.
void _expectWholeRecText(WidgetTester tester, String why) {
  final recWidgets = [
    find.byType(CallRecChip),
    find.byType(RecPromptCard),
    find.byType(RecWaitingNotice),
    find.byType(RecDoneCard),
  ];
  for (final f in recWidgets) {
    for (final e in find.descendant(of: f, matching: find.byType(RichText)).evaluate()) {
      final p = e.renderObject! as RenderParagraph;
      if (!p.attached || !p.hasSize) continue;
      final text = p.text.toPlainText();
      expect(text.contains('…'), isFalse, reason: '$why: "$text" has an ellipsis');
      expect(
        p.getMinIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(p.size.width + 0.5),
        reason: '$why: "$text" splits a word',
      );
    }
  }
  for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
    expect(p.didExceedMaxLines, isFalse, reason: '$why: "${p.text.toPlainText()}" is cut');
  }
}

/// Qutining to'liq ekranda ekanligi.
void _expectOnScreen(Rect r, Size screen, String why) {
  final bounds = (Offset.zero & screen).inflate(0.5);
  expect(bounds.contains(r.topLeft) && bounds.contains(r.bottomRight), isTrue, reason: '$why: $r off $screen');
}

void main() {
  setUp(() => CallRecChip.debugClock = () => recPreviewNow);
  tearDown(() => CallRecChip.debugClock = null);

  group('layout (real fonts)', () {
    setUpAll(loadPreviewFonts);

    const screens = [
      (Size(320, 568), EdgeInsets.only(top: 20)),
      (Size(375, 667), EdgeInsets.only(top: 20)),
      (Size(393, 852), EdgeInsets.only(top: 59, bottom: 34)),
      (Size(430, 932), EdgeInsets.only(top: 59, bottom: 34)),
    ];

    Future<ProviderContainer> pump(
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
          key: UniqueKey(),
          retry: (_, _) => null,
          overrides: [
            sessionProvider.overrideWith(SignedInClient.new),
            userSocketProvider.overrideWithValue(FakeUserSocket()),
            callsRepositoryProvider.overrideWithValue(FakeCallsRepository()),
            incomingCallWatcherProvider.overrideWith(_NoWatcher.new),
            callHeadsetProvider.overrideWith((ref) => Stream.value(const CallHeadset())),
            recordingFilesProvider.overrideWithValue(FakeRecordingFiles()),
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
      return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)), listen: false);
    }

    final audio = <String, CallRecState>{
      'idle lawyer': RecStates.idleSeller,
      'mine recording': RecStates.recording,
      'mine and others': RecStates.both,
      'waiting for consent': RecStates.consentingSeller,
      'saved': RecStates.done,
      'consent request': RecStates.consentForClient,
      'permission request': RecStates.askForSeller,
    };

    void check(WidgetTester tester, Size size, EdgeInsets pad, String why, CallRecState rec, {bool video = false}) {
      expect(tester.takeException(), isNull, reason: why);
      _expectWholeRecText(tester, why);
      // Yozib olish tugmasi: suhbat davomida, ≥ 48 pt, ekranda; audio'da avatar va ismga tegmaydi.
      final action = find.byType(CallRecordAction);
      expect(action, findsOneWidget, reason: why);
      final button = tester.getRect(action);
      expect(button.shortestSide, greaterThanOrEqualTo(48), reason: '$why: record button');
      _expectOnScreen(button, size, '$why: record button');
      expect(button.top, greaterThanOrEqualTo(pad.top), reason: '$why: under the status bar');
      if (!video) {
        expect(button.overlaps(tester.getRect(find.byType(CallAvatar))), isFalse, reason: '$why: avatar');
        expect(button.overlaps(tester.getRect(find.byType(CallName))), isFalse, reason: '$why: name');
      }
      // "Kim yozmoqda" kapsulasi — ekran ichida.
      if (CallRecChip.shows(rec)) {
        for (final e in find.byType(CallRecChip).evaluate()) {
          final r = tester.getRect(find.byWidget(e.widget));
          expect(r.width, lessThanOrEqualTo(size.width), reason: '$why: capsule');
        }
      }
      // Menga kelgan so'rov — pastda karta: to'liq ekranda, tugmalari ≥ 48 pt.
      if (RecPromptCard.shows(rec)) {
        final card = tester.getRect(find.byType(RecCard));
        _expectOnScreen(card, size, '$why: card');
        expect(card.top, greaterThanOrEqualTo(pad.top), reason: '$why: the card stays under the status bar');
        final buttons = find.byType(RecCardButton);
        expect(buttons, findsNWidgets(2), reason: why);
        for (final e in buttons.evaluate()) {
          final r = tester.getRect(find.byWidget(e.widget));
          expect(r.height, greaterThanOrEqualTo(48), reason: '$why: card button');
          _expectOnScreen(r, size, '$why: card button');
        }
      } else {
        expect(find.byType(RecCard), findsNothing, reason: why);
      }
      if (RecWaitingNotice.shows(rec)) expect(find.byType(RecWaitingNotice), findsOneWidget, reason: why);
    }

    for (final (size, pad) in screens) {
      for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en', if (size.width == 375) 'uz_Latn']) {
        for (final scale in const [1.0, 1.3, 2.0]) {
          testWidgets('nothing is cut, the record button and the card fit '
              '(${size.width.toInt()}×${size.height.toInt()}, $lang, text ×$scale)', (tester) async {
            for (final e in audio.entries) {
              await pump(tester, size, pad, lang, scale, CallScreen(session: _session()), [
                callControllerProvider.overrideWith2((s) => _Rec(s, _live(e.value), [])),
              ]);
              check(tester, size, pad, e.key, e.value);
            }
            // Video: katak (ikki kishi), yozayotganlar va so'rov.
            final videoRec = CallRecState(
              prompts: RecStates.askForSeller.prompts,
              recBy: const {'s1': 'Salim Nazarov'},
              audience: RecAudience.sellerWithClients,
              canStart: true,
            );
            await pump(tester, size, pad, lang, scale, CallScreen(session: _session()), [
              callControllerProvider.overrideWith2(
                (s) => _Rec(
                  s,
                  _live(
                    videoRec,
                    peers: [
                      CallPeer(
                        identity: 's1',
                        name: 'Salim Nazarov',
                        speaking: false,
                        micMuted: false,
                        video: _FakeTrack(),
                      ),
                      const CallPeer(identity: 'c1', name: 'Aziz Karimov', speaking: true, micMuted: true),
                    ],
                  ).copyWith(videoAllowed: true),
                  [],
                ),
              ),
            ]);
            check(tester, size, pad, 'video', videoRec, video: true);
            // Qulf ustida: kapsula va rozilik kartasi, tugma yo'q.
            final container = await pump(tester, size, pad, lang, scale, LockedCallLayer(onUnlock: () {}), [
              callControllerProvider.overrideWith2((s) => _Rec(s, _live(_othersAndConsent), [])),
            ]);
            unawaited(container.read(activeCallProvider.notifier).open(_session()));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 300));
            expect(tester.takeException(), isNull, reason: 'locked');
            _expectWholeRecText(tester, 'locked');
            expect(find.byType(CallRecordAction), findsNothing, reason: 'locked: no record button');
            expect(find.byType(CallRecChip), findsOneWidget, reason: 'locked: everyone sees who records');
            _expectOnScreen(tester.getRect(find.byType(RecCard)), size, 'locked card');
            await tester.pumpWidget(const SizedBox());
          });
        }
      }
    }
  });

  group('behaviour', () {
    /// Haqiqiy router (bosh sahifa, chat, "Uchrashuv yozuvlari"), ildiz
    /// kalitlari (`rootNavigatorKey`, `rootMessengerKey`) va `CallHost`.
    Future<({ProviderContainer container, List<String> log, _Rec Function() ctrl, AppLocalizations l})> start(
      WidgetTester tester,
      CallViewState initial,
    ) async {
      final log = <String>[];
      final router = GoRouter(
        navigatorKey: rootNavigatorKey,
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('home')),
          ),
          GoRoute(
            path: '/c/chats/:id',
            builder: (_, s) => Scaffold(body: Text('chat ${s.pathParameters['id']}')),
          ),
          GoRoute(
            path: Routes.recordings,
            builder: (_, _) => const Scaffold(body: Text('recordings page')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            sessionProvider.overrideWith(SignedInClient.new),
            userSocketProvider.overrideWithValue(FakeUserSocket()),
            callsRepositoryProvider.overrideWithValue(FakeCallsRepository()),
            incomingCallWatcherProvider.overrideWith(_NoWatcher.new),
            callHeadsetProvider.overrideWith((ref) => Stream.value(const CallHeadset())),
            recordingFilesProvider.overrideWithValue(FakeRecordingFiles()),
            callControllerProvider.overrideWith2((s) => _Rec(s, initial, log)),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            scaffoldMessengerKey: rootMessengerKey,
            locale: const Locale('uz'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            builder: (_, child) => CallVideoScope(
              builder: (_, _) => const ColoredBox(color: AppColors.callShade),
              child: CallHost(child: child!),
            ),
          ),
        ),
      );
      final container = ProviderScope.containerOf(tester.element(find.text('home')), listen: false);
      final session = _session();
      unawaited(container.read(activeCallProvider.notifier).open(session));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final l = AppLocalizations.of(tester.element(find.byType(CallHost)));
      return (
        container: container,
        log: log,
        ctrl: () => container.read(callControllerProvider(session).notifier) as _Rec,
        l: l,
      );
    }

    Future<void> settle(WidgetTester tester, [Duration d = const Duration(milliseconds: 600)]) async {
      await tester.pump();
      await tester.pump(d);
    }

    testWidgets('the record button sits top right: start sheet → consent request; recording → red stop → stop', (
      tester,
    ) async {
      final app = await start(tester, _live(RecStates.idleSeller));
      final action = find.byType(CallRecordAction);
      expect(find.byTooltip(app.l.callRecordingStart), findsOneWidget);
      final screen = tester.getSize(find.byType(CallScreen));
      expect(tester.getRect(action).center.dx, greaterThan(screen.width * 0.75), reason: 'top right');
      expect(tester.getRect(action).center.dy, lessThan(screen.height * 0.2));
      await tester.tap(action);
      await settle(tester);
      expect(find.text(app.l.callRecordingStartTitle), findsOneWidget);
      expect(find.text(app.l.callRecordingWebNote), findsOneWidget, reason: 'the web-client rule is said up front');
      await tester.tap(find.text(app.l.callRecordingAskConsent));
      await settle(tester);
      expect(app.log, ['rec.start']);

      app.ctrl().emit(_live(RecStates.recording));
      await settle(tester);
      expect(find.byTooltip(app.l.callRecordingStop), findsOneWidget);
      expect(
        find.descendant(of: find.byType(CallRecChip), matching: find.textContaining('01:23')),
        findsOneWidget,
        reason: 'the red-dot capsule with my timer',
      );
      await tester.tap(action);
      await settle(tester);
      await tester.tap(find.text(app.l.callRecordingStopConfirm));
      await settle(tester);
      expect(app.log, ['rec.start', 'rec.stop']);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('everyone sees who records: a red-dot capsule; in the video grid a dot by the name', (tester) async {
      final app = await start(tester, _live(RecStates.othersForClient));
      expect(find.text(app.l.callRecordingByOthers('Salim Nazarov')), findsOneWidget);
      expect(find.descendant(of: find.byType(CallRecChip), matching: find.byType(RecDot)), findsOneWidget);
      app.ctrl().emit(
        _live(
          RecStates.othersForClient,
          peers: [
            const CallPeer(identity: 's1', name: 'Salim Nazarov', speaking: false, micMuted: false),
            const CallPeer(identity: 'c2', name: 'Aziz Karimov', speaking: false, micMuted: false),
          ],
        ),
      );
      await settle(tester);
      final salim = find.ancestor(of: find.text('Salim Nazarov'), matching: find.byType(CallPeerTile));
      expect(find.descendant(of: salim, matching: find.byType(RecDot)), findsOneWidget);
      final aziz = find.ancestor(of: find.text('Aziz Karimov'), matching: find.byType(CallPeerTile));
      expect(find.descendant(of: aziz, matching: find.byType(RecDot)), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a consent request is a card over the call: Roziman / Rozi emasman reach the controller', (
      tester,
    ) async {
      final app = await start(tester, _live(RecStates.consentForClient));
      expect(find.text(app.l.callRecordingConsentTitle('Salim Nazarov')), findsOneWidget);
      expect(find.text(app.l.callRecordingSeconds(28)), findsOneWidget);
      // Karta qo'ng'iroq ustida, pastda.
      final screen = tester.getSize(find.byType(CallScreen));
      expect(tester.getRect(find.byType(RecCard)).bottom, greaterThan(screen.height * 0.8));
      await tester.tap(find.text(app.l.callRecordingConsentYes));
      await tester.tap(find.text(app.l.callRecordingConsentNo));
      expect(app.log, ['consent a1b2c3d4 true', 'consent a1b2c3d4 false']);
      app.ctrl().emit(_live(RecStates.idleClient));
      await settle(tester);
      expect(find.byType(RecCard), findsNothing, reason: 'answered — the card goes');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a lawyer gets the client\'s permission request the same way', (tester) async {
      final app = await start(tester, _live(RecStates.askForSeller));
      expect(find.text(app.l.callRecordingAskTitle('Aziz Karimov')), findsOneWidget);
      await tester.tap(find.text(app.l.callRecordingAllow));
      expect(app.log, ['approver c1 true']);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('my own wait is a notice: the call buttons keep working; cancel', (tester) async {
      final app = await start(tester, _live(RecStates.consentingSeller));
      expect(find.text(app.l.callRecordingWaitingConsent), findsOneWidget);
      expect(find.byType(RecCard), findsNothing, reason: 'nothing covers the controls');
      await tester.tap(find.byTooltip(app.l.callsMute));
      await tester.tap(find.text(app.l.commonCancel));
      expect(app.log, ['mic', 'rec.cancel']);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('one-off results are short messages on the call screen (no SnackBar)', (tester) async {
      final app = await start(tester, _live(RecStates.idleSeller));
      app.ctrl().emit(
        _live(
          RecStates.recording.copyWith(
            notice: const RecNotice(RecNoticeKind.consentGiven, name: 'Aziz Karimov', seq: 1),
          ),
        ),
      );
      await settle(tester);
      final text = app.l.callRecordingConsentGiven('Aziz Karimov');
      expect(find.widgetWithText(CallNotice, text), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tester.pump(CallScreen.recToastFor);
      await tester.pump();
      expect(find.text(text), findsNothing, reason: 'it goes away');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the saved card shares and closes; after the call «Uchrashuv yozuvi saqlandi · Ochish» '
        'opens the recordings', (tester) async {
      final app = await start(tester, _live(RecStates.done));
      expect(find.descendant(of: find.byType(RecDoneCard), matching: find.textContaining('01:23')), findsOneWidget);
      await tester.tap(find.byTooltip(app.l.commonClose));
      expect(app.log, ['rec.dismiss']);

      app.ctrl().emit(_live(RecStates.done).copyWith(phase: CallPhase.ended, endReason: CallEndReason.remoteEnded));
      await settle(tester, const Duration(milliseconds: 1600));
      await settle(tester);
      expect(find.byType(CallScreen), findsNothing);
      expect(find.text(app.l.callRecordingSavedAfterCall('01:23')), findsOneWidget);
      await tester.tap(find.text(app.l.callRecordingOpen));
      await settle(tester);
      expect(find.text('recordings page'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a recording dismissed during the call gets no after-call message', (tester) async {
      final app = await start(tester, _live(RecStates.done));
      app.ctrl().emit(_live(RecStates.idleSeller));
      await settle(tester);
      app.ctrl().emit(_live(RecStates.idleSeller).copyWith(phase: CallPhase.ended));
      await settle(tester, const Duration(milliseconds: 1600));
      await settle(tester);
      expect(find.byType(CallScreen), findsNothing);
      expect(find.text(app.l.callRecordingSavedAfterCall('01:23')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('announceSavedRecording', () {
    testWidgets('still saving when the call ends: the message waits for the file', (tester) async {
      final recorder = FakeRecorder(RecLog());
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: rootMessengerKey,
          home: const Scaffold(body: Text('page')),
        ),
      );
      final l = lookupAppLocalizations(const Locale('uz'));
      final draft = await recorder.start(userId: 'u-adv');
      announceSavedRecording(recorder, l: l);
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing, reason: 'not saved yet');
      recorder.autoStop((id) => RecorderSaved(id, draft.recording.copyWith(durationMs: 83000)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(l.callRecordingSavedAfterCall('01:23')), findsOneWidget);

      // Juda qisqa — xabar yo'q (yangi ilova — eski xabarsiz).
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: rootMessengerKey,
          home: const Scaffold(body: Text('page')),
        ),
      );
      await recorder.start(userId: 'u-adv');
      announceSavedRecording(recorder, l: l);
      recorder.autoStop(RecorderTooShort.new);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SnackBar), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
