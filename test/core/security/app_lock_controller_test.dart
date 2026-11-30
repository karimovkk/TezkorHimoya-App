import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/launch/launch_hold.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_store.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/security/lock_attempts.dart';
import 'package:tezkor_himoya_app/core/security/lock_config.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../../../test_preview/fakes/app_lock_fakes.dart';

const _pin = [1, 3, 5, 7];
const _wrong = [2, 4, 6, 9];
const _texts = BioTexts(reason: 'r');
const _ready = BiometricSupport(BioKind.face, BioStatus.ready);

Uint8List _d(List<int> d) => Uint8List.fromList(d);

class _Env {
  _Env({
    LockConfig? config,
    LockAttempts? attempts,
    BiometricSupport bio = const BiometricSupport(BioKind.none, BioStatus.noHardware),
  }) : store = MemoryLockStore(config: config, attempts: attempts),
       bio = FakeBio(support: bio);

  final MemoryLockStore store;
  final hasher = FakeHasher();
  final FakeBio bio;
  final shield = FakeShield();
  final clock = FakeClock();
  late final ProviderContainer c;

  RecordingSession get session => c.read(sessionProvider.notifier) as RecordingSession;
  AppLockController get ctrl => c.read(appLockProvider.notifier);
  AppLockState get s => c.read(appLockProvider);
}

Future<_Env> _start(
  WidgetTester tester, {
  LockConfig? config,
  LockAttempts? attempts,
  SessionState? session,
  BiometricSupport bio = const BiometricSupport(BioKind.none, BioStatus.noHardware),
  Completer<void>? readGate,
}) async {
  _life(tester, AppLifecycleState.resumed);
  final env = _Env(config: config, attempts: attempts, bio: bio);
  env.store.readGate = readGate;
  env.c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      sessionProvider.overrideWith(() => RecordingSession(initial: session)),
      ...appLockTestOverrides(
        store: env.store,
        hasher: env.hasher,
        fakeBio: env.bio,
        shield: env.shield,
        clock: env.clock,
      ),
    ],
  );
  addTearDown(env.c.dispose);
  env.c.read(appLockProvider);
  await tester.pump();
  return env;
}

/// Hayot sikli holatlari ketma-ket (tizimdagidek: resumed ⇄ inactive ⇄ hidden ⇄ paused).
void _life(WidgetTester tester, AppLifecycleState to) {
  const order = [
    AppLifecycleState.resumed,
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  final from = tester.binding.lifecycleState ?? AppLifecycleState.resumed;
  var i = order.indexOf(from);
  final j = order.indexOf(to);
  while (i != j) {
    i += i < j ? 1 : -1;
    tester.binding.handleAppLifecycleStateChanged(order[i]);
  }
}

/// Ilova fonga o'tib qaytadi ([away] — soatlar shuncha suriladi).
Future<void> _background(WidgetTester tester, _Env env, Duration away) async {
  _life(tester, AppLifecycleState.paused);
  env.clock.advance(away);
  _life(tester, AppLifecycleState.resumed);
  await tester.pump();
  await tester.pump();
}

Future<_Env> _unlocked(
  WidgetTester tester, {
  int delay = 0,
  BiometricSupport bio = _ready,
  bool biometric = false,
}) async {
  final env = await _start(
    tester,
    config: fakeLockConfig(delaySec: delay, biometric: biometric),
    bio: bio,
  );
  expect(await env.ctrl.submitPin(_d(_pin)), isA<PinOk>());
  expect(env.s.phase, AppLockPhase.open);
  return env;
}

void main() {
  group('session', () {
    testWidgets('unknown and signed out → idle', (tester) async {
      var env = await _start(tester, session: const SessionState());
      expect(env.s.phase, AppLockPhase.idle);
      env = await _start(tester, session: const SessionState(status: AuthStatus.signedOut));
      expect(env.s.phase, AppLockPhase.idle);
    });

    testWidgets('restore with an enabled lock → locked (cold); no record → off', (tester) async {
      var env = await _start(tester, config: fakeLockConfig());
      expect(env.s.phase, AppLockPhase.locked);
      expect(env.s.entryKind, LockEntryKind.cold);
      expect(env.s.blocksContent, isTrue);
      expect(env.c.read(launchHoldProvider), contains(appLockHold));
      expect(env.shield.calls, contains('setArmed:true'));
      env = await _start(tester);
      expect(env.s.phase, AppLockPhase.off);
    });

    testWidgets('a record of another user → off and both keys deleted', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(uid: 'someone'),
        attempts: const LockAttempts(uid: 'someone', failed: 3, at: 1),
      );
      expect(env.s.phase, AppLockPhase.off);
      expect(env.store.config, isNull);
      expect(env.store.attempts, isNull);
    });

    testWidgets('a fresh sign-in with leftover keys → off and deleted', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        session: const SessionState(status: AuthStatus.signedOut),
      );
      env.session.debugSignIn('u1');
      await tester.pump();
      expect(env.s.phase, AppLockPhase.off);
      expect(env.store.config, isNull);
    });

    testWidgets('sign-out → idle, disarmed, prompt cancelled, sudo cleared', (tester) async {
      final env = await _unlocked(tester);
      expect(env.ctrl.hasSudo, isFalse);
      await env.ctrl.verifyForSettings(_d(_pin), PinPurpose.sudo);
      expect(env.ctrl.hasSudo, isTrue);
      await env.session.signOut();
      await tester.pump();
      expect(env.s.phase, AppLockPhase.idle);
      expect(env.shield.calls.last, 'setArmed:false');
      expect(env.bio.calls, contains('cancel'));
      expect(env.ctrl.hasSudo, isFalse);
      expect(env.c.read(launchHoldProvider), isNot(contains(appLockHold)));
    });

    testWidgets('another user signs in (after signing out) → purge', (tester) async {
      final env = await _unlocked(tester);
      env.store.config = fakeLockConfig();
      env.session.debugSignedOut();
      await tester.pump();
      env.session.debugSignIn('u2');
      await tester.pump();
      expect(env.s.phase, AppLockPhase.off);
      expect(env.store.config, isNull);
    });

    testWidgets('locked: /auth/me with another id → stays covered, signs out, no purge, no unlock', (tester) async {
      final env = await _start(tester, config: fakeLockConfig());
      expect(env.s.phase, AppLockPhase.locked);
      env.session.debugRefreshUser({'id': 'u2', 'role': 'client'});
      expect(env.s.phase, AppLockPhase.error);
      expect(env.s.blocksContent, isTrue);
      expect(AppLockTrip.blocking, isTrue);
      expect(env.store.writes, isNot(contains('config:null')), reason: 'never purged inside a session');
      await tester.pump();
      expect(env.session.signOuts, 1);
      expect(env.s.phase, AppLockPhase.idle, reason: 'only after the sign-out');
      expect(env.s.terminal, isFalse, reason: 'not the 10-wrong-PINs text');
    });

    testWidgets('locked: /auth/me without an id → covered and signed out; it never shows content', (tester) async {
      final env = await _start(tester, config: fakeLockConfig());
      final seen = <AppLockPhase>[];
      env.c.listen(appLockProvider.select((s) => s.phase), (_, p) => seen.add(p));
      env.session.debugRefreshUser({'role': 'client'});
      await tester.pump();
      expect(env.session.signOuts, 1);
      expect(seen, isNot(contains(AppLockPhase.off)));
      expect(seen.first, AppLockPhase.error);
      expect(env.store.writes, isNot(contains('config:null')));
    });

    testWidgets('open with a lock: another id → covered (resume panel) and signed out', (tester) async {
      final env = await _unlocked(tester);
      env.session.debugRefreshUser({'id': 'u2', 'role': 'client'});
      expect(env.s.phase, AppLockPhase.error);
      expect(env.s.entryKind, LockEntryKind.resume, reason: 'no intro replica in the middle of a session');
      await tester.pump();
      expect(env.session.signOuts, 1);
    });

    testWidgets('no lock record: an id change only updates the id (no sign-out)', (tester) async {
      final env = await _start(tester);
      expect(env.s.phase, AppLockPhase.off);
      env.session.debugRefreshUser({'id': 'u2', 'role': 'client'});
      await tester.pump();
      expect(env.s.phase, AppLockPhase.off);
      expect(env.session.signOuts, 0);
      env.session.debugRefreshUser({'role': 'client'});
      await tester.pump();
      expect(env.s.phase, AppLockPhase.idle);
      expect(env.session.signOuts, 0);
    });

    testWidgets('cold start without an id: a lock record → covered and signed out; none → idle', (tester) async {
      final noId = SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'role': 'client'}));
      final env = await _start(tester, config: fakeLockConfig(), session: noId);
      await tester.pump();
      expect(env.session.signOuts, 1);
      final env2 = await _start(tester, session: noId);
      await tester.pump();
      expect(env2.s.phase, AppLockPhase.idle);
      expect(env2.session.signOuts, 0);
    });

    testWidgets('a broken wait time in the record → error, not stuck in "checking"', (tester) async {
      final gate = Completer<void>();
      final env = await _start(tester, config: fakeLockConfig(), readGate: gate);
      // Ombor "o'qilgan" yozuv: vaqt DateTime chegarasidan tashqarida (parse buni rad etadi).
      env.store.attempts = const LockAttempts(uid: 'u1', failed: 5, until: 9000000000000000, at: 9000000000000000);
      gate.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 6));
      expect(env.s.phase, AppLockPhase.error);
      expect(env.s.blocksContent, isTrue);
    });

    testWidgets('read error or unsupported record → error (fail closed)', (tester) async {
      final env = await _startWithReadError(tester, LockStoreErrorKind.io);
      expect(env.s.phase, AppLockPhase.error);
      expect(env.s.blocksContent, isTrue);
      final env2 = await _startWithReadError(tester, LockStoreErrorKind.unsupported);
      expect(env2.s.phase, AppLockPhase.error);
    });

    testWidgets('slow store: checking, error after 5 s, then the late answer is used', (tester) async {
      final gate = Completer<void>();
      final env = await _start(tester, config: fakeLockConfig(), readGate: gate);
      expect(env.s.phase, AppLockPhase.checking);
      expect(env.s.blocksContent, isTrue);
      await tester.pump(const Duration(seconds: 5));
      expect(env.s.phase, AppLockPhase.error);
      gate.complete();
      await tester.pump();
      expect(env.s.phase, AppLockPhase.locked);
    });

    testWidgets('retryLoad → locked; error retries by itself on show', (tester) async {
      final env = await _startWithReadError(tester, LockStoreErrorKind.io);
      env.store.throwOnRead = null;
      await env.ctrl.retryLoad();
      await tester.pump();
      expect(env.s.phase, AppLockPhase.locked);

      final env2 = await _startWithReadError(tester, LockStoreErrorKind.io);
      env2.store.throwOnRead = null;
      final reads = env2.store.reads;
      await _background(tester, env2, const Duration(seconds: 2));
      expect(env2.store.reads, greaterThan(reads));
      expect(env2.s.phase, AppLockPhase.locked);
    });
  });

  group('PIN', () {
    testWidgets('right PIN → open, failures reset', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        attempts: const LockAttempts(uid: 'u1', failed: 3, at: 0),
      );
      expect(env.s.failed, 3);
      expect(await env.ctrl.submitPin(_d(_pin)), isA<PinOk>());
      expect(env.s.phase, AppLockPhase.open);
      expect(env.s.failed, 0);
      expect(env.store.attempts!.failed, 0);
      expect(env.c.read(launchHoldProvider), isNot(contains(appLockHold)));
    });

    testWidgets('the attempt is stored BEFORE the hash is checked', (tester) async {
      final env = await _start(tester, config: fakeLockConfig());
      env.hasher.gate = Completer<void>();
      final pending = env.ctrl.submitPin(_d(_wrong));
      await tester.pump();
      expect(env.store.attempts!.failed, 1, reason: 'killing the app now still counts the try');
      expect(env.s.verifying, isTrue);
      env.hasher.gate!.complete();
      expect(await pending, isA<PinWrong>());
    });

    testWidgets('5th failure → 30 s wait; a try during the wait is not counted', (tester) async {
      final env = await _start(tester, config: fakeLockConfig());
      for (var i = 1; i <= 4; i++) {
        final r = await env.ctrl.submitPin(_d(_wrong));
        expect(r, isA<PinWrong>().having((w) => w.cooldown, 'cooldown', Duration.zero));
      }
      final fifth = await env.ctrl.submitPin(_d(_wrong));
      expect(fifth, isA<PinWrong>().having((w) => w.failed, 'failed', 5));
      expect((fifth as PinWrong).cooldown, const Duration(seconds: 30));
      expect(env.s.inCooldown, isTrue);
      expect(env.ctrl.cooldownRemaining(), const Duration(seconds: 30));
      final verifies = env.hasher.verifies;
      expect(await env.ctrl.submitPin(_d(_pin)), isA<PinBlocked>());
      expect(env.hasher.verifies, verifies);
      expect(env.store.attempts!.failed, 5);

      env.clock.advance(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 30));
      expect(env.s.inCooldown, isFalse);
      expect(await env.ctrl.submitPin(_d(_pin)), isA<PinOk>());
    });

    testWidgets('6–9 escalate the wait', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        attempts: const LockAttempts(uid: 'u1', failed: 5, at: 0),
      );
      const expected = {
        6: Duration(minutes: 1),
        7: Duration(minutes: 5),
        8: Duration(minutes: 15),
        9: Duration(minutes: 60),
      };
      for (final e in expected.entries) {
        final r = await env.ctrl.submitPin(_d(_wrong));
        expect(r, isA<PinWrong>().having((w) => w.cooldown, 'cooldown', e.value), reason: '${e.key}');
        env.clock.advance(e.value);
        await tester.pump(e.value);
      }
      expect(env.s.attemptsLeft, 1);
    });

    testWidgets('10th failure → terminal panel and one sign-out', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        attempts: const LockAttempts(uid: 'u1', failed: 9, at: 0),
      );
      expect(await env.ctrl.submitPin(_d(_wrong)), isA<PinSignedOut>());
      await tester.pump();
      expect(env.session.signOuts, 1);
      expect(env.s.terminal, isTrue);
      expect(env.s.phase, AppLockPhase.idle);
      env.ctrl.dismissTerminal();
      expect(env.s.terminal, isFalse);
    });

    testWidgets('a failing sign-out → error', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        attempts: const LockAttempts(uid: 'u1', failed: 9, at: 0),
      );
      env.session.failSignOut = true;
      await env.ctrl.submitPin(_d(_wrong));
      await tester.pump();
      expect(env.s.phase, AppLockPhase.error);
      expect(env.s.terminal, isFalse);
    });
  });

  group('restart and kill', () {
    testWidgets('restart in the middle of a wait keeps the remaining time', (tester) async {
      final clock = FakeClock();
      final until = clock.wall.add(const Duration(seconds: 40)).millisecondsSinceEpoch;
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        attempts: LockAttempts(uid: 'u1', failed: 6, until: until, at: clock.wall.millisecondsSinceEpoch - 20000),
      );
      expect(env.s.inCooldown, isTrue);
      expect(env.ctrl.cooldownRemaining(), const Duration(seconds: 40));
      expect(await env.ctrl.submitPin(_d(_pin)), isA<PinBlocked>());
    });

    testWidgets('a try stored before the app was killed is counted', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        attempts: const LockAttempts(uid: 'u1', failed: 4, at: 0),
      );
      expect(env.s.failed, 4);
      final r = await env.ctrl.submitPin(_d(_wrong));
      expect(r, isA<PinWrong>().having((w) => w.failed, 'failed', 5));
    });

    testWidgets('10 failures already stored → forced sign-out at start', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        attempts: const LockAttempts(uid: 'u1', failed: 10, at: 0),
      );
      await tester.pump();
      expect(env.session.signOuts, 1);
      expect(env.s.terminal, isTrue);
    });

    testWidgets('wall clock moved back → the full wait again, record rewritten', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        attempts: const LockAttempts(uid: 'u1', failed: 4, at: 0),
      );
      await env.ctrl.submitPin(_d(_wrong));
      expect(env.ctrl.cooldownRemaining(), const Duration(seconds: 30));
      env.clock.mono += const Duration(seconds: 20);
      env.clock.wall = env.clock.wall.subtract(const Duration(hours: 2));
      expect(env.ctrl.cooldownRemaining(), const Duration(seconds: 30));
      await tester.pump();
      expect(env.store.attempts!.at, env.clock.wall.millisecondsSinceEpoch);
    });

    testWidgets('device sleep (wall moves, monotonic does not) ends the wait', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(),
        attempts: const LockAttempts(uid: 'u1', failed: 4, at: 0),
      );
      await env.ctrl.submitPin(_d(_wrong));
      env.clock.wall = env.clock.wall.add(const Duration(seconds: 31));
      expect(env.ctrl.cooldownRemaining(), Duration.zero);
    });

    testWidgets('the attempt cannot be stored → nothing is checked, PinError', (tester) async {
      final env = await _start(tester, config: fakeLockConfig());
      env.store.throwOnAttemptsWrite = true;
      expect(await env.ctrl.submitPin(_d(_pin)), isA<PinError>());
      expect(env.hasher.verifies, 0);
      expect(env.s.notice, LockNotice.verifyFailed);
      expect(env.s.phase, AppLockPhase.locked);
    });

    testWidgets('the hasher throws → the try stays counted, PinError', (tester) async {
      final env = await _start(tester, config: fakeLockConfig());
      env.hasher.throwOnVerify = true;
      expect(await env.ctrl.submitPin(_d(_pin)), isA<PinError>());
      expect(env.store.attempts!.failed, 1);
      expect(env.s.failed, 1);
      expect(env.s.notice, LockNotice.verifyFailed);
    });

    testWidgets('a late result after sign-out is ignored', (tester) async {
      final env = await _start(tester, config: fakeLockConfig());
      env.hasher.gate = Completer<void>();
      final pending = env.ctrl.submitPin(_d(_pin));
      await tester.pump();
      await env.session.signOut();
      env.hasher.gate!.complete();
      await pending;
      await tester.pump();
      expect(env.s.phase, AppLockPhase.idle);
    });
  });

  group('lifecycle', () {
    testWidgets('inactive alone never locks', (tester) async {
      final env = await _unlocked(tester);
      _life(tester, AppLifecycleState.inactive);
      env.clock.advance(const Duration(minutes: 30));
      _life(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(env.s.phase, AppLockPhase.open);
    });

    testWidgets('the cover rises on inactive (iOS and Android: frames still run there)', (tester) async {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
        debugDefaultTargetPlatformOverride = platform;
        try {
          final env = await _unlocked(tester, delay: 300);
          _life(tester, AppLifecycleState.inactive);
          expect(env.s.cover, isTrue, reason: platform.name);
          expect(SchedulerBinding.instance.framesEnabled, isTrue, reason: 'a frame can still paint it');
          _life(tester, AppLifecycleState.hidden);
          expect(env.s.cover, isTrue);
          _life(tester, AppLifecycleState.resumed);
          await tester.pump();
          expect(env.s.cover, isFalse);
          expect(env.s.phase, AppLockPhase.open);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      }
    });

    testWidgets('no cover during our biometric prompt or right after a trip', (tester) async {
      final env = await _unlocked(tester, delay: 300);
      AppLockTrip.expectReturn();
      _life(tester, AppLifecycleState.hidden);
      expect(env.s.cover, isFalse);
      _life(tester, AppLifecycleState.resumed);
      await tester.pump();

      expect(await env.ctrl.verifyForSettings(_d(_pin), PinPurpose.sudo), isA<PinOk>());
      env.bio.promptGate = Completer<void>();
      final enabling = env.ctrl.setBiometric(true, _texts);
      await tester.pump();
      _life(tester, AppLifecycleState.hidden);
      expect(env.s.cover, isFalse);
      env.bio.promptGate!.complete();
      await enabling;
    });

    testWidgets('delay 0 locks on show; native windows close before the reveal', (tester) async {
      final env = await _unlocked(tester);
      await _background(tester, env, const Duration(seconds: 1));
      expect(env.s.phase, AppLockPhase.locked);
      expect(env.s.entryKind, LockEntryKind.resume);
      final i = env.shield.calls.indexOf('dismissPresented');
      expect(i, greaterThanOrEqualTo(0));
      expect(env.shield.calls.indexOf('reveal', i), greaterThan(i));
    });

    testWidgets('delay 60: 59 s stays open, 60 s locks', (tester) async {
      final env = await _unlocked(tester, delay: 60);
      await _background(tester, env, const Duration(seconds: 59));
      expect(env.s.phase, AppLockPhase.open);
      expect(env.s.cover, isFalse);
      await _background(tester, env, const Duration(seconds: 60));
      expect(env.s.phase, AppLockPhase.locked);
    });

    testWidgets('wall clock moved back while away → locked', (tester) async {
      final env = await _unlocked(tester, delay: 900);
      _life(tester, AppLifecycleState.paused);
      env.clock.wall = env.clock.wall.subtract(const Duration(minutes: 1));
      _life(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(env.s.phase, AppLockPhase.locked);
    });

    testWidgets('hiding while locked starts a new entry', (tester) async {
      final env = await _start(tester, config: fakeLockConfig());
      final entry = env.s.entry;
      await _background(tester, env, const Duration(seconds: 3));
      expect(env.s.phase, AppLockPhase.locked);
      expect(env.s.entry, entry + 1);
    });

    testWidgets('signed out: showing does nothing', (tester) async {
      final env = await _start(tester, session: const SessionState(status: AuthStatus.signedOut));
      await _background(tester, env, const Duration(minutes: 5));
      expect(env.s.phase, AppLockPhase.idle);
      expect(env.s.cover, isFalse);
    });
  });

  group('trips', () {
    testWidgets('armed ≤ 5 s before hiding is a trip; 6 s is not', (tester) async {
      final env = await _unlocked(tester);
      AppLockTrip.expectReturn();
      env.clock.advance(const Duration(seconds: 5));
      await _background(tester, env, const Duration(seconds: 30));
      expect(env.s.phase, AppLockPhase.open);

      AppLockTrip.expectReturn();
      env.clock.advance(const Duration(seconds: 6));
      await _background(tester, env, const Duration(seconds: 30));
      expect(env.s.phase, AppLockPhase.locked);
    });

    testWidgets('trip grace: at least 3 min, or the delay when longer; used once', (tester) async {
      final env = await _unlocked(tester);
      AppLockTrip.expectReturn();
      await _background(tester, env, const Duration(minutes: 2, seconds: 59));
      expect(env.s.phase, AppLockPhase.open);
      // Bir martalik: keyingi chiqish oddiy.
      await _background(tester, env, const Duration(seconds: 1));
      expect(env.s.phase, AppLockPhase.locked);

      final env2 = await _unlocked(tester, delay: 300);
      AppLockTrip.expectReturn();
      await _background(tester, env2, const Duration(minutes: 4, seconds: 59));
      expect(env2.s.phase, AppLockPhase.open);
      AppLockTrip.expectReturn();
      await _background(tester, env2, const Duration(minutes: 5));
      expect(env2.s.phase, AppLockPhase.locked);
    });
  });

  group('biometrics', () {
    testWidgets('auto prompt: once per entry, only when resumed', (tester) async {
      final env = await _start(tester, config: fakeLockConfig(biometric: true), bio: _ready);
      env.bio.outcomes.add(BioOutcome.systemCanceled);
      _life(tester, AppLifecycleState.inactive);
      await env.ctrl.unlockWithBiometrics(_texts, auto: true);
      expect(env.bio.prompts, 0, reason: 'never before resumed');
      _life(tester, AppLifecycleState.resumed);
      await env.ctrl.unlockWithBiometrics(_texts, auto: true);
      expect(env.bio.prompts, 1);
      await env.ctrl.unlockWithBiometrics(_texts, auto: true);
      expect(env.bio.prompts, 1, reason: 'once per entry');
      await _background(tester, env, const Duration(seconds: 2));
      await env.ctrl.unlockWithBiometrics(_texts, auto: true);
      expect(env.bio.prompts, 2);
      expect(env.s.phase, AppLockPhase.open);
    });

    testWidgets('no prompt when biometrics are off, weak only or not ready', (tester) async {
      var env = await _start(tester, config: fakeLockConfig(), bio: _ready);
      await env.ctrl.unlockWithBiometrics(_texts, auto: true);
      await env.ctrl.unlockWithBiometrics(_texts);
      expect(env.bio.prompts, 0);
      env = await _start(
        tester,
        config: fakeLockConfig(biometric: true),
        bio: const BiometricSupport(BioKind.fingerprint, BioStatus.weakOnly),
      );
      await tester.pump();
      expect(env.store.config!.settings.biometric, isFalse, reason: 'weak only turns it off for good');
      await env.ctrl.unlockWithBiometrics(_texts, auto: true);
      expect(env.bio.prompts, 0);
    });

    testWidgets('outcomes on the lock screen', (tester) async {
      Future<_Env> run(BioOutcome o) async {
        final env = await _start(tester, config: fakeLockConfig(biometric: true), bio: _ready);
        env.bio.outcomes.add(o);
        await env.ctrl.unlockWithBiometrics(_texts);
        await tester.pump();
        return env;
      }

      var env = await run(BioOutcome.failed);
      expect(env.s.notice, LockNotice.bioFailed);
      env = await run(BioOutcome.userCanceled);
      expect(env.s.notice, isNull);
      await env.ctrl.unlockWithBiometrics(_texts, auto: true);
      expect(env.bio.prompts, 1, reason: 'cancelled → no auto prompt in this entry');
      env = await run(BioOutcome.lockedOut);
      expect(env.s.bioBlocked, isTrue);
      expect(env.s.notice, LockNotice.bioLocked);
      env = await run(BioOutcome.notEnrolled);
      expect(env.s.bioHidden, isTrue);
      expect(env.s.notice, LockNotice.bioGone);
      expect(env.store.config!.settings.biometric, isFalse);
      env = await run(BioOutcome.unavailable);
      expect(env.s.bioHidden, isTrue);
      expect(env.store.config!.settings.biometric, isTrue, reason: 'not persisted');
      env = await run(BioOutcome.systemCanceled);
      expect(env.s.notice, isNull);
      expect(env.s.phase, AppLockPhase.locked);
      env = await run(BioOutcome.success);
      expect(env.s.phase, AppLockPhase.open);
    });

    testWidgets('biometric data changed → turned off for good, no prompt', (tester) async {
      final env = await _start(tester, config: fakeLockConfig(biometric: true), bio: _ready);
      env.bio.enrollment = EnrollmentState.changed;
      await env.ctrl.unlockWithBiometrics(_texts);
      await tester.pump();
      expect(env.bio.prompts, 0);
      expect(env.s.notice, LockNotice.bioChanged);
      expect(env.store.config!.settings.biometric, isFalse);
      expect(env.store.config!.bioToken, isNull);
      expect(env.bio.calls, contains('forget'));
    });

    testWidgets('a manual attempt uses the entry: no automatic prompt after it fails', (tester) async {
      final env = await _start(tester, config: fakeLockConfig(biometric: true), bio: _ready);
      env.bio.outcomes.add(BioOutcome.failed);
      await env.ctrl.unlockWithBiometrics(_texts);
      expect(env.bio.prompts, 1);
      expect(env.s.notice, LockNotice.bioFailed);
      // Tizim oynasi yopildi → `resumed` → qulf ekrani avtomatik so'rovni rejalaydi.
      await env.ctrl.unlockWithBiometrics(_texts, auto: true);
      expect(env.bio.prompts, 1, reason: 'no re-prompt without a tap');
      expect(env.bio.unlocks, [true], reason: 'the unlock prompt is key-bound (Android)');
    });

    testWidgets('the key-bound prompt reports "changed" → biometrics off for good', (tester) async {
      final env = await _start(tester, config: fakeLockConfig(biometric: true), bio: _ready);
      env.bio.outcomes.add(BioOutcome.changed);
      await env.ctrl.unlockWithBiometrics(_texts);
      await tester.pump();
      expect(env.s.phase, AppLockPhase.locked);
      expect(env.s.notice, LockNotice.bioChanged);
      expect(env.s.bioHidden, isTrue);
      expect(env.store.config!.settings.biometric, isFalse);
      expect(env.bio.calls, contains('forget'));
    });

    testWidgets('success during a wait opens and resets the failures', (tester) async {
      final env = await _start(
        tester,
        config: fakeLockConfig(biometric: true),
        attempts: const LockAttempts(uid: 'u1', failed: 4, at: 0),
        bio: _ready,
      );
      await env.ctrl.submitPin(_d(_wrong));
      expect(env.s.inCooldown, isTrue);
      await env.ctrl.unlockWithBiometrics(_texts);
      await tester.pump();
      expect(env.s.phase, AppLockPhase.open);
      expect(env.s.failed, 0);
      expect(env.store.attempts!.failed, 0);
    });
  });

  group('settings', () {
    testWidgets('enable: off → open with sudo, armed', (tester) async {
      final env = await _start(tester);
      expect(await env.ctrl.enable(_d(_pin)), LockOpResult.ok);
      expect(env.s.phase, AppLockPhase.open);
      expect(env.s.lockEnabled, isTrue);
      expect(env.ctrl.hasSudo, isTrue);
      expect(env.store.config!.uid, 'u1');
      expect(env.store.config!.settings.delaySec, 0);
      expect(env.shield.calls.last, 'setArmed:true');
      expect(await env.ctrl.enable(_d(_pin)), LockOpResult.failed, reason: 'only from off');
    });

    testWidgets('a weak PIN is never enabled', (tester) async {
      final env = await _start(tester);
      expect(await env.ctrl.enable(_d([1, 2, 3, 4])), LockOpResult.failed);
      expect(env.s.phase, AppLockPhase.off);
    });

    testWidgets('turn off with the PIN → off, record and attempts removed', (tester) async {
      final env = await _unlocked(tester);
      expect(await env.ctrl.verifyForSettings(_d(_wrong), PinPurpose.off), isA<PinWrong>());
      expect(env.s.phase, AppLockPhase.open);
      expect(await env.ctrl.verifyForSettings(_d(_pin), PinPurpose.off), isA<PinOk>());
      expect(env.s.phase, AppLockPhase.off);
      expect(env.store.config, isNull);
      expect(env.bio.calls, contains('forget'));
      expect(env.shield.calls.last, 'setArmed:false');
    });

    testWidgets('change PIN needs a fresh proof; keeps biometrics and token', (tester) async {
      final env = await _unlocked(tester, biometric: true);
      expect(await env.ctrl.changePin(_d([8, 6, 0, 3])), LockOpResult.needsPin);
      expect(await env.ctrl.verifyForSettings(_d(_wrong), PinPurpose.change), isA<PinWrong>());
      expect(env.s.failed, 1, reason: 'settings failures count too');
      expect(await env.ctrl.verifyForSettings(_d(_pin), PinPurpose.change), isA<PinOk>());
      expect(await env.ctrl.changePin(_d([8, 6, 0, 3])), LockOpResult.ok);
      expect(env.store.config!.settings.biometric, isTrue);
      expect(env.store.config!.bioToken, 'tok-1');
      expect(await env.ctrl.changePin(_d([5, 9, 1, 4])), LockOpResult.needsPin, reason: 'proof used once');
      await _background(tester, env, const Duration(seconds: 1));
      expect(await env.ctrl.submitPin(_d([8, 6, 0, 3])), isA<PinOk>());
    });

    testWidgets('biometrics on needs sudo (2 min, cleared on hide); off is free', (tester) async {
      final env = await _start(tester, config: fakeLockConfig(delaySec: 300), bio: _ready);
      await env.ctrl.submitPin(_d(_pin));
      expect(await env.ctrl.setBiometric(true, _texts), LockOpResult.needsPin);
      await env.ctrl.verifyForSettings(_d(_pin), PinPurpose.sudo);
      expect(await env.ctrl.setBiometric(true, _texts), LockOpResult.ok);
      expect(env.store.config!.settings.biometric, isTrue);
      expect(env.store.config!.bioToken, 'tok-1');
      expect(await env.ctrl.setBiometric(false, _texts), LockOpResult.ok);
      expect(env.store.config!.settings.biometric, isFalse);
      expect(env.store.config!.bioToken, isNull);

      env.clock.advance(const Duration(minutes: 2, seconds: 1));
      expect(await env.ctrl.setBiometric(true, _texts), LockOpResult.needsPin, reason: 'sudo expired');
      await env.ctrl.verifyForSettings(_d(_pin), PinPurpose.sudo);
      _life(tester, AppLifecycleState.paused);
      _life(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(env.ctrl.hasSudo, isFalse, reason: 'sudo is cleared on hide');
    });

    testWidgets('biometrics on: no enrolment token → refused (changes could not be noticed)', (tester) async {
      final env = await _unlocked(tester);
      await env.ctrl.verifyForSettings(_d(_pin), PinPurpose.sudo);
      env.bio.token = null;
      expect(await env.ctrl.setBiometric(true, _texts), LockOpResult.unavailable);
      expect(env.store.config!.settings.biometric, isFalse);
      expect(env.bio.unlocks, [false], reason: 'the settings prompt is not key-bound');
    });

    testWidgets('biometrics on: not ready → unavailable; cancel and lockout', (tester) async {
      final env = await _unlocked(tester, bio: const BiometricSupport(BioKind.face, BioStatus.notEnrolled));
      await env.ctrl.verifyForSettings(_d(_pin), PinPurpose.sudo);
      expect(await env.ctrl.setBiometric(true, _texts), LockOpResult.unavailable);
      env.bio.support = _ready;
      env.bio.outcomes.addAll([BioOutcome.userCanceled, BioOutcome.lockedOut, BioOutcome.failed]);
      expect(await env.ctrl.setBiometric(true, _texts), LockOpResult.cancelled);
      expect(await env.ctrl.setBiometric(true, _texts), LockOpResult.lockedOut);
      expect(await env.ctrl.setBiometric(true, _texts), LockOpResult.failed);
      expect(env.store.config!.settings.biometric, isFalse);
    });

    testWidgets('delay: shorter is free, longer needs sudo', (tester) async {
      final env = await _start(tester, config: fakeLockConfig(delaySec: 300));
      await env.ctrl.submitPin(_d(_pin));
      expect(await env.ctrl.setDelay(60), LockOpResult.ok);
      expect(env.store.config!.settings.delaySec, 60);
      expect(await env.ctrl.setDelay(900), LockOpResult.needsPin);
      await env.ctrl.verifyForSettings(_d(_pin), PinPurpose.sudo);
      expect(await env.ctrl.setDelay(900), LockOpResult.ok);
      expect(env.s.settings!.delaySec, 900);
      expect(await env.ctrl.setDelay(45), LockOpResult.failed, reason: 'not an option');
    });

    testWidgets('a failed write leaves the state unchanged', (tester) async {
      final env = await _start(tester, config: fakeLockConfig(delaySec: 300));
      await env.ctrl.submitPin(_d(_pin));
      env.store.throwOnWrite = true;
      expect(await env.ctrl.setDelay(60), LockOpResult.failed);
      expect(env.s.settings!.delaySec, 300);
    });
  });

  testWidgets('hygiene: every PIN buffer is zeroed after use', (tester) async {
    final env = await _start(tester);
    final given = <Uint8List>[];
    Uint8List track(List<int> d) {
      final b = _d(d);
      given.add(b);
      return b;
    }

    await env.ctrl.enable(track(_pin));
    await env.ctrl.verifyForSettings(track(_wrong), PinPurpose.sudo);
    await env.ctrl.verifyForSettings(track(_pin), PinPurpose.change);
    await env.ctrl.changePin(track([8, 6, 0, 3]));
    await _background(tester, env, const Duration(seconds: 1));
    await env.ctrl.submitPin(track([8, 6, 0, 3]));
    for (final b in [...given, ...env.hasher.captured]) {
      expect(b.every((x) => x == 0), isTrue);
    }
    expect(env.hasher.captured, isNotEmpty);
  });
}

Future<_Env> _startWithReadError(WidgetTester tester, LockStoreErrorKind kind) async {
  final gate = Completer<void>();
  final env = await _start(tester, config: fakeLockConfig(), readGate: gate);
  env.store.throwOnRead = kind;
  gate.complete();
  await tester.pump();
  env.store.readGate = null;
  return env;
}
