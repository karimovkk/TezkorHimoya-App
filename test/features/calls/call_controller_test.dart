import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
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

import 'call_fakes.dart';

/// LiveKit ma'lumotisiz sessiya: `_connect` xona yaratmasdan `failed` bo'ladi
/// (testda LiveKit va tarmoq yo'q).
CallSession _session({bool isCaller = true}) => CallSession(
  sessionId: 'call-1',
  url: '',
  token: '',
  room: '',
  callType: 'audio',
  roomId: 'room-1',
  isCaller: isCaller,
);

/// Ulanib bo'lmagan qo'ng'iroq. [joinCreds] — qayta urinishdagi join-token javobi.
Future<(ProviderContainer, FakeCallsRepository)> _failed(
  CallSession s, {
  Map<String, dynamic> joinCreds = const {},
}) async {
  final repo = FakeCallsRepository(joinCreds: joinCreds);
  final socket = FakeUserSocket();
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      sessionProvider.overrideWith(SignedInClient.new),
      userSocketProvider.overrideWithValue(socket),
      callsRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);
  container.listen(callControllerProvider(s), (_, _) {});
  await pumpEventQueue();
  expect(container.read(callControllerProvider(s)).phase, CallPhase.failed);
  return (container, repo);
}

/// Ulangan qo'ng'iroq (soxta LiveKit, API, socketlar; vaqt — testWidgets'ning
/// soxta soati): hodisalar va holat oqimi uchun.
class _Live {
  _Live(this.tester);

  final WidgetTester tester;
  final socket = FakeUserSocket();
  final rooms = FakeRoomSockets();
  final device = FakeDeviceChannel();
  late final repo = FakeCallsRepository(
    onCall: (_, _) async => fakeCallInfo(people: const {'u-client': 'joined', 'u-adv': 'joined'}),
  );
  late final ProviderContainer container;
  final session = const CallSession(
    sessionId: 'call-1',
    url: 'wss://lk.example/livekit',
    token: 'lk-token',
    room: 'lk-room',
    callType: 'audio',
    roomId: 'room-1',
  );

  Future<void> start() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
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
    container.listen(callControllerProvider(session), (_, _) {});
    await settle();
  }

  CallViewState get state => container.read(callControllerProvider(session));
  FakeSignalSocket get signal => repo.sockets.single;

  Future<void> settle() async {
    for (var i = 0; i < 3; i++) {
      await tester.pump(Duration.zero);
    }
  }

  Future<void> stop() async {
    container.dispose();
    await settle();
    device.dispose();
  }
}

void main() {
  test('a LiveKit disconnect of a room that never connected is a failure, not an end', () {
    // livekit_client join xatosida ham RoomDisconnectedEvent yuboradi — `connect`
    // ning catch'i holatni `failed` qilganidan keyin.
    expect(CallController.disconnectFails(connected: false, phase: CallPhase.failed), isTrue);
    expect(CallController.disconnectFails(connected: false, phase: CallPhase.connecting), isTrue);
    expect(CallController.disconnectFails(connected: true, phase: CallPhase.connecting), isTrue);
    // Ulangan qo'ng'iroq uzilsa — tugadi.
    expect(CallController.disconnectFails(connected: true, phase: CallPhase.live), isFalse);
    expect(CallController.disconnectFails(connected: true, phase: CallPhase.waiting), isFalse);
    expect(CallController.disconnectFails(connected: true, phase: CallPhase.reconnecting), isFalse);
  });

  test('a caller who closes a call that never connected ends it for everyone', () async {
    final s = _session();
    final (container, repo) = await _failed(s);
    container.read(callControllerProvider(s).notifier).leaveFailed();
    await pumpEventQueue();
    expect(repo.hungUp, [(callId: 'call-1', isCaller: true)]);

    // Ikkinchi marta yopish yana so'rov yubormaydi.
    container.read(callControllerProvider(s).notifier).leaveFailed();
    await pumpEventQueue();
    expect(repo.hungUp, hasLength(1));
  });

  test('a participant who closes a failed call sends nothing', () async {
    final s = _session(isCaller: false);
    final (container, repo) = await _failed(s);
    container.read(callControllerProvider(s).notifier).leaveFailed();
    await pumpEventQueue();
    expect(repo.hungUp, isEmpty);
  });

  test('retry asks for a fresh join token first; without one it fails again', () async {
    final s = _session();
    final (container, repo) = await _failed(s);
    await container.read(callControllerProvider(s).notifier).retry();
    expect(repo.joined, ['room-1/call-1']);
    expect(container.read(callControllerProvider(s)).phase, CallPhase.failed);
    expect(repo.hungUp, isEmpty);
  });

  test('retry after leaving does nothing', () async {
    final s = _session();
    final (container, repo) = await _failed(s);
    final ctrl = container.read(callControllerProvider(s).notifier);
    ctrl.leaveFailed();
    await ctrl.retry();
    expect(repo.joined, isEmpty);
  });

  group('peers: camera and a shared screen are separate (screen-share stage)', () {
    testWidgets('a sharer gets screen + camera; a share-only peer keeps video = screen; muted tracks are ignored', (
      tester,
    ) async {
      final media = _ShareMedia();
      final device = FakeDeviceChannel();
      final s = CallSession(
        sessionId: 'call-1',
        url: 'wss://lk.example',
        token: 'tok',
        room: 'lk',
        callType: 'video',
        roomId: 'room-1',
      );
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          sessionProvider.overrideWith(SignedInClient.new),
          userSocketProvider.overrideWithValue(FakeUserSocket()),
          callsRepositoryProvider.overrideWithValue(FakeCallsRepository()),
          callMediaProvider.overrideWithValue(media),
          callDeviceProvider.overrideWithValue(device.device),
        ],
      );
      final sub = container.listen(callControllerProvider(s), (_, _) {});
      for (var i = 0; i < 3; i++) {
        await tester.pump(Duration.zero);
      }
      final cam = _VideoTrack();
      final screen = _VideoTrack();
      media.share.add(
        _SharingPeer('u-b', 'Malika', [
          _Pub(lk.TrackSource.camera, cam),
          _Pub(lk.TrackSource.screenShareVideo, screen),
        ]),
      );
      final onlyScreen = _VideoTrack();
      media.share.add(_SharingPeer('u-c', 'Olim', [_Pub(lk.TrackSource.screenShareVideo, onlyScreen)]));
      media.share.add(_SharingPeer('u-d', 'Aziz', [_Pub(lk.TrackSource.camera, _VideoTrack(), muted: true)]));
      for (final p in media.share.peers.values) {
        media.room.emit(lk.ParticipantConnectedEvent(participant: p));
      }
      media.room.notifyListeners();
      for (var i = 0; i < 3; i++) {
        await tester.pump(Duration.zero);
      }
      final peers = {for (final p in container.read(callControllerProvider(s)).peers) p.identity: p};
      expect(identical(peers['u-b']!.video, cam), isTrue, reason: 'camera first');
      expect(identical(peers['u-b']!.screen, screen), isTrue);
      expect(identical(peers['u-b']!.camera, cam), isTrue);
      expect(identical(peers['u-c']!.video, onlyScreen), isTrue, reason: 'falls back to the screen, as before');
      expect(identical(peers['u-c']!.screen, onlyScreen), isTrue);
      expect(peers['u-c']!.camera, isNull);
      expect(peers['u-d']!.video, isNull, reason: 'a muted camera is not shown');
      expect(peers['u-d']!.screen, isNull);
      sub.close();
      container.dispose();
      for (var i = 0; i < 3; i++) {
        await tester.pump(Duration.zero);
      }
      device.dispose();
    });
  });

  // MOBILE §7.2 (2026-11-21): pauza, uzaytirish, to'lovli uzaytirish va
  // yozib olish hodisalari signal socketida va `/ws/users/me` da keladi —
  // qo'ng'iroq paytida xona socketi ochilmaydi; signal kadri modullarga
  // mazmuni bilan; hodisadagi to'liq `call` — takror GET o'rniga.
  group('call events without the room socket (MOBILE §7.2)', () {
    testWidgets('no room socket is opened during the call; the user socket still drives it', (tester) async {
      final c = _Live(tester);
      await c.start();
      expect(c.state.phase, CallPhase.waiting);
      expect(c.rooms.opened, isEmpty, reason: 'no extra socket during a call');
      final reads = c.repo.callReads;
      c.socket.emit({'event': 'call.resumed', 'room_id': 'room-1', 'call_id': 'call-1'});
      await c.settle();
      expect(c.repo.callReads, reads + 1, reason: 'no full call object — GET call once');
      await c.stop();
    });

    testWidgets('signal frames reach the modules with their payload, once with the user socket copy', (tester) async {
      final c = _Live(tester);
      await c.start();
      final got = <CallEvent>[];
      c.container.read(callEventsProvider(c.session)).events.listen(got.add);
      final frame = {
        'room_id': 'room-1',
        'call_id': 'call-1',
        'extra': {'id': 'x-1'},
      };
      c.signal.framePayload('call.resumed', frame);
      c.socket.emit({...frame, 'event': 'call.resumed'});
      await c.settle();
      expect(got, hasLength(1));
      expect(got.single.source, CallEventSource.signal);
      expect(got.single.payload['extra'], {'id': 'x-1'});
      // Faqat turi (eski soxta kadr) — shinaga yetmaydi: takror yo'q.
      c.signal.frame('call.paused');
      await c.settle();
      expect(got, hasLength(1));
      await c.stop();
    });

    testWidgets('a full call object in the event is applied at once, without GET call', (tester) async {
      final c = _Live(tester);
      // Birinchi `GET call`: vaqt chegarasi va MENING huquqlarim (har qatnashchiga alohida).
      c.repo.onCall = (_, _) async => CallInfo.fromJson(const {
        'id': 'call-1',
        'room_id': 'room-1',
        'status': 'active',
        'paused': false,
        'max_duration_minutes': 30,
        'permissions': {'can_invite': true},
        'participants': [
          {'user_id': 'u-client', 'status': 'joined'},
          {'user_id': 'u-adv', 'status': 'joined'},
        ],
      });
      await c.start();
      final seen = <CallInfo?>[];
      c.container.listen(callMetaProvider(c.session), (_, next) => seen.add(next));
      final reads = c.repo.callReads;
      c.socket.emit({
        'event': 'call.paused',
        'room_id': 'room-1',
        'call_id': 'call-1',
        'call': {
          'id': 'call-1',
          'room_id': 'room-1',
          'status': 'active',
          'paused': true,
          // Hodisada boshqa odamning huquqlari — olinmaydi.
          'permissions': {'can_invite': false},
          'participants': [
            {'user_id': 'u-client', 'status': 'joined'},
            {'user_id': 'u-adv', 'status': 'joined'},
          ],
        },
      });
      await c.settle();
      expect(c.state.paused, isTrue);
      expect(seen.last?.paused, isTrue, reason: 'modules see it through callMetaProvider');
      expect(seen.last?.permissions.canInvite, isTrue, reason: 'my own permissions stay from GET call');
      expect(seen.last?.maxDurationMinutes, 30, reason: 'fields the event lacks stay from GET call');
      expect(c.repo.callReads, reads, reason: 'no repeated GET');
      c.repo.onCall = (_, _) async => fakeCallInfo(people: const {'u-client': 'joined', 'u-adv': 'joined'});

      // Qisman obyekt (pauza yoki ro'yxatsiz) — holat qayta o'qiladi.
      c.socket.emit({
        'event': 'call.resumed',
        'room_id': 'room-1',
        'call_id': 'call-1',
        'call': {'id': 'call-1', 'status': 'active'},
      });
      await c.settle();
      expect(c.repo.callReads, reads + 1);
      expect(c.state.paused, isFalse, reason: 'GET call says not paused');
      // Boshqa qo'ng'iroqning obyekti — qo'llanmaydi.
      c.socket.emit({
        'event': 'call.paused',
        'room_id': 'room-1',
        'call': {'id': 'call-9', 'status': 'active', 'paused': true, 'participants': []},
      });
      await c.settle();
      expect(c.state.paused, isFalse);
      await c.stop();
    });

    testWidgets('call.extended counts once from both sockets (even without a payload); a later one again', (
      tester,
    ) async {
      final c = _Live(tester);
      await c.start();
      expect(c.state.extendedSeq, 0);
      c.signal.frame('call.extended');
      c.socket.emit({'event': 'call.extended', 'room_id': 'room-1', 'call_id': 'call-1'});
      await c.settle();
      expect(c.state.extendedSeq, 1);
      await tester.pump(CallController.extendedQuietFor);
      await c.settle();
      c.socket.emit({'event': 'call.extended', 'room_id': 'room-1', 'call_id': 'call-1', 'extended_minutes': 30});
      await c.settle();
      expect(c.state.extendedSeq, 2);
      await tester.pump(CallController.extendedQuietFor);
      await c.stop();
    });
  });
}

/// Video trek o'rnida (LiveKit'siz).
class _VideoTrack implements lk.RemoteVideoTrack {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// E'lon qilingan video (manbasi, o'chirilganmi, trek).
class _Pub implements lk.RemoteTrackPublication<lk.RemoteVideoTrack> {
  _Pub(this.source, this.track, {this.muted = false});

  @override
  final lk.TrackSource source;
  @override
  final lk.RemoteVideoTrack? track;
  @override
  final bool muted;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Kamerasi va/yoki ekrani bor suhbatdosh.
class _SharingPeer extends FakeRemoteParticipant {
  _SharingPeer(super.identity, super.name, this.pubs);

  final List<lk.RemoteTrackPublication<lk.RemoteVideoTrack>> pubs;

  @override
  List<lk.RemoteTrackPublication<lk.RemoteVideoTrack>> get videoTrackPublications => pubs;
}

/// Qo'shimcha suhbatdoshlar ([FakeLkRoom] ro'yxatiga qo'shiladi).
class _Extra {
  final peers = <String, lk.RemoteParticipant>{};

  void add(lk.RemoteParticipant p) => peers[p.identity] = p;
}

class _ShareRoom extends FakeLkRoom {
  _ShareRoom(super.log, this.extra);

  final _Extra extra;

  @override
  UnmodifiableMapView<String, lk.RemoteParticipant> get remoteParticipants =>
      UnmodifiableMapView({...super.remoteParticipants, ...extra.peers});
}

class _ShareMedia extends FakeCallMedia {
  final share = _Extra();

  @override
  lk.Room createRoom(lk.RoomOptions options) {
    final r = _ShareRoom(log, share);
    rooms.add(r);
    return r;
  }
}
