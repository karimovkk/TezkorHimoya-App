import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_room_socket.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';

import 'call_fakes.dart';

/// Chaqiruvchi tomoni telefon kabi (soxta LiveKit, API, ohanglar; vaqt —
/// testWidgets'ning soxta soati): gudok, 60 s "Javob bermadi" (1:1 da backend
/// o'zi tugatadi — `POST end` faqat 10 s zaxira, MOBILE §7.3), rad etilganda
/// tugash, qo'shildi/chiqdi/tugadi ohanglari va tugash sababi.

CallSession _session({bool caller = true}) => CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example/livekit',
  token: 'lk-token',
  room: 'lk-room',
  callType: 'audio',
  title: 'Dilnoza Rahimova',
  roomId: 'room-1',
  isCaller: caller,
);

/// Chat qo'ng'irog'i: ro'yxatda faqat men (suhbatdosh rad etganda qatori paydo bo'ladi).
const _chat = {'u-client': 'joined'};

/// Uchrashuv: men va ikki taklif qilingan.
const _meeting = {'u-client': 'joined', 'u-a': 'invited', 'u-b': 'invited'};

class _Rig {
  _Rig(this.session, {Map<String, String> people = _chat}) : people = Map.of(people);

  final CallSession session;
  final Map<String, String> people;
  String status = 'active';

  final log = <String>[];
  late final media = FakeCallMedia(log: log);
  late final repo = FakeCallsRepository(
    log: log,
    onCall: (_, _) async => fakeCallInfo(status: status, people: people),
  );
  final socket = FakeUserSocket();
  final device = FakeDeviceChannel();
  final tones = FakeTonesChannel();
  final rooms = FakeRoomSockets();
  late final ProviderContainer container;
  ProviderSubscription<CallViewState>? _sub;

  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(SignedInClient.new),
        userSocketProvider.overrideWithValue(socket),
        callsRepositoryProvider.overrideWithValue(repo),
        callMediaProvider.overrideWithValue(media),
        callDeviceProvider.overrideWithValue(device.device),
        callTonesProvider.overrideWithValue(tones.tones),
        callRoomSocketsProvider.overrideWithValue(rooms),
        prefsProvider.overrideWithValue(prefs),
      ],
    );
    _sub = container.listen(callControllerProvider(session), (_, _) {});
    await settle(tester);
  }

  CallController get ctrl => container.read(callControllerProvider(session).notifier);
  CallViewState get state => container.read(callControllerProvider(session));
  FakeLkRoom get room => media.room;
  FakeSignalSocket get signal => repo.sockets.single;

  /// Holat qayta o'qiladi (signal kadri).
  Future<void> nudge(WidgetTester tester) async {
    signal.frame('call.participant_updated');
    await settle(tester);
  }

  Future<void> dispose(WidgetTester tester) async {
    _sub?.close();
    container.dispose();
    await settle(tester);
    device.dispose();
    tones.dispose();
  }
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(Duration.zero);
  }
}

void main() {
  group('the caller waits like on a phone', () {
    testWidgets('ringback while waiting; it stops when the other side picks up, with the join tone', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.state.calling, isTrue);
      expect(rig.tones.log, ['ringback:on']);

      rig.room.join('u-adv', name: 'Advokat');
      await settle(tester);
      expect(rig.state.phase, CallPhase.live);
      expect(rig.tones.log, ['ringback:on', 'tone:join', 'ringback:off']);

      // Suhbat boshlangan — 60 s endi hech narsa qilmaydi.
      await tester.pump(const Duration(seconds: 61));
      await settle(tester);
      expect(rig.state.phase, CallPhase.live);
      expect(rig.repo.hungUp, isEmpty);
      await rig.dispose(tester);
    });

    // MOBILE §7.3 (2026-11-21): backend 1:1 qo'ng'iroqni 60 s da o'zi tugatadi
    // (taklif `missed`, `call.ended`, suhbatdoshga `call_missed`). Ilovaning
    // `POST end` i `missed` ni `cancelled` qilardi — u darhol yuborilmaydi.
    testWidgets('1:1 — 60 s: "no answer" at once, no POST end; the backend\'s call.ended ends it as no answer', (
      tester,
    ) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      final reads = rig.repo.callReads;
      await tester.pump(const Duration(seconds: 59));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.state.unanswered, isFalse);

      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting, reason: 'the backend ends it');
      expect(rig.state.unanswered, isTrue, reason: '"No answer" on the screen');
      expect(rig.state.calling, isFalse);
      expect(rig.tones.log, ['ringback:on', 'ringback:off']);
      expect(rig.repo.hungUp, isEmpty, reason: 'no POST end — it would turn missed into cancelled');
      expect(rig.repo.callReads, greaterThan(reads), reason: 'the state is read once at the timeout');

      await tester.pump(const Duration(seconds: 2));
      rig.socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-1'});
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.state.endReason, CallEndReason.noAnswer);
      expect(rig.state.endedByMe, isFalse);
      expect(rig.repo.hungUp, isEmpty);
      expect(rig.signal.sent.where((e) => e != 'call.join'), isEmpty, reason: 'no call.end either');
      await tester.pump(const Duration(seconds: 15));
      await settle(tester);
      await rig.dispose(tester);
      expect(rig.repo.hungUp, isEmpty, reason: 'closing sends nothing — the call is over');
    });

    testWidgets('1:1 — the callee turns missed (GET call, or a participant frame): no answer, nothing sent', (
      tester,
    ) async {
      final a = _Rig(_session(), people: {'u-client': 'joined', 'u-adv': 'invited'});
      await a.start(tester);
      await tester.pump(const Duration(seconds: 60));
      await settle(tester);
      a.people['u-adv'] = 'missed';
      await a.nudge(tester);
      expect(a.state.phase, CallPhase.ended);
      expect(a.state.endReason, CallEndReason.noAnswer);
      expect(a.repo.hungUp, isEmpty);
      await a.dispose(tester);

      // Backend o'z 60 soniyasini bizdan oldin sanaydi: `missed` jiringlash
      // tugamasdan keladi — baribir "Javob bermadi".
      final b = _Rig(_session());
      await b.start(tester);
      await tester.pump(const Duration(seconds: 58));
      b.signal.framePayload('call.participant_updated', {
        'room_id': 'room-1',
        'call_id': 'call-1',
        'participant': {'user_id': 'u-adv', 'status': 'missed'},
      });
      await settle(tester);
      expect(b.state.phase, CallPhase.ended);
      expect(b.state.endReason, CallEndReason.noAnswer);
      expect(b.repo.hungUp, isEmpty);
      expect(b.tones.log, ['ringback:on', 'ringback:off', 'tone:end']);
      await b.dispose(tester);
      expect(b.repo.hungUp, isEmpty);
    });

    testWidgets('1:1 — the backend\'s call.ended in the last 10 s of ringing is "no answer"; earlier — "call ended"', (
      tester,
    ) async {
      final atEnd = _Rig(_session());
      await atEnd.start(tester);
      await tester.pump(const Duration(seconds: 55));
      atEnd.socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-1'});
      await settle(tester);
      expect(atEnd.state.endReason, CallEndReason.noAnswer);
      expect(atEnd.repo.hungUp, isEmpty);
      await atEnd.dispose(tester);

      // Chaqiruvchi boshqa qurilmasida qo'ydi — oddiy "Qo'ng'iroq tugadi".
      final early = _Rig(_session());
      await early.start(tester);
      await tester.pump(const Duration(seconds: 5));
      early.socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-1'});
      await settle(tester);
      expect(early.state.endReason, CallEndReason.remoteEnded);
      await early.dispose(tester);
    });

    testWidgets('1:1 — the backend says nothing for 10 s (an old backend): the caller ends it (POST end, once)', (
      tester,
    ) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      await tester.pump(const Duration(seconds: 60));
      await settle(tester);
      await tester.pump(CallController.noAnswerGrace - const Duration(seconds: 1));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.repo.hungUp, isEmpty);

      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.state.endReason, CallEndReason.noAnswer);
      expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: true)]);
      expect(rig.signal.sent.where((e) => e != 'call.join'), ['call.end']);
      expect(rig.tones.log, ['ringback:on', 'ringback:off', 'tone:end']);
      await rig.dispose(tester);
      expect(rig.repo.hungUp, hasLength(1), reason: 'once');
    });

    testWidgets('1:1 — the callee answers during the 10 s wait: an ordinary call, no POST end later', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      await tester.pump(const Duration(seconds: 60));
      await settle(tester);
      rig.room.join('u-adv', name: 'Advokat');
      await settle(tester);
      expect(rig.state.phase, CallPhase.live);
      await tester.pump(const Duration(seconds: 15));
      await settle(tester);
      expect(rig.state.phase, CallPhase.live);
      expect(rig.repo.hungUp, isEmpty);
      await rig.dispose(tester);
    });

    testWidgets('a meeting: after 60 s only a notice — the ringback stops, the host keeps waiting', (tester) async {
      final rig = _Rig(_session(), people: _meeting);
      await rig.start(tester);
      await tester.pump(const Duration(seconds: 60));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.state.unanswered, isTrue);
      expect(rig.state.calling, isFalse);
      expect(rig.tones.log, ['ringback:on', 'ringback:off']);
      expect(rig.repo.hungUp, isEmpty);
      // Uchrashuv tugatilmaydi — 10 s kutishdan keyin ham.
      await tester.pump(CallController.noAnswerGrace + const Duration(seconds: 5));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.repo.hungUp, isEmpty);

      // Kech kelgan ishtirokchi — oddiy suhbat.
      rig.room.join('u-a');
      await settle(tester);
      expect(rig.state.phase, CallPhase.live);
      await rig.dispose(tester);
    });

    testWidgets('1:1 — the only invitee declines: "Rejected" for 2 s, then POST end', (tester) async {
      final rig = _Rig(_session(), people: {'u-client': 'joined', 'u-adv': 'invited'});
      await rig.start(tester);
      rig.people['u-adv'] = 'declined';
      await rig.nudge(tester);
      expect(rig.state.rejected, isTrue);
      expect(rig.state.declinedName, 'Ism u-adv');
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.tones.log, ['ringback:on', 'ringback:off']);

      await tester.pump(const Duration(milliseconds: 1900));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting);
      await tester.pump(const Duration(milliseconds: 100));
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.state.endReason, CallEndReason.declined);
      expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: true)]);
      await rig.dispose(tester);
    });

    testWidgets('Tezkor duty lawyer call (autoEnd false): 60 s and a decline never end it from the client\'s phone', (
      tester,
    ) async {
      final rig = _Rig(_session().copyWith(autoEnd: false), people: {'u-client': 'joined', 'u-adv': 'invited'});
      await rig.start(tester);
      rig.people['u-adv'] = 'declined';
      await rig.nudge(tester);
      expect(rig.state.rejected, isFalse, reason: 'the backend may pass it to another lawyer');
      expect(rig.state.declinedName, 'Ism u-adv', reason: 'only a notice');
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.repo.hungUp, isEmpty);

      await tester.pump(const Duration(seconds: 60));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting, reason: 'no POST end from the client');
      expect(rig.state.unanswered, isTrue);
      expect(rig.state.calling, isFalse);
      expect(rig.tones.log, ['ringback:on', 'ringback:off'], reason: 'the ringback stops after 60 s');
      expect(rig.repo.hungUp, isEmpty);
      await tester.pump(CallController.noAnswerGrace + const Duration(seconds: 5));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting, reason: 'no fallback POST end for a duty call either');
      expect(rig.repo.hungUp, isEmpty);

      // Boshqa advokat ulandi — oddiy suhbat.
      rig.room.join('u-adv2', name: 'Navbatchi');
      await settle(tester);
      expect(rig.state.phase, CallPhase.live);
      await rig.dispose(tester);
    });

    testWidgets('a chat call: the callee\'s declined row appears — the same 2 s "Rejected"', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.people['u-adv'] = 'declined';
      await rig.nudge(tester);
      expect(rig.state.rejected, isTrue);
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      expect(rig.state.endReason, CallEndReason.declined);
      await rig.dispose(tester);
    });

    testWidgets('a meeting: one decline is only a notice', (tester) async {
      final rig = _Rig(_session(), people: _meeting);
      await rig.start(tester);
      rig.people['u-a'] = 'declined';
      await rig.nudge(tester);
      expect(rig.state.declinedName, 'Ism u-a');
      expect(rig.state.rejected, isFalse);
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.repo.hungUp, isEmpty);
      await rig.dispose(tester);
    });

    testWidgets('the backend ends the call after a decline: still "Rejected", no extra request', (tester) async {
      final rig = _Rig(_session(), people: {'u-client': 'joined', 'u-adv': 'invited'});
      await rig.start(tester);
      rig
        ..people['u-adv'] = 'declined'
        ..status = 'ended';
      await rig.nudge(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.state.endReason, CallEndReason.declined);
      expect(rig.repo.hungUp, isEmpty);
      await rig.dispose(tester);
    });
  });

  group('tones and end reasons in the call', () {
    testWidgets('a callee hears no ringback; join and leave tones; the other side ends — end tone', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      expect(rig.tones.log, isEmpty);
      rig.room.join('u-adv');
      await settle(tester);
      rig.room.join('u-op');
      await settle(tester);
      rig.room.leave('u-op');
      await settle(tester);
      expect(rig.tones.log, ['tone:join', 'tone:join', 'tone:leave']);

      rig.socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-1'});
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.state.endReason, CallEndReason.remoteEnded);
      expect(rig.tones.log.last, 'tone:end');
      expect(rig.tones.log.where((e) => e == 'tone:leave'), hasLength(1), reason: 'no leave tone while ending');
      await rig.dispose(tester);
    });

    testWidgets('hanging up: reason hungUp, end tone; no tone for a call that never connected', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      await rig.ctrl.hangUp();
      await settle(tester);
      expect(rig.state.endReason, CallEndReason.hungUp);
      expect(rig.state.endedByMe, isTrue);
      expect(rig.tones.log, ['tone:end']);
      await rig.dispose(tester);
    });

    testWidgets('auto_ended — the time limit; removed by the host — removed', (tester) async {
      final a = _Rig(_session(caller: false));
      await a.start(tester);
      a.signal.frame('call.auto_ended');
      await settle(tester);
      expect(a.state.endReason, CallEndReason.timeLimit);
      await a.dispose(tester);

      final b = _Rig(_session(caller: false), people: {'u-client': 'joined', 'u-adv': 'joined'});
      await b.start(tester);
      b.people['u-client'] = 'removed';
      await b.nudge(tester);
      expect(b.state.endReason, CallEndReason.removed);
      await b.dispose(tester);
    });

    testWidgets('no join tone while LiveKit reconnects and right after it', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      rig.tones.clear();
      rig.room.reconnecting();
      await settle(tester);
      rig.room.leave('u-adv');
      await settle(tester);
      rig.room.reconnected();
      await settle(tester);
      rig.room.join('u-adv');
      await settle(tester);
      expect(rig.tones.log, isEmpty);

      await tester.pump(const Duration(seconds: 4));
      rig.room.join('u-op');
      await settle(tester);
      expect(rig.tones.log, ['tone:join']);
      await rig.dispose(tester);
    });

    testWidgets('closing the screen while still ringing stops the ringback', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      expect(rig.tones.log, ['ringback:on']);
      await rig.dispose(tester);
      expect(rig.tones.log, ['ringback:on', 'ringback:off']);
    });
  });

  test('a fresh state has no end reason and is not calling', () {
    const s = CallViewState();
    expect(s.endReason, isNull);
    expect(s.calling, isFalse);
    final ended = s.copyWith(phase: CallPhase.ended, endReason: CallEndReason.noAnswer);
    expect(ended.copyWith(micOn: true).endReason, CallEndReason.noAnswer, reason: 'copyWith keeps it');
    expect(const CallViewState(phase: CallPhase.waiting).calling, isTrue);
    expect(const CallViewState(phase: CallPhase.waiting, unanswered: true).calling, isFalse);
    expect(const CallViewState(phase: CallPhase.waiting, rejected: true).calling, isFalse);
    expect(CallInfo.fromJson(const {'id': 'c'}).isOver, isFalse);
  });
}
