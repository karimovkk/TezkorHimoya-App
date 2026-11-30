import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_live_activity.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_clock.dart';

import '../../../helpers/fake_live_activity.dart';
import 'module_fakes.dart';

// Qolgan vaqt (web `CallRoom.tsx`: `remaining`, pauza, `pause_expires_at`):
// sanoq telefon soatiga nisbatan, pauzada muzlaydi, 120 s da bir marta
// ogohlantirish (ohang va tebranish), pauza tugagach va vaqt tugagach holat
// qayta o'qiladi, Live Activity'ga beriladi.

class _Tones extends CallTones {
  _Tones() : super(enabled: false);

  final log = <String>[];

  @override
  Future<bool> tone(CallTone kind) async {
    log.add('tone:${kind.wire}');
    return true;
  }

  @override
  Future<bool> vibrate(CallVibration pattern) async {
    log.add('vibrate:${pattern.name}');
    return true;
  }
}

final _t0 = DateTime(2026, 11, 23, 14);

void main() {
  group('CallClock.derive', () {
    test('remaining_seconds is counted from the moment it was read (phone clock)', () {
      final c = CallClock.derive(callInfo(remaining: 600), CallClock.none, _t0);
      expect(c.timed, isTrue);
      expect(c.paused, isFalse);
      expect(c.endsAt, _t0.add(const Duration(minutes: 10)));
      expect(c.secondsLeft(_t0.add(const Duration(seconds: 90))), 510);
      expect(c.secondsLeft(_t0.add(const Duration(seconds: 89, milliseconds: 500))), 511, reason: 'rounded up');
      expect(c.secondsLeft(_t0.add(const Duration(hours: 1))), 0);
      expect(c.lowAt(_t0), isFalse);
      expect(c.lowAt(_t0.add(const Duration(seconds: 480))), isTrue);
    });

    test('paused: frozen at paused_remaining_seconds, the moment is remembered', () {
      final running = CallClock.derive(callInfo(remaining: 600), CallClock.none, _t0);
      final paused = CallClock.derive(
        callInfo(paused: true, remaining: 0, pausedRemaining: 250, pauseExpiresAt: '2026-11-23T09:05:00Z'),
        running,
        _t0.add(const Duration(seconds: 10)),
      );
      expect(paused.paused, isTrue);
      expect(paused.frozenLeft, 250);
      expect(paused.secondsLeft(_t0.add(const Duration(hours: 2))), 250, reason: 'does not run while paused');
      expect(paused.pausedSince, _t0.add(const Duration(seconds: 10)));
      expect(paused.pauseUntil, DateTime.utc(2026, 11, 23, 9, 5));
      expect(paused.lowAt(_t0), isFalse);
      // Keyingi o'qish — pauza boshi o'zgarmaydi (Live Activity qayta yuborilmasin).
      final again = CallClock.derive(
        callInfo(paused: true, pausedRemaining: 250),
        paused,
        _t0.add(const Duration(seconds: 25)),
      );
      expect(again.pausedSince, paused.pausedSince);
    });

    test('a re-read within 2 s keeps the deadline; an extension moves it', () {
      final first = CallClock.derive(callInfo(remaining: 600), CallClock.none, _t0);
      final poll = CallClock.derive(callInfo(remaining: 586), first, _t0.add(const Duration(seconds: 15)));
      expect(poll.endsAt, first.endsAt, reason: '1 s jitter is ignored');
      final extended = CallClock.derive(callInfo(remaining: 765), poll, _t0.add(const Duration(seconds: 15)));
      expect(extended.endsAt, _t0.add(const Duration(seconds: 780)));
    });

    test('auto_end_at when remaining_seconds is missing; no limit — none; no info — unchanged', () {
      final info = CallInfo.fromJson({
        ...callJson(remaining: 0),
        'auto_end_at': _t0.add(const Duration(minutes: 5)).toUtc().toIso8601String(),
      });
      final c = CallClock.derive(info, CallClock.none, _t0);
      expect(c.secondsLeft(_t0), 300);
      final free = CallClock.derive(callInfo(max: 0, remaining: 0), c, _t0);
      expect(free.timed, isFalse);
      expect(CallClock.derive(null, c, _t0), c);
    });

    test('expiredAt: the end came at (or just before) the deadline', () {
      final c = CallClock.derive(callInfo(remaining: 60), CallClock.none, _t0);
      expect(c.expiredAt(_t0.add(const Duration(seconds: 30))), isFalse);
      expect(c.expiredAt(_t0.add(const Duration(seconds: 58))), isTrue);
      expect(c.expiredAt(_t0.add(const Duration(seconds: 62))), isTrue);
      expect(CallClock.none.expiredAt(_t0), isFalse);
    });
  });

  group('callClockProvider', () {
    late _Tones tones;
    late FakeAsync clock;

    ProviderContainer start(CallInfo? info) {
      tones = _Tones();
      final container = ProviderContainer(
        overrides: [
          callMetaProvider.overrideWith2((s) => FixedMeta(s, info)),
          callTonesProvider.overrideWithValue(tones),
          callRoomNowProvider.overrideWithValue(() => _t0.add(clock.elapsed)),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('warns once at 120 s with the warning tone and a vibration', () {
      fakeAsync((async) {
        clock = async;
        final session = moduleSession();
        final c = start(callInfo(remaining: 130));
        final sub = c.listen(callClockProvider(session), (_, _) {});
        async.flushMicrotasks();
        expect(sub.read().warnSeq, 0);
        async.elapse(const Duration(seconds: 9));
        expect(sub.read().warnSeq, 0);
        async.elapse(const Duration(seconds: 1, milliseconds: 1));
        expect(sub.read().warnSeq, 1);
        expect(tones.log, ['tone:warning', 'vibrate:alert']);
        // 15 s lik so'rov ham, vaqt o'tishi ham ikkinchi marta aytmaydi.
        c.read(callMetaProvider(session).notifier).publish(callInfo(remaining: 118));
        async.elapse(const Duration(seconds: 30));
        expect(sub.read().warnSeq, 1);
        expect(tones.log, hasLength(2));
      });
    });

    test('after an extension it warns again; joining late warns at once', () {
      fakeAsync((async) {
        clock = async;
        final session = moduleSession();
        final c = start(callInfo(remaining: 90));
        final sub = c.listen(callClockProvider(session), (_, _) {});
        async.flushMicrotasks();
        expect(sub.read().warnSeq, 1, reason: 'already under 2 minutes');
        // Bepul uzaytirish: +3 daqiqa — ogohlantirish qayta yoqiladi.
        c.read(callMetaProvider(session).notifier).publish(callInfo(remaining: 260));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 139));
        expect(sub.read().warnSeq, 1);
        async.elapse(const Duration(seconds: 2));
        expect(sub.read().warnSeq, 2);
      });
    });

    test('paused: no warning; the call is re-read 1 s after pause_expires_at', () {
      fakeAsync((async) {
        clock = async;
        final session = moduleSession();
        final until = _t0.add(const Duration(seconds: 40)).toUtc().toIso8601String();
        final c = start(callInfo(paused: true, pausedRemaining: 100, pauseExpiresAt: until));
        var reads = 0;
        final meta = c.read(callMetaProvider(session).notifier)..bind(reload: () async => reads++, apply: (i) {});
        final sub = c.listen(callClockProvider(session), (_, _) {});
        async.flushMicrotasks();
        expect(sub.read().paused, isTrue);
        expect(sub.read().secondsLeft(_t0.add(const Duration(minutes: 3))), 100);
        async.elapse(const Duration(seconds: 40));
        expect(reads, 0);
        async.elapse(const Duration(seconds: 1, milliseconds: 10));
        expect(reads, 1);
        expect(sub.read().warnSeq, 0, reason: 'no warning while paused');
        expect(tones.log, isEmpty);
        meta.unbind();
      });
    });

    test('the call is re-read 1.5 s after the time runs out', () {
      fakeAsync((async) {
        clock = async;
        final session = moduleSession();
        final c = start(callInfo(remaining: 200));
        var reads = 0;
        c.read(callMetaProvider(session).notifier).bind(reload: () async => reads++, apply: (i) {});
        c.listen(callClockProvider(session), (_, _) {});
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 201));
        expect(reads, 0);
        async.elapse(const Duration(milliseconds: 600));
        expect(reads, 1);
      });
    });

    test('the Live Activity of the call gets the countdown and the pause', () {
      fakeAsync((async) {
        clock = async;
        final session = moduleSession();
        final live = CallLiveActivity(FakeLiveActivityService(), session, now: () => _t0.add(async.elapsed));
        final c = start(callInfo(remaining: 600));
        c.listen(callClockProvider(session), (_, _) {});
        async.flushMicrotasks();
        expect(CallLiveActivity.of(session), same(live));
        expect(live.clock.endsAt, _t0.add(const Duration(minutes: 10)));
        c.read(callMetaProvider(session).notifier).publish(callInfo(paused: true, pausedRemaining: 400));
        async.flushMicrotasks();
        expect(live.clock.paused, isTrue);
        expect(live.clock.frozenLeft, 400);
        live.dispose();
        expect(CallLiveActivity.of(session), isNull);
        async.flushMicrotasks();
      });
    });

    test('a call without a time limit has no timers and no warning', () {
      fakeAsync((async) {
        clock = async;
        final session = moduleSession();
        final c = start(callInfo(max: 0, remaining: 0));
        final sub = c.listen(callClockProvider(session), (_, _) {});
        async.flushMicrotasks();
        expect(sub.read().timed, isFalse);
        expect(async.pendingTimers, isEmpty);
      });
    });
  });
}
