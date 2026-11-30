import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_room_socket.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_events_bus.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_call_events.dart';

import 'call_fakes.dart';

/// `call.*` hodisalari shinasi: uch manba (user, signal, xona socketi),
/// boshqa qo'ng'iroqniki tashlanadi, takrorlar bir marta; qo'ng'iroq
/// boshqaruvchisi bilan — xona socketi qo'ng'iroq paytida, pauza darhol,
/// holat oqimi ([callMetaProvider]) modullar uchun.

class _Clock {
  DateTime now = DateTime(2026, 11, 21, 14);
  DateTime call() => now;
}

CallSession _session({bool caller = false}) => CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example/livekit',
  token: 'lk-token',
  room: 'lk-room',
  callType: 'audio',
  roomId: 'room-1',
  isCaller: caller,
);

void main() {
  group('CallEventsBus', () {
    late StreamController<Map<String, dynamic>> user;
    late FakeRoomSockets rooms;
    late _Clock clock;
    late CallEventsBus bus;
    late List<CallEvent> got;

    setUp(() {
      user = StreamController<Map<String, dynamic>>.broadcast();
      rooms = FakeRoomSockets();
      clock = _Clock();
      bus = CallEventsBus(roomId: 'room-1', callId: 'call-1', user: user.stream, rooms: rooms, clock: clock.call);
      got = [];
      bus.events.listen(got.add);
    });

    tearDown(() async {
      await bus.dispose();
      await user.close();
    });

    test('user socket: only call.* of this room or this call id', () async {
      user
        ..add({'event': 'call.paused', 'room_id': 'room-1', 'call_id': 'call-1'})
        ..add({
          'event': 'call.participant_updated',
          'call': {'id': 'call-1', 'room_id': 'room-1'},
        })
        ..add({'event': 'call.paused', 'room_id': 'room-2', 'call_id': 'call-9'})
        ..add({'event': 'call.paused', 'room_id': 'room-1', 'call_id': 'call-9'})
        ..add({'event': 'call.paused'})
        ..add({'event': 'secure_chat.message_created', 'room_id': 'room-1'});
      await pumpEventQueue();
      expect([for (final e in got) e.name], ['call.paused', 'call.participant_updated']);
      expect(got.first.source, CallEventSource.user);
      expect(got.first.hasPayload, isTrue);
      expect(got.first.isImmediate, isTrue);
      expect(got.last.isImmediate, isFalse);
    });

    test('the room socket opens on attach and closes on detach; other calls in the room are dropped', () async {
      expect(rooms.opened, isEmpty, reason: 'only during the call');
      bus.attach();
      bus.attach();
      expect(rooms.opened, hasLength(1));
      final socket = rooms.last;
      expect(socket.roomId, 'room-1');
      expect(socket.connected, isTrue);
      expect(bus.attached, isTrue);

      socket
        ..emit({'event': 'call.resumed', 'call_id': 'call-1'})
        ..emit({'event': 'call.resumed', 'call_id': 'call-2'})
        ..emit({'event': 'call.extended'});
      await pumpEventQueue();
      expect([for (final e in got) '${e.name}/${e.source.name}'], ['call.resumed/room', 'call.extended/room']);

      bus.detach();
      expect(socket.disposed, isTrue);
      expect(bus.attached, isFalse);
    });

    test('the same event from two sockets within 2 s comes once; later, or with other content, again', () async {
      bus.attach();
      final frame = {'event': 'call.recording_started', 'call_id': 'call-1', 'recording_started_by_user_id': 'u-adv'};
      user.add({...frame, 'room_id': 'room-1'});
      rooms.last.emit(frame);
      await pumpEventQueue();
      expect(got, hasLength(1));

      rooms.last.emit({...frame, 'recording_started_by_user_id': 'u-client'});
      await pumpEventQueue();
      expect(got, hasLength(2), reason: 'different content');

      clock.now = clock.now.add(const Duration(seconds: 3));
      user.add({...frame, 'room_id': 'room-1'});
      await pumpEventQueue();
      expect(got, hasLength(3), reason: 'outside the window — a new event');
    });

    test('signal frames: only call.*, without a payload', () async {
      bus
        ..addSignal('participant.joined')
        ..addSignal('call.paused')
        ..addSignal('call.paused');
      await pumpEventQueue();
      expect(got, hasLength(1));
      expect(got.single.source, CallEventSource.signal);
      expect(got.single.hasPayload, isFalse);
      expect(got.single.isImmediate, isTrue);
    });

    test('signal frames with a payload (MOBILE §7.2): one copy for both sockets; another call is dropped', () async {
      final frame = {
        'event': 'call.resumed',
        'room_id': 'room-1',
        'call_id': 'call-1',
        'call': {'id': 'call-1', 'paused': false},
      };
      bus.addSignal('call.resumed', frame);
      user.add(frame);
      await pumpEventQueue();
      expect(got, hasLength(1), reason: 'signal socketi va /ws/users/me — bitta hodisa');
      expect(got.single.source, CallEventSource.signal);
      expect(got.single.payload['call'], {'id': 'call-1', 'paused': false});
      expect(got.single.isImmediate, isTrue);

      // Avval /ws/users/me kelsa ham — signal nusxasi tashlanadi.
      final consent = {'event': 'call.recording_consent_updated', 'room_id': 'room-1', 'call_id': 'call-1'};
      user.add(consent);
      await pumpEventQueue();
      bus.addSignal('call.recording_consent_updated', {...consent, 'type': 'call.recording_consent_updated'});
      await pumpEventQueue();
      expect(
        [for (final e in got) '${e.name}/${e.source.name}'],
        ['call.resumed/signal', 'call.recording_consent_updated/user'],
      );

      bus.addSignal('call.extended', {'event': 'call.extended', 'call_id': 'call-9'});
      await pumpEventQueue();
      expect(got, hasLength(2), reason: 'boshqa qo\'ng\'iroq');
    });

    test('the chat room treats the new call events as call events, not messages', () {
      expect(chatCallEvents, containsAll(const ['call.recording_consent_updated', 'call.recording_stopped']));
      for (final name in ['call.recording_consent_updated', 'call.paused', 'call.something_new']) {
        expect(isChatCallEvent(name), isTrue, reason: name);
      }
      // Tepadagi `status` yozuvniki / so'rovniki bo'lishi mumkin — qo'ng'iroq tugamaydi.
      expect(
        chatCallEventOver('call.recording_stopped', {
          'status': 'ended',
          'call': {'id': 'call-1', 'status': 'active'},
        }),
        isFalse,
      );
      expect(chatCallEventOver('call.recording_requested', {'status': 'cancelled'}), isFalse);
      expect(
        chatCallEventOver('call.recording_stopped', {
          'call': {'id': 'call-1', 'status': 'ended'},
        }),
        isTrue,
        reason: 'call.status — qo\'ng\'iroqniki',
      );
      expect(chatCallEventOver('call.updated', {'status': 'ended'}), isTrue);
    });

    test('immediate events: pause, resume, extensions and recording', () {
      for (final name in [
        'call.paused',
        'call.resumed',
        'call.extended',
        'call.recording_requested',
        'call.recording_permission_updated',
        'call.recording_consent_updated',
        'call.recording_started',
        'call.recording_stopped',
      ]) {
        expect(CallEventsBus.isImmediate(name), isTrue, reason: name);
      }
      expect(CallEventsBus.isImmediate('call.participant_joined'), isFalse);
      expect(CallEventsBus.isImmediate('call.ended'), isFalse);
    });
  });

  group('with the call controller', () {
    late FakeRoomSockets rooms;
    late FakeCallsRepository repo;
    late FakeUserSocket socket;
    late FakeDeviceChannel device;
    late ProviderContainer container;
    late bool paused;

    Future<CallSession> start(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = Prefs(await SharedPreferences.getInstance());
      rooms = FakeRoomSockets();
      paused = false;
      repo = FakeCallsRepository(
        onCall: (_, _) async => fakeCallInfo(people: const {'u-client': 'joined', 'u-adv': 'joined'}, paused: paused),
      );
      socket = FakeUserSocket();
      device = FakeDeviceChannel();
      container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(SignedInClient.new),
          userSocketProvider.overrideWithValue(socket),
          callsRepositoryProvider.overrideWithValue(repo),
          callMediaProvider.overrideWithValue(FakeCallMedia()),
          callDeviceProvider.overrideWithValue(device.device),
          callRoomSocketsProvider.overrideWithValue(rooms),
          prefsProvider.overrideWithValue(prefs),
        ],
      );
      final s = _session();
      container.listen(callControllerProvider(s), (_, _) {});
      for (var i = 0; i < 3; i++) {
        await tester.pump(Duration.zero);
      }
      return s;
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(Duration.zero);
      }
    }

    Future<void> stop(WidgetTester tester) async {
      container.dispose();
      await settle(tester);
      device.dispose();
    }

    testWidgets('no room socket during the call (MOBILE §7.2); call.paused on the call socket pauses at once', (
      tester,
    ) async {
      final s = await start(tester);
      expect(container.read(callControllerProvider(s)).phase, CallPhase.waiting);
      // Qo'ng'iroq hodisalari qo'ng'iroq socketi va /ws/users/me da keladi — qo'shimcha xona socketi ochilmaydi.
      expect(rooms.opened, isEmpty);
      final reads = repo.callReads;

      paused = true;
      repo.sockets.single.frame('call.paused');
      await settle(tester);
      expect(repo.callReads, reads + 1, reason: 'no 15 s wait');
      expect(container.read(callControllerProvider(s)).paused, isTrue);

      // Boshqa qo'ng'iroqniki (/ws/users/me) — e'tiborsiz.
      socket.emit({'event': 'call.resumed', 'room_id': 'room-1', 'call_id': 'call-2'});
      await settle(tester);
      expect(repo.callReads, reads + 1);

      await container.read(callControllerProvider(s).notifier).hangUp();
      await stop(tester);
    });

    testWidgets('modules see each GET call in callMetaProvider; refresh asks again; apply is applied', (tester) async {
      final s = await start(tester);
      final seen = <CallInfo?>[];
      container.listen<CallInfo?>(callMetaProvider(s), (_, next) => seen.add(next), fireImmediately: true);
      expect(seen.single?.participants, hasLength(2), reason: 'the first read happened while connecting');
      final meta = container.read(callMetaProvider(s).notifier);
      expect(meta.bound, isTrue);

      final reads = repo.callReads;
      await meta.refresh();
      await settle(tester);
      expect(repo.callReads, reads + 1);
      expect(seen, hasLength(2));

      // Modul amalining javobi (masalan POST pause) — boshqaruvchi qo'llaydi.
      meta.apply(fakeCallInfo(people: const {'u-client': 'joined', 'u-adv': 'joined'}, paused: true));
      await settle(tester);
      expect(container.read(callControllerProvider(s)).paused, isTrue);
      expect(seen.last?.paused, isTrue);

      // Qo'ng'iroq tugagan holat — tugaydi.
      meta.apply(fakeCallInfo(status: 'ended'));
      await settle(tester);
      expect(container.read(callControllerProvider(s)).phase, CallPhase.ended);
      expect(container.read(callControllerProvider(s)).endReason, CallEndReason.remoteEnded);
      await stop(tester);
    });

    testWidgets('modules get the call events through callEventsProvider, deduped across sockets', (tester) async {
      final s = await start(tester);
      final names = <String>[];
      container.read(callEventsProvider(s)).events.listen((e) => names.add('${e.name}/${e.source.name}'));
      final frame = {'event': 'call.recording_requested', 'room_id': 'room-1', 'call_id': 'call-1', 'user_id': 'u-adv'};
      // Bir hodisa ikki socketda (/ws/users/me va qo'ng'iroq socketi) — bitta bo'lib keladi.
      socket.emit(frame);
      repo.sockets.single.framePayload('call.recording_requested', frame);
      repo.sockets.single.framePayload('call.extended', const {'room_id': 'room-1', 'call_id': 'call-1'});
      await settle(tester);
      expect(names, ['call.recording_requested/user', 'call.extended/signal']);
      await stop(tester);
    });

    testWidgets('a room I cannot read (GET call 403 — a meeting guest, not a member) gets no room socket', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = Prefs(await SharedPreferences.getInstance());
      rooms = FakeRoomSockets();
      device = FakeDeviceChannel();
      repo = FakeCallsRepository(onCall: (_, _) async => throw ApiError(403));
      container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(SignedInClient.new),
          userSocketProvider.overrideWithValue(FakeUserSocket()),
          callsRepositoryProvider.overrideWithValue(repo),
          callMediaProvider.overrideWithValue(FakeCallMedia()),
          callDeviceProvider.overrideWithValue(device.device),
          callRoomSocketsProvider.overrideWithValue(rooms),
          prefsProvider.overrideWithValue(prefs),
        ],
      );
      final s = _session();
      container.listen(callControllerProvider(s), (_, _) {});
      await settle(tester);
      expect(container.read(callControllerProvider(s)).phase, CallPhase.waiting);
      expect(rooms.opened, isEmpty);
      await stop(tester);
    });

    testWidgets('an event that arrives while GET call is out reads the state once more afterwards', (tester) async {
      final gate = Completer<void>();
      final s = await start(tester);
      final reads = repo.callReads;
      repo.onCall = (_, _) async {
        await gate.future;
        return fakeCallInfo(people: const {'u-client': 'joined', 'u-adv': 'joined'}, paused: paused);
      };
      repo.sockets.single.frame('call.extended');
      await settle(tester);
      expect(repo.callReads, reads + 1);
      paused = true;
      repo.sockets.single.frame('call.paused');
      await settle(tester);
      expect(repo.callReads, reads + 1, reason: 'still out — no second request yet');
      gate.complete();
      await settle(tester);
      expect(repo.callReads, reads + 2, reason: 'one more read after the first');
      expect(container.read(callControllerProvider(s)).paused, isTrue);
      await stop(tester);
    });
  });
}
