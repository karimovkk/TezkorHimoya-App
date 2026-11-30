import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/platform/call_notify.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/missed_calls.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ringing_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_listener.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/incoming_call_banner.dart';

import 'call_fakes.dart';

/// `/ws/users/me` dagi `call.incoming` (production payload shakli).
Map<String, dynamic> _ring({
  String event = 'call.incoming',
  String callId = 'call-1',
  String roomId = 'room-1',
  String caller = 'u-adv',
  String status = 'active',
  String? myStatus = 'invited',
  bool group = false,
}) => {
  'event': event,
  'room_id': roomId,
  'call_id': callId,
  'caller_user_id': caller,
  'caller_name': 'Dilshod Rahimov',
  'call': {
    'id': callId,
    'room_id': roomId,
    'status': status,
    'call_type': 'video',
    'participants': [
      {'user_id': caller, 'status': 'host', 'role': 'host', 'name': 'Dilshod Rahimov'},
      if (myStatus != null) {'user_id': 'u-client', 'status': myStatus},
      // Guruh (uchrashuv): mendan va chaqiruvchidan boshqa taklif qilingan ham bor.
      if (group) {'user_id': 'u-other', 'status': 'invited'},
    ],
  },
};

GoRouter _router() => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: Routes.clientHome,
  routes: [
    GoRoute(
      path: Routes.clientHome,
      builder: (_, _) => const Scaffold(body: Text('home')),
    ),
    GoRoute(
      path: Routes.consents,
      builder: (_, _) => const Scaffold(body: Text('consents')),
    ),
    GoRoute(
      path: '/c/chats/:id',
      builder: (_, s) => Scaffold(body: Text('chat ${s.pathParameters['id']}')),
    ),
    GoRoute(
      path: Routes.incomingCall,
      builder: (_, s) => IncomingCallScreen(payload: dict(s.extra)),
    ),
    GoRoute(
      path: Routes.meetingJoinPath,
      builder: (_, s) => Scaffold(body: Text('join ${s.uri.queryParameters['room']} ${s.uri.queryParameters['call']}')),
    ),
  ],
);

/// `CallHost` dagi banner joyi (qo'ng'iroq xostisiz — LiveKit yo'q): ilova
/// ochiq turganda jiringlash tepada banner (prototip 03).
class _BannerHost extends ConsumerWidget {
  const _BannerHost({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringing = ref.watch(ringingCallProvider);
    final show = ringing != null && !ringing.fullScreen && ref.watch(activeCallProvider) == null;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (show) Positioned(top: 40, left: 8, right: 8, child: IncomingBannerSlot(call: ringing.call)),
      ],
    );
  }
}

/// Banner tugmasi (yozuvi `Semantics` da — xostda Overlay yo'q).
Finder _bannerButton(String label) => find.descendant(
  of: find.byType(IncomingCallBanner),
  matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label),
);

Future<(GoRouter, FakeUserSocket, FakeCallsRepository)> _start(
  WidgetTester tester, {
  List<InvitedCall> invites = const [],
  List<Override> overrides = const [],
  FakeCallsRepository? repo,
}) async {
  final router = _router();
  final socket = FakeUserSocket();
  final calls = repo ?? FakeCallsRepository(invites: invites);
  await tester.pumpWidget(
    callTestApp(
      router,
      socket: socket,
      repo: calls,
      overrides: overrides,
      builder: (_, child) => IncomingCallListener(child: _BannerHost(child: child ?? const SizedBox.shrink())),
    ),
  );
  await tester.pumpAndSettle();
  return (router, socket, calls);
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(IncomingCallListener)), listen: false);

void main() {
  testWidgets('call.incoming and call.invited ring as a banner over the app (prototype 03)', (tester) async {
    final (_, socket, repo) = await _start(tester);
    expect(repo.invitedCalls, 1, reason: 'GET /calls/invited once on start');
    socket.emit(_ring());
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    expect(find.byType(IncomingCallScreen), findsNothing, reason: 'the app is open: a banner, not the full screen');
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallBanner)));
    expect(find.text('Dilshod Rahimov'), findsOneWidget);
    // Ikki kishilik taklif (chat qo'ng'irog'i suhbatdoshni taklif qiladi) — oddiy qo'ng'iroq.
    expect(find.text(l.callsLiveVideo), findsOneWidget);
    expect(find.text(l.callsIncomingMeet), findsNothing);
    expect(_container(tester).read(ringingCallProvider)?.call.callId, 'call-1');

    // Rad etilgan qo'ng'iroq qayta jiringlamaydi (call_id bo'yicha takror).
    await tester.tap(_bannerButton(l.callsDecline));
    await tester.pumpAndSettle();
    expect(repo.declined, ['room-1/call-1/u-client']);
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(_container(tester).read(ringingCallProvider), isNull);
    socket.emit(_ring(event: 'call.invited'));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsNothing);

    // Boshqa qo'ng'iroq — `call.invited` nomi bilan ham jiringlaydi; guruh — uchrashuvga taklif.
    socket.emit(_ring(event: 'call.invited', callId: 'call-2', group: true));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    expect(find.text(l.callsIncomingMeet), findsOneWidget);
  });

  testWidgets('tapping the banner opens the full ring screen; accepting there opens the call', (tester) async {
    final (router, socket, repo) = await _start(tester);
    socket.emit(_ring(myStatus: null));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dilshod Rahimov'));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallScreen), findsOneWidget);
    expect(find.byType(IncomingCallBanner), findsNothing, reason: 'one place to answer');
    expect(_container(tester).read(ringingCallProvider)?.fullScreen, isTrue);
    expect(router.state.uri.path, Routes.incomingCall);
  });

  testWidgets('"Accept" on the banner: join-token, then the call opens (not instant — from the page)', (tester) async {
    final (router, socket, repo) = await _start(tester);
    socket.emit(_ring(myStatus: null));
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallBanner)));
    await tester.tap(_bannerButton(l.callsAccept));
    await tester.pumpAndSettle();
    expect(repo.joined, ['room-1/call-1']);
    final active = _container(tester).read(activeCallProvider);
    expect(active?.session.sessionId, 'call-1');
    expect(active?.instant, isFalse);
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(router.state.uri.path, Routes.clientHome);
  });

  testWidgets('never rings for my own call, a finished call, or one I am already in', (tester) async {
    final (_, socket, _) = await _start(tester);
    socket.emit(_ring(caller: 'u-client'));
    socket.emit(_ring(callId: 'c-ended', status: 'ended'));
    socket.emit(_ring(callId: 'c-joined', myStatus: 'joined'));
    socket.emit(_ring(callId: 'c-no-room', roomId: ''));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(find.byType(IncomingCallScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('inside that room\'s chat the call rings too (like a phone — it used to be silent)', (tester) async {
    final tones = FakeTonesChannel();
    addTearDown(tones.dispose);
    final (router, socket, _) = await _start(tester, overrides: [callTonesProvider.overrideWithValue(tones.tones)]);
    router.go(Routes.clientChat('room-1'));
    await tester.pumpAndSettle();
    // Chat qo'ng'irog'i (men ishtirokchilar ro'yxatida yo'qman).
    socket.emit(_ring(myStatus: null));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    expect(tones.log.take(2), ['ringtone:on', 'vibrate:ring']);
    expect(tones.log, isNot(contains('stopAll')));

    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallBanner)));
    await tester.tap(_bannerButton(l.callsDecline));
    await tester.pumpAndSettle();
    expect(find.text('chat room-1'), findsOneWidget, reason: 'still in the chat');
    expect(tones.log.last, 'stopAll');
  });

  testWidgets('rings over the consent gate (calls are exempt); the gate is still there afterwards', (tester) async {
    final (router, socket, _) = await _start(tester);
    router.go(Routes.consents);
    await tester.pumpAndSettle();
    expect(find.text('consents'), findsOneWidget);

    socket.emit(_ring());
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsOneWidget);

    final l = AppLocalizations.of(tester.element(find.byType(IncomingCallBanner)));
    await tester.tap(_bannerButton(l.callsDecline));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(find.text('consents'), findsOneWidget);
  });

  testWidgets('a pending /calls/invited row rings when the socket said nothing', (tester) async {
    await _start(
      tester,
      invites: [
        InvitedCall.fromJson(const {
          'room_id': 'room-5',
          'call_id': 'call-5',
          'call_type': 'audio',
          'caller_name': 'Operator',
          'status': 'invited',
          'call_status': 'active',
        }),
      ],
    );
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    expect(find.text('Operator'), findsOneWidget);
  });

  testWidgets('during a call (even with its screen closed — the "Back to call" capsule) a ring is a waiting call, '
      'not a banner; when the first call is over it rings', (tester) async {
    final (_, socket, _) = await _start(tester);
    final container = _container(tester);
    const ongoing = CallSession(sessionId: 'call-0', url: 'wss://lk', token: 't', room: 'r0', callType: 'audio');
    // Qo'ng'iroq ekrani GoRouter yo'li emas — joriy yo'l bosh sahifa bo'lsa ham.
    unawaited(container.read(activeCallProvider.notifier).open(ongoing));
    socket.emit(_ring());
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(find.byType(IncomingCallScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
    expect(container.read(waitingCallProvider)?.call.callId, 'call-1');

    container.read(activeCallProvider.notifier).finish(ongoing);
    await tester.pumpAndSettle();
    expect(container.read(waitingCallProvider), isNull);
    expect(find.byType(IncomingCallBanner), findsOneWidget);
  });

  testWidgets('the poll repeats every 15 s while nothing rings', (tester) async {
    final (_, _, repo) = await _start(tester);
    expect(repo.invitedCalls, 1);
    await tester.pump(const Duration(seconds: 15));
    expect(repo.invitedCalls, 2);
  });

  group('Android: the incoming-call notification (app in the background)', () {
    late FakeNotifyChannel notify;
    setUp(() => notify = FakeNotifyChannel());
    tearDown(() => notify.dispose());

    testWidgets('every ring is registered; "Answer" there accepts and opens the call over the page', (tester) async {
      final (router, socket, repo) = await _start(
        tester,
        overrides: [callNotifyProvider.overrideWithValue(notify.notify)],
      );
      socket.emit(_ring());
      await tester.pumpAndSettle();
      expect(find.byType(IncomingCallBanner), findsOneWidget);
      final shown = notify.argsOf('showIncoming').single;
      expect(shown['callId'], 'call-1');
      expect(shown['caller'], 'Dilshod Rahimov');
      expect(shown['kind'], 'chat', reason: 'ikki kishilik taklif — oddiy qo‘ng‘iroq');
      expect(shown['callType'], 'video');

      expect(await notify.send('answer', {'callId': 'call-1', 'roomId': 'room-1', 'callType': 'video'}), 'ok');
      await tester.pumpAndSettle();
      expect(repo.joined, ['room-1/call-1']);
      expect(find.byType(IncomingCallScreen), findsNothing);
      expect(find.byType(IncomingCallBanner), findsNothing);
      expect(router.state.uri.path, Routes.clientHome);
      final active = _container(tester).read(activeCallProvider);
      expect(active?.session.sessionId, 'call-1');
      expect(active?.instant, isTrue);
      expect(notify.methods, contains('cancel'));
      // Telefon qulfi ustida ochilgan ilova qo'ng'iroq davomida qulf ustida qolsin
      // (ohang to'xtashidan oldin so'raladi).
      expect(notify.argsOf('holdOverLock').first, {'on': true});
    });

    testWidgets('opened from the notification — the full ring screen; "Decline" there declines and closes it; '
        'a stale call id is ignored', (tester) async {
      final (_, socket, repo) = await _start(tester, overrides: [callNotifyProvider.overrideWithValue(notify.notify)]);
      socket.emit(_ring());
      await tester.pumpAndSettle();
      await notify.send('decline', {'callId': 'call-old'});
      await notify.send('opened', {'callId': 'call-1'});
      await tester.pumpAndSettle();
      expect(find.byType(IncomingCallScreen), findsOneWidget, reason: 'stale decline ignored; opened — full screen');
      expect(find.byType(IncomingCallBanner), findsNothing);

      await notify.send('decline', {'callId': 'call-1'});
      await tester.pumpAndSettle();
      expect(repo.declined, ['room-1/call-1/u-client']);
      expect(find.byType(IncomingCallScreen), findsNothing);
      expect(find.text('home'), findsOneWidget);
      expect(notify.argsOf('holdOverLock').last, {'on': false}, reason: 'no call — the app goes behind the lock');
    });

    testWidgets('an answer that cannot join keeps ringing on the full ring screen with the error', (tester) async {
      final repo = FakeCallsRepository()..joinError = ApiError.network();
      final (_, socket, _) = await _start(
        tester,
        repo: repo,
        overrides: [callNotifyProvider.overrideWithValue(notify.notify)],
      );
      socket.emit(_ring());
      await tester.pumpAndSettle();
      await notify.send('answer', {'callId': 'call-1'});
      await tester.pumpAndSettle();
      expect(find.byType(IncomingCallScreen), findsOneWidget);
      expect(_container(tester).read(activeCallProvider), isNull);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(_container(tester).read(incomingCallWatcherProvider)?.callId, 'call-1');
    });
  });

  testWidgets('60 s without an answer: the banner goes and "Missed call — Dilshod Rahimov" shows', (tester) async {
    final (_, socket, _) = await _start(tester);
    socket.emit(_ring());
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    await tester.pump(const Duration(seconds: 59));
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsNothing);
    final l = AppLocalizations.of(tester.element(find.text('home')));
    expect(find.text(l.callRingMissedFrom('Dilshod Rahimov')), findsOneWidget);
    expect(_container(tester).read(missedCallsProvider).single.roomId, 'room-1');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  // MOBILE §7.3: uchrashuv 60 s da tugatilmaydi, taklif ochiq qoladi —
  // jiringlash tugagach "Uchrashuv davom etmoqda" va "Qo'shilish".
  testWidgets('a meeting that rang out: "the meeting is still on" with Join — it opens the join page', (tester) async {
    final (router, socket, _) = await _start(tester);
    socket.emit(_ring(group: true));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsNothing);
    final l = AppLocalizations.of(tester.element(find.text('home')));
    expect(find.text(l.callRingMeetingMissed('Dilshod Rahimov')), findsOneWidget);
    expect(find.text(l.callRingMissedFrom('Dilshod Rahimov')), findsNothing, reason: 'not a plain missed call');
    final missed = _container(tester).read(missedCallsProvider).single;
    expect((missed.isMeeting, missed.timedOut), (true, true));
    await tester.tap(find.widgetWithText(SnackBarAction, l.meetingsJoin));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.meetingJoinPath);
    expect(find.text('join room-1 call-1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a meeting whose organiser hung up before the answer: a plain missed call, no Join', (tester) async {
    final (_, socket, _) = await _start(tester);
    socket.emit(_ring(group: true));
    await tester.pumpAndSettle();
    socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-1'});
    await tester.pumpAndSettle();
    final l = AppLocalizations.of(tester.element(find.text('home')));
    expect(find.text(l.callRingMissedFrom('Dilshod Rahimov')), findsOneWidget);
    expect(find.widgetWithText(SnackBarAction, l.meetingsJoin), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a meeting that rang out during another call: the notice only (joining would end that call)', (
    tester,
  ) async {
    await _start(tester);
    final container = _container(tester);
    const busy = CallSession(sessionId: 'call-0', url: 'wss://lk', token: 't', room: 'r0', callType: 'audio');
    unawaited(container.read(activeCallProvider.notifier).open(busy));
    await tester.pump();
    container
        .read(missedCallsProvider.notifier)
        .record(
          MissedCall(
            roomId: 'room-1',
            callId: 'call-1',
            callType: 'video',
            at: DateTime.now(),
            callerName: 'Dilshod Rahimov',
            isMeeting: true,
            timedOut: true,
          ),
        );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final l = AppLocalizations.of(tester.element(find.text('home')));
    expect(find.text(l.callRingMeetingMissed('Dilshod Rahimov')), findsOneWidget);
    expect(find.widgetWithText(SnackBarAction, l.meetingsJoin), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('an operator call from the support chat rings; a missed one names the support service', (tester) async {
    final (_, socket, _) = await _start(tester);
    socket.emit({
      'event': 'support.call_created',
      'ticket_id': 't-1',
      'message': {
        'call_id': 'call-s',
        'room_id': 'room-s',
        'call': {'id': 'call-s', 'room_id': 'room-s', 'call_type': 'audio', 'status': 'active'},
      },
    });
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    final l = AppLocalizations.of(tester.element(find.text('home')));
    expect(find.text(l.callRingSupport), findsOneWidget);
    socket.emit({'event': 'call.ended', 'room_id': 'room-s', 'call_id': 'call-s'});
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(find.text(l.callRingMissedFrom(l.callRingSupport)), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a call opened another way (chat card, ?join=) silences the ring as answered', (tester) async {
    final tones = FakeTonesChannel();
    addTearDown(tones.dispose);
    final (_, socket, _) = await _start(tester, overrides: [callTonesProvider.overrideWithValue(tones.tones)]);
    socket.emit(_ring(myStatus: null));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    const same = CallSession(sessionId: 'call-1', url: 'wss://lk', token: 't', room: 'r1', callType: 'video');
    unawaited(_container(tester).read(activeCallProvider.notifier).open(same));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(tones.log.last, 'stopAll');
    expect(_container(tester).read(missedCallsProvider), isEmpty, reason: 'answered — not a missed call');
  });
}
