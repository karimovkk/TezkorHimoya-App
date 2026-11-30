import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';

import '../../helpers/fake_live_activity.dart';
import 'call_fakes.dart';

// Qo'ng'iroq Live Activity'si (Dynamic Island, ekran qulfi) — 2026-11-21 dan
// ekranda emas, qo'ng'iroq darajasida (`callKeeperProvider`): ekran yo'qolsa
// (stek almashdi) ham qo'ng'iroq va uning oroli davom etadi.

/// LiveKit'siz qo'ng'iroq: holatni test beradi.
class _ScriptedCall extends CallController {
  _ScriptedCall(super.session);

  @override
  CallViewState build() => const CallViewState();

  void emit(CallViewState s) => state = s;

  @override
  Future<void> hangUp() async {
    state = state.copyWith(phase: CallPhase.ended, endedByMe: true);
  }

  @override
  void leaveFailed() {}
}

const _session = CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example',
  token: 'tok',
  room: 'lk-room',
  callType: 'audio',
  title: 'Tezkor advokat',
  roomId: 'room-1',
  isCaller: true,
);
const _key = 'call:call-1';
const _peer = CallPeer(identity: 'u-adv', name: 'Dilnoza Rahimova', speaking: false, micMuted: false);

/// Uy sahifasi ustida qo'ng'iroq ekrani (ulanmoqda) — `openCall` va
/// [CallHost] orqali (ilovadagidek). `/other` — boshqa stek (ekran yo'qoladi).
Future<(GoRouter, FakeLiveActivityService, _ScriptedCall, ProviderContainer)> _open(WidgetTester tester) async {
  final live = FakeLiveActivityService();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/other',
        builder: (_, _) => const Scaffold(body: Text('other')),
      ),
    ],
  );
  await tester.pumpWidget(
    callTestApp(
      router,
      socket: FakeUserSocket(),
      repo: FakeCallsRepository(),
      builder: (_, child) => CallHost(navigatorKey: router.routerDelegate.navigatorKey, child: child!),
      overrides: [
        liveActivityProvider.overrideWithValue(live),
        callControllerProvider.overrideWith2(_ScriptedCall.new),
      ],
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.text('home')), listen: false);
  unawaited(container.read(activeCallProvider.notifier).open(_session));
  // Ulanish paytida halqalar aylanadi — pumpAndSettle tugamaydi.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return (router, live, container.read(callControllerProvider(_session).notifier) as _ScriptedCall, container);
}

void main() {
  testWidgets('a running call keeps the Live Activity up to date and ends it when the other side hangs up', (
    tester,
  ) async {
    final (_, live, call, container) = await _open(tester);
    expect(find.byType(CallScreen), findsOneWidget);
    final l = AppLocalizations.of(tester.element(find.byType(CallScreen)));
    expect(live.log, ['show $_key']);
    expect(live.contentOf(LiveKind.call, 'call-1')!.phase, 'connecting');
    final header = live.headers[_key]!;
    expect(header.appName, l.commonAppName);
    expect(header.headline, l.callsTitle);
    expect(header.route, '');

    final t0 = DateTime(2026, 11, 15, 12);
    final talking = CallViewState(phase: CallPhase.live, micOn: true, startedAt: t0, peers: const [_peer]);
    call.emit(talking);
    await tester.pump();
    var c = live.contentOf(LiveKind.call, 'call-1')!;
    expect(c.phase, 'live');
    expect(c.title, 'Dilnoza Rahimova');
    expect(c.person, 'Dilnoza Rahimova');
    expect(c.startedAt, t0);
    expect(c.subtitle, l.callsLiveAudio);

    call.emit(talking.copyWith(micOn: false));
    await tester.pump();
    c = live.contentOf(LiveKind.call, 'call-1')!;
    expect(c.muted, isTrue);
    expect(c.subtitle, l.callsMicOff);
    expect(live.log, ['show $_key', 'update $_key', 'update $_key']);

    // Boshqa tomon tugatdi: Live Activity darhol yopiladi.
    call.emit(talking.copyWith(phase: CallPhase.ended));
    await tester.pump();
    expect(live.log.last, 'end $_key');
    expect(live.open, isEmpty);

    // "Qo'ng'iroq tugadi" bir lahza ko'rinib, ekran yopiladi — qayta yopilmaydi.
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    expect(find.byType(CallScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
    expect(container.read(activeCallProvider), isNull);
    expect(live.log.where((e) => e.startsWith('end ')), hasLength(1));
  });

  testWidgets('hanging up ends the Live Activity', (tester) async {
    final (_, live, call, container) = await _open(tester);
    final l = AppLocalizations.of(tester.element(find.byType(CallScreen)));
    call.emit(CallViewState(phase: CallPhase.live, micOn: true, startedAt: DateTime(2026, 11, 15, 12)));
    await tester.pump();
    expect(live.open, contains(_key));

    await tester.tap(find.byTooltip(l.callsEnd));
    await tester.pumpAndSettle();
    expect(find.byType(CallScreen), findsNothing);
    expect(container.read(activeCallProvider), isNull);
    expect(live.open, isEmpty);
    expect(live.log, ['show $_key', 'update $_key', 'end $_key']);
  });

  testWidgets('a failed call ends the Live Activity at once; losing the screen does not end it twice', (tester) async {
    final (router, live, call, _) = await _open(tester);
    call.emit(const CallViewState(phase: CallPhase.failed));
    await tester.pump();
    expect(live.log, ['show $_key', 'end $_key']);

    router.go('/other');
    await tester.pumpAndSettle();
    expect(find.byType(CallScreen), findsNothing);
    expect(live.log, ['show $_key', 'end $_key']);
  });

  testWidgets('the page closed from code while the call goes on (minimize) keeps the call: capsule, Live Activity '
      'open, nothing ended', (tester) async {
    final (_, live, call, container) = await _open(tester);
    call.emit(CallViewState(phase: CallPhase.live, micOn: true, startedAt: DateTime.now(), peers: const [_peer]));
    await tester.pump();
    Navigator.of(tester.element(find.byType(CallScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(CallScreen), findsNothing);
    expect(find.byType(CallReturnPill), findsOneWidget);
    expect(container.read(activeCallProvider)?.session, same(_session));
    expect(identical(container.read(callControllerProvider(_session).notifier), call), isTrue);
    expect(live.open, contains(_key));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the screen going away (the stack changed) keeps the call and its Live Activity; the capsule '
      'brings the screen back', (tester) async {
    final (router, live, call, container) = await _open(tester);
    call.emit(CallViewState(phase: CallPhase.live, micOn: true, startedAt: DateTime.now(), peers: const [_peer]));
    await tester.pump();
    expect(live.open, contains(_key));

    // Masalan, rozilik yoki rol bo'yicha yo'naltirish butun stekni almashtiradi.
    router.go('/other');
    await tester.pump();
    await tester.pump();
    // Kapsula darhol (keyingi kadrda); eski sahifa yopilish animatsiyasidan keyin yo'qoladi.
    expect(find.byType(CallReturnPill), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(CallScreen), findsNothing);
    expect(find.text('other'), findsOneWidget);
    expect(live.open, contains(_key), reason: 'the call goes on — its Live Activity stays');
    expect(live.log.where((e) => e.startsWith('end ')), isEmpty);
    expect(identical(container.read(callControllerProvider(_session).notifier), call), isTrue);
    expect(find.byType(CallReturnPill), findsOneWidget);

    await tester.tap(find.byType(CallReturnPill));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(CallScreen), findsOneWidget);
    expect(find.byType(CallReturnPill), findsNothing);
    expect(identical(container.read(callControllerProvider(_session).notifier), call), isTrue);
    expect(live.log.where((e) => e.startsWith('show ')), hasLength(1), reason: 'not reopened — only updated');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a timed meeting: the island counts down to the end ("qoldi"); a pause freezes it ("to\'xtatildi")', (
    tester,
  ) async {
    final (_, live, call, container) = await _open(tester);
    final l = AppLocalizations.of(tester.element(find.byType(CallScreen)));
    call.emit(CallViewState(phase: CallPhase.live, micOn: true, startedAt: DateTime.now(), peers: const [_peer]));
    await tester.pump();
    final meta = container.read(callMetaProvider(_session).notifier);
    meta.publish(
      CallInfo.fromJson(const {
        'id': 'call-1',
        'status': 'active',
        'max_duration_minutes': 30,
        'remaining_seconds': 1500,
      }),
    );
    await tester.pump();
    await tester.pump();
    var c = live.contentOf(LiveKind.call, 'call-1')!;
    expect(c.endsAt, isNotNull);
    expect(c.endsAt!.difference(DateTime.now()).inSeconds, inInclusiveRange(1470, 1500));
    expect(c.timerLabel, l.callRoomLiveLeft);
    expect(c.pausedAt, isNull);

    meta.publish(
      CallInfo.fromJson(const {
        'id': 'call-1',
        'status': 'active',
        'max_duration_minutes': 30,
        'paused': true,
        'paused_remaining_seconds': 1200,
      }),
    );
    await tester.pump();
    await tester.pump();
    c = live.contentOf(LiveKind.call, 'call-1')!;
    expect(c.pausedAt, isNotNull);
    expect(c.endsAt!.difference(c.pausedAt!), const Duration(seconds: 1200));
    expect(c.timerLabel, l.callRoomLivePaused);
    expect(c.subtitle, l.callRoomPausedShort);
    await tester.pumpWidget(const SizedBox());
  });
}
