import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/call_system.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/platform/call_notify.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/missed_calls.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';

import 'call_fakes.dart';

/// Jiringlash dvigateli (soxta vaqt, soxta kanallar, tarmoqsiz): ohang va
/// bildirishnoma, 60 s, qabul/rad, boshqa joyda hal bo'lishi, javobsiz
/// qo'ng'iroq, qo'ng'iroq paytidagi ikkinchi qo'ng'iroq, yordam qo'ng'irog'i.

SessionState _signedIn(String id) =>
    SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': id, 'role': 'client', 'name': 'Aziz'}));

class _Session extends SessionController {
  @override
  SessionState build() => _signedIn('u-client');

  void switchTo(String id) => state = _signedIn(id);
}

/// Tizim qo'ng'iroq oynasi (CallKit) o'zi jiringlaydi.
class _SystemUi extends NoCallSystem {
  const _SystemUi();

  @override
  bool get systemUiActive => true;
}

/// `/ws/users/me` dagi `call.incoming` (production shakli).
Map<String, dynamic> _ringEvent({
  String callId = 'call-1',
  String roomId = 'room-1',
  String name = 'Dilshod Rahimov',
  String type = 'audio',
  bool meeting = false,
}) => {
  'event': 'call.incoming',
  'room_id': roomId,
  'call_id': callId,
  'caller_user_id': 'u-adv',
  if (name.isNotEmpty) 'caller_name': name,
  'call': {
    'id': callId,
    'room_id': roomId,
    'status': 'active',
    'call_type': type,
    'participants': [
      {'user_id': 'u-adv', 'status': 'host', 'role': 'host', if (name.isNotEmpty) 'name': name},
      // Uchrashuv — guruh: mendan va chaqiruvchidan boshqa taklif qilingan ham bor.
      if (meeting) ...[
        {'user_id': 'u-client', 'status': 'invited'},
        {'user_id': 'u-other', 'status': 'invited'},
      ],
    ],
  },
};

InvitedCall _row({String callId = 'call-1', String status = 'invited', String callStatus = 'active'}) =>
    InvitedCall.fromJson({
      'room_id': 'room-1',
      'call_id': callId,
      'call_type': 'audio',
      'caller_name': 'Dilshod Rahimov',
      'caller_user_id': 'u-adv',
      'status': status,
      'call_status': callStatus,
    });

const _ongoing = CallSession(
  sessionId: 'call-0',
  url: 'wss://lk',
  token: 't',
  room: 'r0',
  callType: 'audio',
  roomId: 'room-0',
);

class _Rig {
  _Rig(FakeAsync async, {List<Override> overrides = const [], void Function(FakeCallsRepository r)? setup}) {
    setup?.call(repo);
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(_Session.new),
        userSocketProvider.overrideWithValue(socket),
        callsRepositoryProvider.overrideWithValue(repo),
        callTonesProvider.overrideWithValue(tones.tones),
        callNotifyProvider.overrideWithValue(notify.notify),
        ...overrides,
      ],
    );
    container.listen(incomingCallWatcherProvider, (_, _) {});
    async.flushMicrotasks();
  }

  final socket = FakeUserSocket();
  final repo = FakeCallsRepository();
  final tones = FakeTonesChannel();
  final notify = FakeNotifyChannel();
  late final ProviderContainer container;

  IncomingCall? get ringing => container.read(incomingCallWatcherProvider);
  IncomingCallWatcher get watcher => container.read(incomingCallWatcherProvider.notifier);
  WaitingCall? get waiting => container.read(waitingCallProvider);
  List<MissedCall> get missed => container.read(missedCallsProvider);

  /// Socketdan jiringlash; jiringlash boshqaruvchisi tinglovchi kabi tirik
  /// ushlanadi.
  IncomingCall ring(FakeAsync async, [Map<String, dynamic>? event]) {
    socket.emit(event ?? _ringEvent());
    async.flushMicrotasks();
    final call = ringing!;
    container.listen(incomingRingProvider(call), (_, _) {});
    async.flushMicrotasks();
    return call;
  }

  RingState state(IncomingCall c) => container.read(incomingRingProvider(c));
  IncomingRingController ctrl(IncomingCall c) => container.read(incomingRingProvider(c).notifier);

  /// Qo'ng'iroq davom etmoqda ([activeCallProvider]); [hangUps] — uni tugatish
  /// chaqiruvlari.
  void startCall(FakeAsync async, {List<String>? hangUps}) {
    final active = container.read(activeCallProvider.notifier);
    unawaited(active.open(_ongoing));
    active.bind(container.read(activeCallProvider)!.id, () async => hangUps?.add('call-0'));
    async.flushMicrotasks();
  }

  void dispose(FakeAsync async) {
    container.dispose();
    async.flushMicrotasks();
    tones.dispose();
    notify.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('an incoming ring', () {
    test('starts the ringtone and the ring vibration and registers the Android incoming-call notification', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final call = h.ring(async, _ringEvent(type: 'video', meeting: true));
        expect(h.tones.log, ['ringtone:on', 'vibrate:ring']);
        expect(h.notify.argsOf('showIncoming').single, {
          'callId': 'call-1',
          'roomId': 'room-1',
          'callType': 'video',
          'title': '',
          'caller': 'Dilshod Rahimov',
          'kind': 'meet',
          'timeoutSec': 60,
        });
        final s = h.state(call);
        expect(s.phase, RingPhase.ringing);
        expect(s.deadline, isNotNull);
        expect(s.isClosed, isFalse);
        h.dispose(async);
      });
    });

    test('60 s without an answer: missed — everything stops, the missed call is kept, it never rings again', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final call = h.ring(async);
        h.tones.clear();
        async.elapse(const Duration(seconds: 59));
        expect(h.state(call).phase, RingPhase.ringing);
        expect(h.tones.log, ['ringtone:on'], reason: 'asked once more at 2 s (a just-ended call may hold the audio)');

        async.elapse(const Duration(seconds: 1));
        final s = h.state(call);
        expect(s.phase, RingPhase.over);
        expect(s.endReason, RingEndReason.missed);
        expect(s.isMissed, isTrue);
        expect(h.tones.log, ['ringtone:on', 'stopAll']);
        expect(h.notify.argsOf('cancel').single, {'callId': 'call-1'});
        expect(h.ringing, isNull);
        expect(h.watcher.endReasonOf('call-1'), RingEndReason.missed);
        expect(h.missed.single.callId, 'call-1');
        expect(h.missed.single.callerName, 'Dilshod Rahimov');
        expect(h.missed.single.timedOut, isTrue);

        h.socket.emit(_ringEvent());
        async.flushMicrotasks();
        expect(h.ringing, isNull, reason: 'a missed call does not ring again');
        h.dispose(async);
      });
    });

    test('accept: everything stops the moment it is pressed — before the join token arrives', () {
      fakeAsync((async) {
        final h = _Rig(async, setup: (r) => r.joinGate = Completer<void>());
        final call = h.ring(async);
        h.tones.clear();
        CallSession? session;
        unawaited(h.ctrl(call).accept().then((s) => session = s));
        expect(h.tones.log, ['stopAll'], reason: 'synchronously, not after the network');
        expect(h.notify.argsOf('cancel').single, {'callId': 'call-1'});
        expect(h.state(call).phase, RingPhase.accepting);

        h.repo.joinGate!.complete();
        async.flushMicrotasks();
        expect(session?.token, 'join-tok');
        expect(h.state(call).phase, RingPhase.accepted);
        expect(h.state(call).endReason, RingEndReason.accepted);
        expect(h.ringing, isNull);
        expect(h.missed, isEmpty);

        // Qabul qilingandan keyin 60 s — hech narsa.
        async.elapse(const Duration(seconds: 61));
        expect(h.tones.log, ['stopAll']);
        h.dispose(async);
      });
    });

    test('a failed accept rings again with sound; if the minute ran out meanwhile, the call is missed', () {
      fakeAsync((async) {
        final h = _Rig(async, setup: (r) => r.joinError = ApiError.network());
        final call = h.ring(async);
        h.tones.clear();
        unawaited(h.ctrl(call).accept());
        async.flushMicrotasks();
        var s = h.state(call);
        expect(s.phase, RingPhase.ringing);
        expect(s.error, isA<ApiError>());
        expect(h.tones.log, ['stopAll', 'ringtone:on', 'vibrate:ring']);
        expect(h.notify.argsOf('showIncoming'), hasLength(2), reason: 'registered again');

        // Ikkinchi urinish 60 s chegarasidan o'tib ketdi.
        h.repo
          ..joinError = ApiError(503)
          ..joinGate = Completer<void>();
        unawaited(h.ctrl(call).accept());
        async.elapse(const Duration(seconds: 61));
        expect(h.state(call).phase, RingPhase.accepting, reason: 'the answer decides');
        h.repo.joinGate!.complete();
        async.flushMicrotasks();
        s = h.state(call);
        expect(s.phase, RingPhase.over);
        expect(s.endReason, RingEndReason.missed);
        expect(h.missed, hasLength(1));
        h.dispose(async);
      });
    });

    test('decline: everything stops, PATCH declined goes out, no missed call', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final call = h.ring(async);
        h.tones.clear();
        h.ctrl(call).decline();
        expect(h.tones.log, ['stopAll']);
        async.flushMicrotasks();
        expect(h.state(call).phase, RingPhase.declined);
        expect(h.state(call).endReason, RingEndReason.declined);
        expect(h.repo.declined, ['room-1/call-1/u-client']);
        expect(h.notify.argsOf('cancel'), hasLength(1));
        expect(h.missed, isEmpty);
        expect(h.ringing, isNull);
        h.dispose(async);
      });
    });

    test('participant_joined for me (answered on another device) closes it quietly', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final call = h.ring(async);
        h.tones.clear();
        h.socket.emit({'event': 'call.participant_joined', 'call_id': 'call-1', 'participant_user_id': 'u-client'});
        async.flushMicrotasks();
        expect(h.state(call).phase, RingPhase.over);
        expect(h.state(call).endReason, RingEndReason.answeredElsewhere);
        expect(h.tones.log, ['stopAll']);
        expect(h.missed, isEmpty);
        h.dispose(async);
      });
    });

    test('the caller hangs up first (call.ended): a missed call', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final call = h.ring(async);
        h.socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-1'});
        async.flushMicrotasks();
        expect(h.state(call).phase, RingPhase.over);
        expect(h.state(call).endReason, RingEndReason.cancelled);
        expect(h.missed.single.timedOut, isFalse);
        h.dispose(async);
      });
    });

    test('the backend closes my ring after 60 s (participant missed, MOBILE §7.3): missed and timed out', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final call = h.ring(async);
        h.tones.clear();
        async.elapse(const Duration(seconds: 58));
        h.socket.emit({
          'event': 'call.participant_updated',
          'room_id': 'room-1',
          'call_id': 'call-1',
          'participant_user_id': 'u-client',
          'status': 'missed',
          'call': {'id': 'call-1', 'status': 'active'},
        });
        async.flushMicrotasks();
        expect(h.state(call).phase, RingPhase.over);
        expect(h.state(call).endReason, RingEndReason.missed);
        expect(h.missed.single.timedOut, isTrue, reason: 'server tugatdi — vaqt tugagan');
        expect(h.tones.log.last, 'stopAll');
        expect(RingRules.endReason('ended', 'missed'), RingEndReason.missed);

        // Keyin kelgan `call.ended` va mahalliy 60 s taymer — hech narsa qo'shmaydi.
        final tones = h.tones.log.length;
        h.socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-1'});
        async.elapse(const Duration(seconds: 5));
        expect(h.missed, hasLength(1));
        expect(h.tones.log, hasLength(tones));
        h.dispose(async);
      });
    });

    test('the poll sees it declined elsewhere: the ring ends with that reason', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final call = h.ring(async);
        h.repo.invites = [_row(status: 'declined')];
        async.elapse(const Duration(seconds: 15));
        expect(h.ringing, isNull);
        expect(h.state(call).phase, RingPhase.over);
        expect(h.state(call).endReason, RingEndReason.declinedElsewhere);
        expect(h.missed, isEmpty);
        h.dispose(async);
      });
    });

    test('a caller name learned later updates the notification text (no second ring)', () {
      fakeAsync((async) {
        final h = _Rig(
          async,
          setup: (r) => r.onCall = (_, _) async => CallInfo.fromJson({
            'id': 'call-1',
            'room_id': 'room-1',
            'status': 'active',
            'participants': [
              {
                'user_id': 'u-adv',
                'status': 'host',
                'role': 'host',
                'name': 'Operator Ali',
                'avatar_url': '/media/a.png',
              },
            ],
          }),
        );
        final call = h.ring(async, _ringEvent(name: ''));
        expect(h.state(call).callerName, 'Operator Ali');
        expect(h.state(call).avatarUrl, endsWith('/media/a.png'));
        final shows = h.notify.argsOf('showIncoming');
        expect([for (final a in shows) a['caller']], ['', 'Operator Ali']);
        expect(h.tones.log.where((e) => e == 'ringtone:on'), hasLength(1));
        h.dispose(async);
      });
    });

    test('when the system call UI shows the ring (CallKit), the app neither rings nor notifies', () {
      fakeAsync((async) {
        final h = _Rig(async, overrides: [callSystemProvider.overrideWithValue(const _SystemUi())]);
        final call = h.ring(async);
        expect(h.tones.log, isEmpty);
        expect(h.notify.calls, isEmpty);
        async.elapse(const Duration(seconds: 60));
        expect(h.state(call).endReason, RingEndReason.missed, reason: 'the minute still counts');
        h.dispose(async);
      });
    });

    test('switching the account ends the ring and silences it', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final call = h.ring(async);
        h.tones.clear();
        (h.container.read(sessionProvider.notifier) as _Session).switchTo('u-other');
        async.elapse(Duration.zero);
        expect(h.state(call).phase, RingPhase.over);
        expect(h.state(call).endReason, RingEndReason.gone);
        expect(h.tones.log, ['stopAll']);
        expect(h.missed, isEmpty);
        h.dispose(async);
      });
    });
  });

  group('a second call while one is going on (waiting call)', () {
    test('does not ring full screen: a short vibration and a beep every 5 s in the call', () {
      fakeAsync((async) {
        final h = _Rig(async);
        h.startCall(async);
        h.socket.emit(_ringEvent());
        async.flushMicrotasks();
        expect(h.ringing, isNull);
        expect(h.waiting?.call.callId, 'call-1');
        expect(h.waiting?.call.callerName, 'Dilshod Rahimov');
        expect(h.tones.log, ['vibrate:alert', 'tone:warning']);
        expect(h.notify.calls, isEmpty, reason: 'no full-screen ring over a call');
        async.elapse(const Duration(seconds: 5));
        expect(h.tones.log.where((e) => e == 'tone:warning'), hasLength(2));

        // Ikkinchisi kelsa — bitta kutish.
        h.socket.emit(_ringEvent(callId: 'call-2'));
        async.flushMicrotasks();
        expect(h.waiting?.call.callId, 'call-1');
        h.dispose(async);
      });
    });

    test('decline sends PATCH declined; the same call does not come back', () {
      fakeAsync((async) {
        final h = _Rig(async);
        h.startCall(async);
        h.socket.emit(_ringEvent());
        async.flushMicrotasks();
        h.container.read(waitingCallProvider.notifier).decline();
        async.flushMicrotasks();
        expect(h.waiting, isNull);
        expect(h.repo.declined, ['room-1/call-1/u-client']);
        expect(h.missed, isEmpty);
        h.socket.emit(_ringEvent());
        async.flushMicrotasks();
        expect(h.waiting, isNull);
        h.tones.clear();
        async.elapse(const Duration(seconds: 10));
        expect(h.tones.log, isEmpty, reason: 'the beeps stopped');
        h.dispose(async);
      });
    });

    test('60 s without an answer — a missed call; the caller hanging up — also missed', () {
      fakeAsync((async) {
        final h = _Rig(async);
        h.startCall(async);
        h.socket.emit(_ringEvent());
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 60));
        expect(h.waiting, isNull);
        expect(h.missed.single.timedOut, isTrue);

        h.socket.emit(_ringEvent(callId: 'call-2'));
        async.flushMicrotasks();
        expect(h.waiting?.call.callId, 'call-2');
        h.socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-2'});
        async.flushMicrotasks();
        expect(h.waiting, isNull);
        expect(h.missed.first.callId, 'call-2');
        expect(h.missed.first.timedOut, isFalse);
        h.dispose(async);
      });
    });

    test('when the current call ends first, the waiting call rings normally', () {
      fakeAsync((async) {
        final h = _Rig(async);
        h.startCall(async);
        h.socket.emit(_ringEvent());
        async.flushMicrotasks();
        h.container.read(activeCallProvider.notifier).finish(_ongoing);
        async.flushMicrotasks();
        expect(h.waiting, isNull);
        expect(h.ringing?.callId, 'call-1');
        h.dispose(async);
      });
    });

    test('"end and accept": the current call is hung up first, then the waiting one opens', () {
      fakeAsync((async) {
        final hangUps = <String>[];
        final h = _Rig(async);
        h.startCall(async, hangUps: hangUps);
        h.socket.emit(_ringEvent(type: 'video'));
        async.flushMicrotasks();
        CallSession? session;
        unawaited(h.container.read(waitingCallProvider.notifier).endAndAccept().then((s) => session = s));
        expect(h.waiting?.busy, isTrue);
        async.flushMicrotasks();
        expect(hangUps, ['call-0']);
        expect(h.repo.joined, ['room-1/call-1']);
        expect(session?.sessionId, 'call-1');
        expect(session?.isVideo, isTrue);
        expect(h.waiting, isNull);
        expect(h.ringing, isNull, reason: 'it is the call now, not a ring');
        expect(h.container.read(activeCallProvider)?.session.sessionId, 'call-1');
        h.dispose(async);
      });
    });

    test('"end and accept" that cannot join turns into a normal ring (accept again there)', () {
      fakeAsync((async) {
        final h = _Rig(async, setup: (r) => r.joinError = ApiError.network());
        h.startCall(async, hangUps: []);
        h.socket.emit(_ringEvent());
        async.flushMicrotasks();
        unawaited(h.container.read(waitingCallProvider.notifier).endAndAccept());
        async.flushMicrotasks();
        expect(h.container.read(activeCallProvider), isNull);
        expect(h.waiting, isNull);
        expect(h.ringing?.callId, 'call-1');
        h.dispose(async);
      });
    });

    test('the poll closes a waiting call answered on another device', () {
      fakeAsync((async) {
        final h = _Rig(async);
        h.startCall(async);
        h.socket.emit(_ringEvent());
        async.flushMicrotasks();
        h.repo.invites = [_row(status: 'joined')];
        async.elapse(const Duration(seconds: 15));
        expect(h.waiting, isNull);
        expect(h.missed, isEmpty);
        h.dispose(async);
      });
    });
  });

  group('support.call_created (an operator calls from the support chat)', () {
    Map<String, dynamic> support({String sender = 'u-op'}) => {
      'event': 'support.call_created',
      'ticket_id': 't-1',
      'sender_user_id': sender,
      'message': {
        'call_id': 'call-s',
        'room_id': 'room-s',
        'call': {'id': 'call-s', 'room_id': 'room-s', 'call_type': 'video', 'title': 'Yordam', 'status': 'active'},
      },
    };

    test('rings like any call (kind support), directly or inside notification.created', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final call = h.ring(async, support());
        expect(call.isSupport, isTrue);
        expect(call.isVideo, isTrue);
        expect(h.notify.argsOf('showIncoming').single['kind'], 'support');
        h.ctrl(call).decline();
        async.flushMicrotasks();

        h.socket.emit({
          'event': 'notification.created',
          'notification': {
            'data': {
              'event': 'support.call_created',
              'call_id': 'call-t',
              'room_id': 'room-t',
              'call': {'id': 'call-t', 'room_id': 'room-t', 'call_type': 'audio', 'status': 'active'},
            },
          },
        });
        async.flushMicrotasks();
        expect(h.ringing?.callId, 'call-t');
        expect(h.ringing?.isSupport, isTrue);
        h.dispose(async);
      });
    });

    test('my own support call does not ring me', () {
      fakeAsync((async) {
        final h = _Rig(async);
        h.socket.emit(support(sender: 'u-client'));
        async.flushMicrotasks();
        expect(h.ringing, isNull);
        h.dispose(async);
      });
    });
  });

  group('missed calls', () {
    test('one per call, newest first, by room; cleared when the account changes', () {
      fakeAsync((async) {
        final h = _Rig(async);
        final store = h.container.read(missedCallsProvider.notifier);
        const a = IncomingCall(roomId: 'room-1', callId: 'a', callType: 'audio', callerName: 'A');
        const b = IncomingCall(roomId: 'room-2', callId: 'b', callType: 'video', callerName: 'B');
        final at = DateTime(2026, 11, 21, 14, 5);
        store.record(missedCallOf(a, at: at));
        store.record(missedCallOf(b, at: at));
        store.record(missedCallOf(a, at: at));
        expect([for (final m in h.missed) m.callId], ['b', 'a']);
        expect(store.inRoom('room-1').single.callerName, 'A');
        expect(h.missed.first.isVideo, isTrue);
        store.clearRoom('room-2');
        expect([for (final m in h.missed) m.callId], ['a']);

        (h.container.read(sessionProvider.notifier) as _Session).switchTo('u-other');
        async.elapse(Duration.zero);
        expect(h.missed, isEmpty);
        h.dispose(async);
      });
    });
  });
}
