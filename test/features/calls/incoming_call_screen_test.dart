import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/chat_quick_reply.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_notice.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_quick_reply_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_action_button.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_pulse.dart';

import 'call_fakes.dart';

const _payload = {
  'room_id': 'room-1',
  'call_id': 'call-1',
  'call_type': 'audio',
  'caller_name': 'Dilshod Rahimov',
  'caller_user_id': 'u-adv',
  'kind': 'meet',
  'title': 'Tezkor advokat',
};

/// LiveKit'siz qo'ng'iroq (ekran holati — "ulanmoqda"); tugatish — darhol.
class _ScriptedCall extends CallController {
  _ScriptedCall(super.session);

  @override
  CallViewState build() => const CallViewState();

  @override
  Future<void> hangUp() async {
    state = state.copyWith(phase: CallPhase.ended, endedByMe: true);
  }

  @override
  void leaveFailed() {}
}

/// Uy sahifasi → kiruvchi qo'ng'iroq (push) → qabul qilinsa qo'ng'iroq ekrani
/// (`openCall` → `CallHost`, ildiz navigatorida oddiy sahifa).
GoRouter _router() => GoRouter(
  // Ildiz navigatori — ilovadagidek ("Xabar" chatni shu navigator orqali ochadi).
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
      path: Routes.incomingCall,
      builder: (_, s) => IncomingCallScreen(payload: dict(s.extra)),
    ),
  ],
);

Future<(GoRouter, FakeUserSocket, FakeCallsRepository)> _ringing(
  WidgetTester tester, {
  Map<String, dynamic> payload = _payload,
  FakeCallsRepository? repo,
}) async {
  final router = _router();
  final socket = FakeUserSocket();
  final calls = repo ?? FakeCallsRepository();
  await tester.pumpWidget(
    callTestApp(
      router,
      socket: socket,
      repo: calls,
      builder: (_, child) => CallHost(navigatorKey: router.routerDelegate.navigatorKey, child: child!),
      overrides: [callControllerProvider.overrideWith2(_ScriptedCall.new)],
    ),
  );
  unawaited(router.push(Routes.incomingCall, extra: payload));
  await tester.pumpAndSettle();
  return (router, socket, calls);
}

/// Oddiy chat qo'ng'irog'i (uchrashuv emas).
const _chatCall = {
  'room_id': 'room-1',
  'call_id': 'call-1',
  'call_type': 'audio',
  'caller_name': 'Dilshod Rahimov',
  'caller_user_id': 'u-adv',
};

/// SnackBar ("Qo'ng'iroq tugadi") vaqti tugashini kutadi.
Future<void> _drainSnack(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the caller and an audio meeting invite', (tester) async {
    await _ringing(tester);
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    expect(find.text('Dilshod Rahimov'), findsOneWidget);
    expect(find.text(l.callsIncomingMeetAudio), findsOneWidget);
    expect(find.text('Tezkor advokat'), findsOneWidget);
    expect(find.text(l.callsAccept), findsOneWidget);
    expect(find.text(l.callsDecline), findsOneWidget);
    expect(find.text(l.callsMessage), findsNothing, reason: 'a meeting invite has no chat reply');
    expect(tester.widget<RingPulse>(find.byType(RingPulse)).style, RingStyle.pulse);
  });

  testWidgets('decline: PATCH declined for me, ring screen closes', (tester) async {
    final (_, _, repo) = await _ringing(tester);
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    await tester.tap(find.byTooltip(l.callsDecline));
    await tester.pumpAndSettle();
    expect(repo.declined, ['room-1/call-1/u-client']);
    expect(find.byType(IncomingCallScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('accept: join-token, then the call screen takes the ring\'s place (a plain root page, no go_router '
      'extra); it survives a router refresh; afterwards — home, not the ring', (tester) async {
    final (router, _, repo) = await _ringing(tester);
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    await tester.tap(find.byTooltip(l.callsAccept));
    // Ekran "ulanmoqda" (aylanuvchi ko'rsatkich) — pumpAndSettle tugamaydi.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repo.joined, ['room-1/call-1']);
    expect(repo.declined, isEmpty);
    final screen = tester.widget<CallScreen>(find.byType(CallScreen));
    expect(screen.session.token, 'join-tok');
    expect(screen.session.isCaller, isFalse);
    expect(find.byType(IncomingCallScreen), findsNothing);
    final route = ModalRoute.of(tester.element(find.byType(CallScreen)))!;
    expect(route.settings.name, Routes.call);
    expect(route.settings, isNot(isA<Page<Object?>>()));
    expect(router.state.uri.path, '/', reason: 'the ring page is gone from go_router');
    final container = ProviderScope.containerOf(tester.element(find.byType(CallScreen)), listen: false);
    expect(container.read(activeCallProvider)!.instant, isTrue, reason: 'no slide-in over the same dark screen');

    router.refresh();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CallScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Tugatildi: uy sahifasi, jiringlash emas.
    await tester.tap(find.byTooltip(l.callsEnd));
    await tester.pumpAndSettle();
    expect(find.byType(CallScreen), findsNothing);
    expect(find.byType(IncomingCallScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
    expect(container.read(activeCallProvider), isNull);
  });

  testWidgets('call.ended for this call closes the ring screen; other calls do not', (tester) async {
    final (_, socket, repo) = await _ringing(tester);
    socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'other-call'});
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallScreen), findsOneWidget);

    socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-1'});
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
    expect(repo.declined, isEmpty);
    final l = AppLocalizations.of(tester.element(find.text('home')));
    expect(find.text(l.callsEnded), findsNothing, reason: 'a missed call — the listener names it, not "Call ended"');
    await _drainSnack(tester);
  });

  testWidgets('my participant row moving on (joined elsewhere) settles the ring', (tester) async {
    final (_, socket, _) = await _ringing(tester);
    socket.emit({
      'event': 'call.participant_updated',
      'call': {
        'id': 'call-1',
        'room_id': 'room-1',
        'status': 'active',
        'participants': [
          {'user_id': 'u-client', 'status': 'joined'},
        ],
      },
    });
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallScreen), findsNothing);
    await _drainSnack(tester);
  });

  testWidgets('a chat call: "Tezkor Himoya · audio call", the pulse keeps going (not 3 times), no buzz timer', (
    tester,
  ) async {
    await _ringing(tester, payload: _chatCall);
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    expect(find.text(l.callsKindAudio), findsOneWidget);
    expect(find.text(l.callsMessage), findsOneWidget);
    expect(find.text(l.callsNoCamera), findsNothing, reason: 'audio call');
    // 10 s dan keyin ham to'lqinlar chiqadi (avval 3 martadan keyin to'xtardi).
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(RingPulse.pulseRest);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue, reason: 'still pulsing');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('"Message": quick replies (prototype 17); a reply declines, opens this room\'s chat and is sent there', (
    tester,
  ) async {
    final (_, _, repo) = await _ringing(tester, payload: _chatCall);
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    final container = ProviderScope.containerOf(tester.element(find.byType(IncomingCallScreen)), listen: false);
    await tester.tap(find.byTooltip(l.callsMessage));
    await tester.pumpAndSettle();
    expect(find.byType(CallQuickReplySheet), findsOneWidget);
    expect(find.text(l.callsReplyTitle), findsOneWidget);
    expect(find.text(l.callsReplyHint), findsOneWidget);
    expect(repo.declined, isEmpty, reason: 'still ringing while choosing');

    await tester.tap(find.text(l.callsReplyLater));
    await tester.pumpAndSettle();
    expect(repo.declined, ['room-1/call-1/u-client']);
    expect(find.byType(IncomingCallScreen), findsNothing);
    expect(find.text('chat room-1'), findsOneWidget);
    expect(container.read(chatQuickReplyProvider), {'room-1': l.callsReplyLater});
  });

  testWidgets('"Message" → "Other message…": declines and opens the chat, nothing is sent for you', (tester) async {
    final (_, _, repo) = await _ringing(tester, payload: _chatCall);
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    final container = ProviderScope.containerOf(tester.element(find.byType(IncomingCallScreen)), listen: false);
    await tester.tap(find.byTooltip(l.callsMessage));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.callsReplyCustom));
    await tester.pumpAndSettle();
    expect(repo.declined, ['room-1/call-1/u-client']);
    expect(find.text('chat room-1'), findsOneWidget);
    expect(container.read(chatQuickReplyProvider), isEmpty);
  });

  testWidgets('"Message" sheet dismissed: the call keeps ringing', (tester) async {
    final (_, _, repo) = await _ringing(tester, payload: _chatCall);
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    await tester.tap(find.byTooltip(l.callsMessage));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 80));
    await tester.pumpAndSettle();
    expect(find.byType(CallQuickReplySheet), findsNothing);
    expect(find.byType(IncomingCallScreen), findsOneWidget);
    expect(repo.declined, isEmpty);
  });

  testWidgets('decline works while accepting (a slow join-token does not trap the user)', (tester) async {
    final gate = Completer<void>();
    final repo = FakeCallsRepository()..joinGate = gate;
    await _ringing(tester, payload: _chatCall, repo: repo);
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    await tester.tap(find.byTooltip(l.callsAccept));
    await tester.pump();
    final decline = tester.widget<RingActionButton>(
      find.ancestor(of: find.byTooltip(l.callsDecline), matching: find.byType(RingActionButton)),
    );
    expect(decline.onPressed, isNotNull);
    await tester.tap(find.byTooltip(l.callsDecline));
    await tester.pumpAndSettle();
    expect(repo.declined, ['room-1/call-1/u-client']);
    expect(find.byType(IncomingCallScreen), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CallScreen), findsNothing, reason: 'the late join-token is dropped');
  });

  testWidgets('"No camera" answers a video call as audio only: the camera is never asked for', (tester) async {
    await _ringing(tester, payload: {..._chatCall, 'call_type': 'video'});
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    expect(find.text(l.callsKindVideo), findsOneWidget);
    await tester.tap(find.byTooltip(l.callsNoCamera));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final container = ProviderScope.containerOf(tester.element(find.byType(CallScreen)), listen: false);
    final session = container.read(activeCallProvider)!.session;
    expect(session.sessionId, 'call-1');
    expect(session.isVideo, isFalse);
    expect(dict(session.raw['quality_policy'])['video_enabled'], isFalse);
    expect(session.token, 'join-tok');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an answer that cannot join keeps ringing with the reason on the screen', (tester) async {
    final repo = FakeCallsRepository()..joinError = ApiError.network();
    await _ringing(tester, payload: _chatCall, repo: repo);
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    await tester.tap(find.byTooltip(l.callsAccept));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallScreen), findsOneWidget);
    expect(find.byType(CallScreen), findsNothing);
    expect(find.widgetWithText(CallNotice, l.commonOffline), findsOneWidget);
    final accept = tester.widget<RingActionButton>(
      find.ancestor(of: find.byTooltip(l.callsAccept), matching: find.byType(RingActionButton)),
    );
    expect(accept.onPressed, isNotNull, reason: 'can try again');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a support call names the support service; the caller photo is used when there is one', (tester) async {
    await _ringing(
      tester,
      payload: {..._chatCall, 'kind': 'support', 'caller_avatar_url': 'https://cdn.example/a.jpg'},
    );
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallScreen)));
    expect(find.text(l.callRingSupport), findsOneWidget);
    expect(find.text(l.callsMessage), findsNothing, reason: 'support calls have no chat reply here');
    expect(tester.widget<CallAvatar>(find.byType(CallAvatar)).photoUrl, 'https://cdn.example/a.jpg');
    await tester.pumpWidget(const SizedBox());
  });
}
