import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/platform/call_notify.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_screen.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/locked_call.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_lock_gate.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_listener.dart';
import 'package:tezkor_himoya_app/features/calls/ui/incoming_call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/locked_call_layer.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_controls.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/incoming_call_banner.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/incoming_call_view.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';
import '../../helpers/fake_live_activity.dart';
import 'call_fakes.dart';

// Qulf USTIDA qo'ng'iroq (egasi qarori 2026-11-21): ilova qulfi yoqilgan
// bo'lsa kiruvchi qo'ng'iroq qulf ustida chiqadi — faqat "Rad etish" /
// "Qabul qilish" va qo'ng'iroq tugmalari, ma'lumotlar qulf ortida qoladi.
// Android'da telefon qulfi ustida ochilgan ilova (to'liq ekranli qo'ng'iroq) —
// o'sha qatlam butun ilova ustida. `app.dart` dagi tuzilma: kuzatuvchi →
// `CallLockGate` (ilova qulfi + qatlam) → `CallHost` → router.

class _Intro extends IntroDoneController {
  @override
  bool build() => true;
}

/// LiveKit'siz qo'ng'iroq: holatni test beradi, amallar yoziladi.
class _Scripted extends CallController {
  _Scripted(super.session, this.log);

  final List<String> log;

  @override
  CallViewState build() => CallViewState(
    phase: CallPhase.live,
    micOn: true,
    canSwitchSpeaker: true,
    startedAt: DateTime.now().subtract(const Duration(minutes: 3, seconds: 12)),
  );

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
  Future<void> hangUp() async {
    log.add('hangUp');
    state = state.copyWith(phase: CallPhase.ended, endedByMe: true, endReason: CallEndReason.hungUp);
  }

  @override
  void leaveFailed() => log.add('leaveFailed');
}

/// `call.incoming` (chat qo'ng'irog'i — men ro'yxatda yo'qman).
Map<String, dynamic> _ring({String callId = 'call-1'}) => {
  'event': 'call.incoming',
  'room_id': 'room-1',
  'call_id': callId,
  'caller_user_id': 'u-adv',
  'caller_name': 'Dilnoza Rahimova',
  'call': {
    'id': callId,
    'room_id': 'room-1',
    'status': 'active',
    'call_type': 'audio',
    'participants': [
      {'user_id': 'u-adv', 'status': 'host', 'role': 'host', 'name': 'Dilnoza Rahimova'},
    ],
  },
};

class _Env {
  _Env(this.tester, this.socket, this.repo, this.log);

  final WidgetTester tester;
  final FakeUserSocket socket;
  final FakeCallsRepository repo;
  final List<String> log;

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(IncomingCallListener)), listen: false);

  AppLocalizations get l => AppLocalizations.of(tester.element(find.byType(IncomingCallListener)));

  Future<void> settle([Duration d = const Duration(seconds: 2)]) async {
    for (var t = Duration.zero; t < d; t += const Duration(milliseconds: 100)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

Future<_Env> _start(WidgetTester tester, {bool locked = true, List<Override> overrides = const []}) async {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.clientHome,
    routes: [
      GoRoute(
        path: Routes.clientHome,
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
  addTearDown(router.dispose);
  final socket = FakeUserSocket();
  final repo = FakeCallsRepository();
  final log = <String>[];
  await tester.pumpWidget(
    callTestApp(
      router,
      socket: socket,
      repo: repo,
      builder: (_, child) => IncomingCallListener(
        child: CallLockGate(child: CallHost(child: child ?? const SizedBox.shrink())),
      ),
      overrides: [
        introDoneProvider.overrideWith(_Intro.new),
        ...appLockTestOverrides(config: locked ? fakeLockConfig(uid: 'u-client') : null),
        callControllerProvider.overrideWith2((s) => _Scripted(s, log)),
        callHeadsetProvider.overrideWith((ref) => Stream.value(const CallHeadset())),
        liveActivityProvider.overrideWithValue(FakeLiveActivityService()),
        ...overrides,
      ],
    ),
  );
  final env = _Env(tester, socket, repo, log);
  await env.settle();
  return env;
}

/// Qatlam ichidagi yozuv (qulf qatlami Overlay'siz — tugma yozuvi matn).
Finder _inLayer(String text) => find.descendant(of: find.byType(LockedCallLayer), matching: find.text(text));

void main() {
  testWidgets('locked: an incoming call rings OVER the lock — only "Decline" / "Accept"; the app stays locked', (
    tester,
  ) async {
    final env = await _start(tester);
    expect(find.byType(LockScreen), findsOneWidget);
    env.socket.emit(_ring());
    await env.settle();
    final l = env.l;
    expect(find.byType(LockedCallLayer), findsOneWidget);
    expect(find.byType(IncomingCallView), findsOneWidget);
    expect(_inLayer('Dilnoza Rahimova'), findsOneWidget);
    expect(_inLayer(l.callsDecline), findsOneWidget);
    expect(_inLayer(l.callsAccept), findsOneWidget);
    expect(_inLayer(l.callsMessage), findsNothing, reason: 'the chat stays behind the lock');
    expect(_inLayer(l.callsNoCamera), findsNothing);
    expect(find.byType(IncomingCallBanner), findsNothing, reason: 'the banner is under the lock');
    expect(find.text('home'), findsNothing, reason: 'content is offstage');

    await tester.tap(_inLayer(l.callsDecline));
    await env.settle();
    expect(env.repo.declined, ['room-1/call-1/u-client']);
    expect(find.byType(LockedCallLayer), findsNothing);
    expect(find.byType(LockScreen), findsOneWidget, reason: 'still locked');
  });

  testWidgets('locked: "Accept" joins; over the lock only the call buttons (no Chat, no Minimize) — "Unlock" folds '
      'the call away to the PIN pad with «Back to call»; the PIN unlocks to the call screen', (tester) async {
    final env = await _start(tester);
    env.socket.emit(_ring());
    await env.settle();
    final l = env.l;
    await tester.tap(_inLayer(l.callsAccept));
    await env.settle();
    expect(env.repo.joined, ['room-1/call-1']);
    expect(env.container.read(activeCallProvider)?.session.sessionId, 'call-1');

    expect(find.byType(LockedCallLayer), findsOneWidget);
    for (final label in [l.callsSpeaker, l.callsModeVideo, l.callsMute, l.callsEnd, l.callsUnlock]) {
      expect(_inLayer(label), findsOneWidget, reason: label);
    }
    expect(_inLayer(l.callsChat), findsNothing);
    expect(_inLayer(l.callsMinimize), findsNothing);
    expect(find.text('03:12'), findsOneWidget, reason: 'the call time over the lock');
    expect(find.byType(CallScreen), findsNothing, reason: 'the call screen is behind the lock (offstage)');

    await tester.tap(_inLayer(l.callsMute));
    await tester.pump();
    expect(env.log, ['mic']);

    await tester.tap(_inLayer(l.callsUnlock));
    await env.settle();
    expect(find.byType(LockedCallLayer), findsNothing);
    expect(env.container.read(lockedCallCollapsedProvider), isTrue);
    expect(find.byType(LockedCallReturnPill), findsOneWidget);
    expect(find.text(l.callsBackToCallTime('03:12')), findsOneWidget);

    // «Qo'ng'iroqqa qaytish» — qo'ng'iroq yana qulf ustida.
    await tester.tap(find.byType(CallReturnPill));
    await env.settle();
    expect(find.byType(LockedCallLayer), findsOneWidget);

    await tester.tap(_inLayer(l.callsUnlock));
    await env.settle();
    for (final d in [1, 3, 5, 7]) {
      await tester.tap(find.bySemanticsLabel('$d'));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await env.settle();
    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(CallScreen), findsOneWidget, reason: 'unlocked — the call screen is right there');
    expect(env.container.read(lockedCallCollapsedProvider), isFalse);
  });

  testWidgets('locked: "End" over the lock hangs up; the layer goes, the app stays locked', (tester) async {
    final env = await _start(tester);
    env.socket.emit(_ring());
    await env.settle();
    await tester.tap(_inLayer(env.l.callsAccept));
    await env.settle();
    await tester.tap(_inLayer(env.l.callsEnd));
    await env.settle(const Duration(seconds: 3));
    expect(env.log, contains('hangUp'));
    expect(env.container.read(activeCallProvider), isNull);
    expect(find.byType(LockedCallLayer), findsNothing);
    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('unlocked: no layer — the banner rings over the page', (tester) async {
    final env = await _start(tester, locked: false);
    env.socket.emit(_ring());
    await env.settle();
    expect(find.byType(LockedCallLayer), findsNothing);
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    expect(find.text('home'), findsOneWidget);
  });

  group('Android: the app shown over the phone\'s lock screen (full-screen incoming call)', () {
    late FakeNotifyChannel notify;
    setUp(() => notify = FakeNotifyChannel());
    tearDown(() => notify.dispose());

    testWidgets('even without the app lock: only the call is shown, "Unlock" asks the system to unlock', (
      tester,
    ) async {
      final env = await _start(tester, locked: false, overrides: [callNotifyProvider.overrideWithValue(notify.notify)]);
      expect(await notify.send('overLock', {'on': true}), 'ok');
      env.socket.emit(_ring());
      await env.settle();
      final l = env.l;
      expect(find.byType(LockedCallLayer), findsOneWidget);
      expect(_inLayer(l.callsAccept), findsOneWidget);
      expect(_inLayer(l.callsMessage), findsNothing, reason: 'no chat over the phone lock');

      await tester.tap(_inLayer(l.callsAccept));
      await env.settle();
      expect(notify.argsOf('holdOverLock').first, {'on': true}, reason: 'before the ringtone stops');
      expect(_inLayer(l.callsUnlock), findsOneWidget);
      await tester.tap(_inLayer(l.callsUnlock));
      await tester.pump();
      expect(notify.methods, contains('dismissKeyguard'));

      // Telefon qulfi ochildi — ilova odatdagidek (qo'ng'iroq ekrani).
      await notify.send('overLock', {'on': false});
      await env.settle();
      expect(find.byType(LockedCallLayer), findsNothing);
      expect(find.byType(CallScreen), findsOneWidget);
    });

    testWidgets('the call ended over the phone lock: the hold is released (the app goes behind the lock)', (
      tester,
    ) async {
      final env = await _start(tester, locked: false, overrides: [callNotifyProvider.overrideWithValue(notify.notify)]);
      await notify.send('overLock', {'on': true});
      env.socket.emit(_ring());
      await env.settle();
      await tester.tap(_inLayer(env.l.callsAccept));
      await env.settle();
      await tester.tap(_inLayer(env.l.callsEnd));
      await env.settle(const Duration(seconds: 3));
      expect(notify.argsOf('holdOverLock').last, {'on': false});
      expect(find.byType(LockedCallLayer), findsOneWidget, reason: 'still covered until the native side says so');
      expect(find.text('home'), findsNothing, reason: 'the app is not drawn over the phone lock');
    });
  });
}
