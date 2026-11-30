import 'dart:async';
import 'dart:ui' show Locale;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_live_activity.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_clock.dart';

import '../../helpers/fake_live_activity.dart';

final l = lookupAppLocalizations(const Locale('uz'));
final _t0 = DateTime(2026, 11, 15, 12);
const _key = 'call:call-1';

CallSession _session({
  String id = 'call-1',
  String title = 'Tezkor advokat',
  bool isCaller = true,
  String type = 'audio',
}) => CallSession(
  sessionId: id,
  url: 'wss://lk.example',
  token: 'tok',
  room: 'lk-room',
  callType: type,
  title: title,
  roomId: 'room-1',
  isCaller: isCaller,
);

CallPeer _peer(String name, {bool speaking = false, lk.VideoTrack? video}) =>
    CallPeer(identity: 'u-$name', name: name, speaking: speaking, micMuted: false, video: video);

/// Suhbatdoshning kamerasi (LiveKit treki o'rniga).
class _FakeVideo implements lk.VideoTrack {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Javobi kechikadigan xizmat: so'rovlar ketma-ket ketishini tekshirish uchun.
class _SlowLiveActivity extends FakeLiveActivityService {
  final pending = <Completer<void>>[];
  final relevances = <double>[];

  @override
  Future<bool> show(
    LiveHeader header,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) async {
    relevances.add(relevance);
    final ok = await super.show(header, content, alert: alert, staleAt: staleAt, relevance: relevance);
    final done = Completer<void>();
    pending.add(done);
    await done.future;
    return ok;
  }
}

/// `staleAt` larni ham yozadi (yurak urishi).
class _Stales extends FakeLiveActivityService {
  final stales = <DateTime?>[];

  @override
  Future<bool> show(
    LiveHeader header,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) {
    stales.add(staleAt);
    return super.show(header, content, alert: alert, staleAt: staleAt, relevance: relevance);
  }

  @override
  Future<bool> update(
    LiveKind kind,
    String refId,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) {
    stales.add(staleAt);
    return super.update(kind, refId, content, alert: alert, staleAt: staleAt, relevance: relevance);
  }
}

void main() {
  group('callLiveContent', () {
    test('connecting: the session title, no avatar, no timer', () {
      final c = callLiveContent(l, _session(), const CallViewState())!;
      expect(c.phase, 'connecting');
      expect(c.title, 'Tezkor advokat');
      expect(c.subtitle, l.callsConnecting);
      expect(c.person, '');
      expect(c.startedAt, isNull);
      expect(c.endsAt, isNull);
      expect(c.muted, isFalse);
      expect(c.video, isFalse);
    });

    test('with no named peer and no session title the title is the generic one', () {
      final c = callLiveContent(
        l,
        _session(title: '  '),
        CallViewState(phase: CallPhase.live, micOn: true, startedAt: _t0, peers: [_peer('')]),
      )!;
      expect(c.title, l.callsTitle);
      expect(c.person, '');
    });

    test('waiting rings for the caller and waits for the others as a participant', () {
      final s = CallViewState(phase: CallPhase.waiting, startedAt: _t0);
      final caller = callLiveContent(l, _session(), s)!;
      expect(caller.phase, 'ringing');
      expect(caller.subtitle, l.callsRinging);
      expect(caller.startedAt, isNull, reason: 'no timer before anyone answers');
      expect(caller.muted, isFalse, reason: 'muted only while live');
      expect(callLiveContent(l, _session(isCaller: false), s)!.subtitle, l.callsWaitingOthers);
    });

    test('live: the first named peer, a running timer, an audio call', () {
      final c = callLiveContent(
        l,
        _session(),
        CallViewState(
          phase: CallPhase.live,
          micOn: true,
          startedAt: _t0,
          peers: [_peer(''), _peer(' Dilnoza Rahimova '), _peer('Akmal Yusupov')],
        ),
      )!;
      expect(c.phase, 'live');
      expect(c.title, 'Dilnoza Rahimova');
      expect(c.person, 'Dilnoza Rahimova');
      expect(c.startedAt, _t0);
      expect(c.subtitle, l.callsLiveAudio);
      expect(c.muted, isFalse);
      expect(c.video, isFalse);
    });

    test('live with the microphone off is muted', () {
      final c = callLiveContent(
        l,
        _session(),
        CallViewState(phase: CallPhase.live, startedAt: _t0, peers: [_peer('Dilnoza Rahimova')]),
      )!;
      expect(c.muted, isTrue);
      expect(c.subtitle, l.callsMicOff);
    });

    test('video: by policy, my camera or a peer camera; call_type alone is not enough', () {
      final base = CallViewState(phase: CallPhase.live, micOn: true, startedAt: _t0);
      for (final s in [
        base.copyWith(videoAllowed: true),
        base.copyWith(camOn: true),
        base.copyWith(peers: [_peer('Dilnoza Rahimova', video: _FakeVideo())]),
      ]) {
        final c = callLiveContent(l, _session(), s)!;
        expect(c.video, isTrue);
        expect(c.subtitle, l.callsLiveVideo);
      }
      // Express: `call_type: video`, lekin siyosat videoga ruxsat bermagan —
      // ekrandagi kabi audio qo'ng'iroq.
      expect(callLiveContent(l, _session(type: 'video'), base)!.video, isFalse);
      // Ovoz o'chiq bo'lsa izohda shu ko'rinadi, belgi esa video bo'lib qoladi.
      final mutedVideo = callLiveContent(l, _session(), base.copyWith(micOn: false, camOn: true))!;
      expect(mutedVideo.subtitle, l.callsMicOff);
      expect(mutedVideo.video, isTrue);
    });

    test('reconnecting keeps the timer running and is never muted', () {
      final c = callLiveContent(
        l,
        _session(),
        CallViewState(phase: CallPhase.reconnecting, startedAt: _t0, peers: [_peer('Dilnoza Rahimova')]),
      )!;
      expect(c.phase, 'reconnecting');
      expect(c.subtitle, l.callsReconnecting);
      expect(c.startedAt, _t0);
      expect(c.title, 'Dilnoza Rahimova');
      expect(c.muted, isFalse);
    });

    test('ended and failed calls show nothing', () {
      expect(callLiveContent(l, _session(), CallViewState(phase: CallPhase.ended, startedAt: _t0)), isNull);
      expect(callLiveContent(l, _session(), const CallViewState(phase: CallPhase.failed)), isNull);
    });

    test('header: call kind, session id (LiveKit room as fallback), no steps, no route', () {
      final h = callLiveHeader(l, _session());
      expect(h.kind, LiveKind.call);
      expect(h.refId, 'call-1');
      expect(h.appName, l.commonAppName);
      expect(h.headline, l.callsTitle);
      expect(h.steps, isEmpty);
      expect(h.route, '');
      expect(h.staleText, l.callsLost, reason: 'the app stopped updating — "Aloqa uzildi"');
      expect(callLiveHeader(l, _session(id: '')).refId, 'lk-room');
    });

    final talking = CallViewState(
      phase: CallPhase.live,
      micOn: true,
      startedAt: _t0,
      peers: [_peer('Dilnoza Rahimova')],
    );

    test('a timed meeting counts down to the end on the island (endsAt, "qoldi")', () {
      final clock = CallClock(timed: true, endsAt: _t0.add(const Duration(minutes: 25)));
      final c = callLiveContent(l, _session(), talking, clock: clock)!;
      expect(c.endsAt, _t0.add(const Duration(minutes: 25)));
      expect(c.pausedAt, isNull);
      expect(c.timerLabel, l.callRoomLiveLeft);
      expect(c.startedAt, _t0);
      expect(c.subtitle, l.callsLiveAudio);
      // Qayta ulanishda ham sanoq qoladi.
      final again = callLiveContent(l, _session(), talking.copyWith(phase: CallPhase.reconnecting), clock: clock)!;
      expect(again.endsAt, clock.endsAt);
    });

    test('paused: the countdown freezes at pausedAt with the frozen time left', () {
      final since = _t0.add(const Duration(minutes: 3));
      final clock = CallClock(timed: true, paused: true, frozenLeft: 250, pausedSince: since);
      final c = callLiveContent(l, _session(), talking, clock: clock)!;
      expect(c.pausedAt, since);
      expect(c.endsAt, since.add(const Duration(seconds: 250)));
      expect(c.timerLabel, l.callRoomLivePaused);
      expect(c.subtitle, l.callRoomPausedShort);
    });

    test('no countdown before the talk starts, and none without a limit', () {
      final clock = CallClock(timed: true, endsAt: _t0.add(const Duration(minutes: 5)));
      final ringing = callLiveContent(l, _session(), const CallViewState(phase: CallPhase.waiting), clock: clock)!;
      expect(ringing.endsAt, isNull);
      expect(ringing.timerLabel, '');
      final free = callLiveContent(l, _session(), talking)!;
      expect(free.endsAt, isNull);
      expect(free.pausedAt, isNull);
    });
  });

  group('CallLiveActivity', () {
    test('shows, sends only visible changes, ends a failed call and shows again on retry', () async {
      final fake = FakeLiveActivityService();
      final live = CallLiveActivity(fake, _session());

      live.sync(l, const CallViewState());
      await pumpEventQueue();
      expect(fake.log, ['show $_key']);
      expect(fake.contentOf(LiveKind.call, 'call-1')!.phase, 'connecting');
      expect(fake.headers[_key]!.headline, l.callsTitle);

      // Bir lahzadagi o'zgarishlar — bitta yangilanish (oxirgisi).
      final talking = CallViewState(phase: CallPhase.live, startedAt: _t0, peers: [_peer('Dilnoza Rahimova')]);
      live.sync(l, talking);
      live.sync(l, talking.copyWith(micOn: true));
      await pumpEventQueue();
      expect(fake.log, ['show $_key', 'update $_key']);
      expect(fake.contentOf(LiveKind.call, 'call-1')!.muted, isFalse);

      // Ko'rinmaydigan o'zgarish (kim gapiryapti) yuborilmaydi.
      live.sync(l, talking.copyWith(micOn: true, peers: [_peer('Dilnoza Rahimova', speaking: true)]));
      await pumpEventQueue();
      expect(fake.log, hasLength(2));

      live.sync(l, talking.copyWith(phase: CallPhase.failed));
      await pumpEventQueue();
      expect(fake.log.last, 'end $_key');
      expect(fake.open, isEmpty);

      // "Qayta urinish": yangidan ulanmoqda.
      live.sync(l, const CallViewState());
      await pumpEventQueue();
      expect(fake.log.last, 'show $_key');
      expect(fake.open, contains(_key));

      // Ekran yopildi — bir marta yopiladi, keyingi holatlar e'tiborsiz.
      live.dispose();
      live.dispose();
      live.sync(l, talking);
      await pumpEventQueue();
      expect(fake.log, ['show $_key', 'update $_key', 'end $_key', 'show $_key', 'end $_key']);
      expect(fake.open, isEmpty);
    });

    test('an activity the user swiped away is not opened again during the call', () async {
      final fake = FakeLiveActivityService();
      final live = CallLiveActivity(fake, _session());
      live.sync(l, const CallViewState());
      await pumpEventQueue();
      expect(fake.log, ['show $_key']);

      // Foydalanuvchi ekran qulfidan surib yopdi.
      fake.open.remove(_key);
      live.sync(l, CallViewState(phase: CallPhase.live, startedAt: _t0, peers: [_peer('Dilnoza Rahimova')]));
      await pumpEventQueue();
      expect(fake.log, ['show $_key'], reason: 'only an update was attempted');
      expect(fake.open, isEmpty);
    });

    test('a call that never showed anything ends nothing', () async {
      final fake = FakeLiveActivityService();
      final live = CallLiveActivity(fake, _session());
      live.sync(l, const CallViewState(phase: CallPhase.failed));
      live.dispose();
      await pumpEventQueue();
      expect(fake.log, isEmpty);
    });

    test('one request at a time: the end waits for the pending show, skipped states are dropped', () async {
      final fake = _SlowLiveActivity();
      final live = CallLiveActivity(fake, _session());

      live.sync(l, const CallViewState());
      await pumpEventQueue();
      expect(fake.log, ['show $_key']);

      // Javob kutilayotganda: avval suhbat, keyin tugash.
      live.sync(l, CallViewState(phase: CallPhase.live, micOn: true, startedAt: _t0));
      live.sync(l, CallViewState(phase: CallPhase.ended, startedAt: _t0));
      await pumpEventQueue();
      expect(fake.log, ['show $_key'], reason: 'nothing else while the show is pending');

      fake.pending.single.complete();
      await pumpEventQueue();
      expect(fake.log, ['show $_key', 'end $_key'], reason: 'only the latest state, after the show');
      expect(fake.relevances, [CallLiveActivity.relevance]);
      expect(CallLiveActivity.relevance, 100);
    });

    test('the clock reaches the island: a pause and an extension update it, the same clock does not', () async {
      final fake = FakeLiveActivityService();
      final live = CallLiveActivity(fake, _session());
      final talking = CallViewState(phase: CallPhase.live, micOn: true, startedAt: _t0, peers: [_peer('Dilnoza')]);
      live.sync(l, talking);
      await pumpEventQueue();
      expect(fake.log, ['show $_key']);
      final clock = CallClock(timed: true, endsAt: _t0.add(const Duration(minutes: 10)));
      live.setClock(clock);
      await pumpEventQueue();
      expect(fake.log, ['show $_key', 'update $_key']);
      expect(fake.contentOf(LiveKind.call, 'call-1')!.endsAt, clock.endsAt);
      live.setClock(clock);
      await pumpEventQueue();
      expect(fake.log, hasLength(2), reason: 'nothing changed');
      live.setClock(CallClock(timed: true, paused: true, frozenLeft: 300, pausedSince: _t0));
      await pumpEventQueue();
      expect(fake.contentOf(LiveKind.call, 'call-1')!.pausedAt, _t0);
      live.dispose();
      await pumpEventQueue();
    });

    test('heartbeat: staleAt moves 150 s ahead every minute; stops when ended or swiped away', () {
      fakeAsync((async) {
        final fake = _Stales();
        final live = CallLiveActivity(fake, _session(), now: () => _t0.add(async.elapsed));
        live.sync(l, CallViewState(phase: CallPhase.live, micOn: true, startedAt: _t0));
        async.flushMicrotasks();
        expect(fake.stales.single, _t0.add(CallLiveActivity.staleAfter));
        async.elapse(CallLiveActivity.heartbeat);
        async.flushMicrotasks();
        expect(fake.log, ['show $_key', 'update $_key']);
        expect(fake.stales.last, _t0.add(CallLiveActivity.heartbeat + CallLiveActivity.staleAfter));
        // Foydalanuvchi surib yopdi — yurak urishi to'xtaydi.
        fake.open.remove(_key);
        async.elapse(CallLiveActivity.heartbeat);
        async.flushMicrotasks();
        final tries = fake.log.length;
        async.elapse(CallLiveActivity.heartbeat * 3);
        async.flushMicrotasks();
        expect(fake.log, hasLength(tries));
        live.dispose();
        async.flushMicrotasks();
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('a failed call stops the heartbeat; "retry" starts it again', () {
      fakeAsync((async) {
        final fake = _Stales();
        final live = CallLiveActivity(fake, _session(), now: () => _t0.add(async.elapsed));
        live.sync(l, CallViewState(phase: CallPhase.live, micOn: true, startedAt: _t0));
        async.flushMicrotasks();
        live.sync(l, const CallViewState(phase: CallPhase.failed));
        async.flushMicrotasks();
        expect(fake.log.last, 'end $_key');
        expect(async.pendingTimers, isEmpty);
        live.sync(l, const CallViewState());
        async.flushMicrotasks();
        expect(fake.log.last, 'show $_key');
        expect(async.pendingTimers, hasLength(1));
        live.dispose();
        async.flushMicrotasks();
        expect(async.pendingTimers, isEmpty);
      });
    });
  });
}
