import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart' show BaseOptions, Dio, Headers, HttpClientAdapter, RequestOptions, ResponseBody;
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_api.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';

import 'call_fakes.dart';

/// Qo'ng'iroq hayoti (soxta LiveKit, API, telefon kanali; vaqt — testWidgets'ning
/// soxta soati): ulanish tezligi, taymer, fon, uzilish, tugatish va yozuv.

const _token = 'lk-token-SECRET';
const _url = 'wss://lk.example/livekit';

CallSession _session({bool caller = true, bool video = false}) => CallSession(
  sessionId: 'call-1',
  url: _url,
  token: _token,
  room: 'lk-room',
  callType: video ? 'video' : 'audio',
  title: 'Dilnoza Rahimova',
  roomId: 'room-1',
  isCaller: caller,
);

/// Ikki kishilik qo'ng'iroq: men va advokat.
const _pair = {'u-client': 'joined', 'u-adv': 'joined'};

/// Uchrashuv: tashkilotchi (men) va yana ikki kishi.
const _meeting = {'u-client': 'joined', 'u-adv': 'joined', 'u-op': 'invited'};

/// Ulanadigan qo'ng'iroq va uning soxtalari.
class _Rig {
  _Rig(this.session, {this.people = _pair});

  final CallSession session;

  /// `GET .../calls/{call}` dagi ro'yxat (null — 404).
  Map<String, String>? people;
  String status = 'active';
  bool paused = false;

  /// GET call javobini ushlab turadi.
  Completer<void>? metaGate;
  Object? metaError;

  final log = <String>[];
  late final media = FakeCallMedia(log: log);
  late final repo = FakeCallsRepository(log: log, onCall: _answer);
  final socket = FakeUserSocket();
  final device = FakeDeviceChannel();
  late final Prefs prefs;
  late final ProviderContainer container;
  ProviderSubscription<CallViewState>? _sub;

  Future<CallInfo> _answer(String roomId, String callId) async {
    final gate = metaGate;
    if (gate != null) await gate.future;
    final err = metaError;
    if (err != null) throw err;
    final p = people;
    if (p == null) throw ApiError(404);
    return fakeCallInfo(status: status, people: p, paused: paused);
  }

  Future<void> start(WidgetTester tester, {void Function(FakeLkRoom room)? onRoom}) async {
    SharedPreferences.setMockInitialValues({});
    prefs = Prefs(await SharedPreferences.getInstance());
    media.onRoom = onRoom;
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(SignedInClient.new),
        userSocketProvider.overrideWithValue(socket),
        callsRepositoryProvider.overrideWithValue(repo),
        callMediaProvider.overrideWithValue(media),
        callDeviceProvider.overrideWithValue(device.device),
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

  /// Ekran yopildi — tugatish tugmasisiz: provider yopiladi.
  Future<void> closeScreen(WidgetTester tester) async {
    _sub?.close();
    _sub = null;
    await settle(tester);
  }

  /// Xonaga kadr: holat qayta o'qiladi (`GET call`).
  Future<void> nudge(WidgetTester tester) async {
    signal.frame('call.participant_updated');
    await settle(tester);
  }

  Future<void> lifecycle(WidgetTester tester, List<AppLifecycleState> states) async {
    for (final s in states) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(tester);
  }

  Future<void> dispose(WidgetTester tester) async {
    _sub?.close();
    container.dispose();
    await settle(tester);
    device.dispose();
  }
}

/// Microtask'lar va nol kechikishli taymerlar (Riverpod autoDispose shu
/// bilan rejalashtiriladi — `pump()` vaqtni surmasa ular ishlamaydi).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(Duration.zero);
  }
}

const _toBackground = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
const _toForeground = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

/// Soxta HTTP: har so'rov 403 (tarmoqqa chiqilmaydi).
class _Forbidden implements HttpClientAdapter {
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.path);
    return ResponseBody.fromString(
      jsonEncode(const {'detail': 'forbidden'}),
      403,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// JWT bo'lmagan token — oldindan yangilanmaydi; refresh token yo'q.
class _Tokens extends SecureStore {
  @override
  Future<String?> readAccess() async => 'tok';

  @override
  Future<String?> readRefresh() async => null;
}

void main() {
  group('leave/end reaches the backend exactly once', () {
    testWidgets('a 1:1 caller whose screen closes without hanging up ends the call', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.join('u-adv', name: 'Advokat');
      await settle(tester);
      expect(rig.state.phase, CallPhase.live);

      await rig.closeScreen(tester);
      expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: true)]);
      expect(rig.repo.left, isEmpty);
      expect(rig.signal.sent.where((e) => e != 'call.join'), ['call.end']);
      await rig.dispose(tester);
      expect(rig.repo.hungUp, hasLength(1), reason: 'disposing the container sends nothing more');
    });

    testWidgets('a participant whose screen closes leaves the call', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);

      await rig.closeScreen(tester);
      expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: false)]);
      expect(rig.signal.sent.last, 'call.leave');
      await rig.dispose(tester);
    });

    testWidgets('a meeting host who drops out only leaves — the meeting goes on', (tester) async {
      final rig = _Rig(_session(), people: _meeting);
      await rig.start(tester);
      rig.room.join('u-adv');
      rig.room.join('u-op');
      await settle(tester);

      await rig.closeScreen(tester);
      expect(rig.repo.left, ['call-1']);
      expect(rig.repo.hungUp, isEmpty);
      expect(rig.signal.sent.last, 'call.leave');
      await rig.dispose(tester);
    });

    testWidgets('hanging up and then closing sends one request', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);

      await rig.ctrl.hangUp();
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.state.endedByMe, isTrue);
      await rig.closeScreen(tester);
      expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: true)]);
      expect(rig.signal.sent.where((e) => e == 'call.end'), hasLength(1));
      await rig.dispose(tester);
    });

    testWidgets('a call the other side ended needs nothing on close', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);

      rig.socket.emit({'event': 'call.ended', 'room_id': 'room-1', 'call_id': 'call-1'});
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.state.endedByMe, isFalse);
      await rig.closeScreen(tester);
      expect(rig.repo.hungUp, isEmpty);
      expect(rig.repo.left, isEmpty);
      await rig.dispose(tester);
    });

    testWidgets('a caller whose screen dies while still connecting ends the call', (tester) async {
      final rig = _Rig(_session());
      final gate = Completer<void>();
      await rig.start(tester, onRoom: (r) => r.connectGate = gate);
      expect(rig.state.phase, CallPhase.connecting);

      await rig.closeScreen(tester);
      expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: true)], reason: 'the callee must not keep ringing');
      gate.complete();
      await rig.dispose(tester);
    });
  });

  group('everyone left', () {
    testWidgets('a 1:1 caller alone for 10 s ends the call on the backend', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      rig.room.leave('u-adv');
      await settle(tester);
      expect(rig.state.emptyLeft, CallController.emptyGraceSeconds);

      await tester.pump(const Duration(seconds: 9));
      expect(rig.state.phase, CallPhase.live);
      expect(rig.repo.hungUp, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.state.endedByMe, isFalse, reason: 'the screen closes itself');
      expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: true)]);
      expect(rig.signal.sent.last, 'call.end');

      await rig.closeScreen(tester);
      expect(rig.repo.hungUp, hasLength(1));
      await rig.dispose(tester);
    });

    testWidgets('a 1:1 participant alone for 10 s leaves', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      rig.room.leave('u-adv');
      await tester.pump(const Duration(seconds: 10));
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: false)]);
      await rig.dispose(tester);
    });

    testWidgets('a meeting that empties ends only on this phone, as before', (tester) async {
      final rig = _Rig(_session(), people: _meeting);
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      rig.room.leave('u-adv');
      await tester.pump(const Duration(seconds: 10));
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.repo.hungUp, isEmpty);
      expect(rig.repo.left, isEmpty);
      await rig.closeScreen(tester);
      expect(rig.repo.hungUp, isEmpty, reason: 'nothing more on close either');
      await rig.dispose(tester);
    });

    testWidgets('someone coming back cancels the countdown', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      rig.room.leave('u-adv');
      await tester.pump(const Duration(seconds: 4));
      rig.room.join('u-adv');
      await settle(tester);
      expect(rig.state.emptyLeft, isNull);
      await tester.pump(const Duration(seconds: 10));
      expect(rig.state.phase, CallPhase.live);
      expect(rig.repo.hungUp, isEmpty);
      await rig.dispose(tester);
    });
  });

  group('the microphone goes on as soon as the room is joined', () {
    testWidgets('the speaker preference is set before joining; GET call goes out in parallel', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      expect(rig.log.indexOf('speaker:false'), lessThan(rig.log.indexOf('connect')));
      expect(rig.log.indexOf('GET call'), lessThan(rig.log.indexOf('connect')));
      expect(rig.log, contains('mic:on'));
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.state.micOn, isTrue);
      await rig.dispose(tester);
    });

    testWidgets('a slow GET call holds the microphone for at most 2.5 s', (tester) async {
      final rig = _Rig(_session())..metaGate = Completer<void>();
      await rig.start(tester);
      expect(rig.log, ['GET call', 'speaker:false', 'connect']);
      expect(rig.state.phase, CallPhase.connecting);

      await tester.pump(const Duration(milliseconds: 2400));
      expect(rig.log, isNot(contains('mic:on')));
      await tester.pump(const Duration(milliseconds: 100));
      await settle(tester);
      expect(rig.log.last, 'mic:on', reason: 'the GET call is still out — nobody waits for it any longer');
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.repo.callReads, 1);

      rig.metaGate!.complete();
      await settle(tester);
      expect(rig.state.micOn, isTrue);
      await rig.dispose(tester);
    });

    testWidgets('a slow join does not add the 2.5 s on top — the answer is already there', (tester) async {
      final rig = _Rig(_session());
      final gate = Completer<void>();
      await rig.start(tester, onRoom: (r) => r.connectGate = gate);
      await tester.pump(const Duration(seconds: 1));
      expect(rig.log, isNot(contains('mic:on')));
      gate.complete();
      await settle(tester);
      expect(rig.log.last, 'mic:on');
      expect(rig.state.phase, CallPhase.waiting);
      await rig.dispose(tester);
    });

    testWidgets('a video call does not wait for the camera', (tester) async {
      final rig = _Rig(_session(video: true));
      final cam = Completer<void>();
      await rig.start(tester, onRoom: (r) => r.local.camGate = cam);
      expect(rig.state.phase, CallPhase.waiting, reason: 'live before the camera permission is answered');
      expect(rig.state.micOn, isTrue);
      expect(rig.log.indexOf('mic:on'), lessThan(rig.log.indexOf('cam:on')));
      expect(rig.state.camOn, isFalse);

      cam.complete();
      await settle(tester);
      expect(rig.state.camOn, isTrue);
      expect(rig.state.canSwitchCamera, isTrue);
      await rig.dispose(tester);
    });

    testWidgets('a pause that is only learned after the mic went on silences it again', (tester) async {
      final rig = _Rig(_session(caller: false))..metaGate = Completer<void>();
      rig.paused = true;
      await rig.start(tester);
      await tester.pump(const Duration(milliseconds: 2500));
      await settle(tester);
      expect(rig.state.micOn, isTrue);

      rig.metaGate!.complete();
      await settle(tester);
      expect(rig.log.sublist(rig.log.indexOf('mic:on')), containsAllInOrder(['mic:on', 'mic:off']));
      expect(rig.state.paused, isTrue);
      expect(rig.state.micOn, isFalse);
      await rig.dispose(tester);
    });

    testWidgets('a meeting already paused publishes nothing', (tester) async {
      final rig = _Rig(_session(caller: false))..paused = true;
      await rig.start(tester);
      expect(rig.log, isNot(contains('mic:on')));
      expect(rig.state.paused, isTrue);
      expect(rig.state.phase, CallPhase.waiting);
      await rig.dispose(tester);
    });
  });

  group('the call timer', () {
    testWidgets('a caller counts from the moment the other side picks up', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.state.startedAt, isNull, reason: 'ringing time is not call time');

      await tester.pump(const Duration(seconds: 7));
      final before = DateTime.now();
      rig.room.join('u-adv');
      await settle(tester);
      expect(rig.state.phase, CallPhase.live);
      expect(rig.state.startedAt, isNotNull);
      expect(rig.state.startedAt!.isBefore(before.subtract(const Duration(seconds: 1))), isFalse);
      await rig.dispose(tester);
    });

    testWidgets('a callee counts from joining', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      expect(rig.state.startedAt, isNotNull);
      await rig.dispose(tester);
    });

    testWidgets('reconnecting after a drop keeps the timer', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      final started = rig.state.startedAt;
      expect(started, isNotNull);

      rig.room.drop();
      await settle(tester);
      expect(rig.state.phase, CallPhase.failed);
      await tester.pump(const Duration(seconds: 3));
      unawaited(rig.ctrl.retry());
      await settleCall(tester);
      expect(rig.media.rooms, hasLength(2));
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.state.startedAt, same(started));
      await rig.dispose(tester);
    });
  });

  group('in the background the camera is off and the room knows it', () {
    testWidgets('leaving the app turns the camera off; coming back turns it on again', (tester) async {
      final rig = _Rig(_session(video: true));
      await rig.start(tester);
      expect(rig.state.camOn, isTrue);

      await rig.lifecycle(tester, _toBackground);
      expect(rig.log.last, 'cam:off');
      expect(rig.state.camOn, isFalse);
      expect(rig.repo.patches, [
        {'camera_enabled': false},
      ]);
      expect(rig.state.micOn, isTrue, reason: 'the call itself goes on');

      await rig.lifecycle(tester, _toForeground);
      expect(rig.log.last, 'cam:on');
      expect(rig.state.camOn, isTrue);
      expect(rig.repo.patches.last, {'camera_enabled': true});
      await rig.dispose(tester);
    });

    testWidgets('a camera I had turned off stays off', (tester) async {
      final rig = _Rig(_session(video: true));
      await rig.start(tester);
      await rig.ctrl.toggleCamera();
      await settle(tester);
      expect(rig.state.camOn, isFalse);
      final patches = rig.repo.patches.length;

      await rig.lifecycle(tester, _toBackground);
      await rig.lifecycle(tester, _toForeground);
      expect(rig.state.camOn, isFalse);
      expect(rig.repo.patches, hasLength(patches));
      await rig.dispose(tester);
    });

    testWidgets('a meeting paused while away brings the camera back only when it resumes', (tester) async {
      final rig = _Rig(_session(video: true, caller: false));
      await rig.start(tester);
      expect(rig.state.camOn, isTrue);
      await rig.lifecycle(tester, _toBackground);

      rig.paused = true;
      await rig.nudge(tester);
      expect(rig.state.paused, isTrue);
      await rig.lifecycle(tester, _toForeground);
      expect(rig.state.camOn, isFalse, reason: 'nothing is published during a pause');

      rig.paused = false;
      await rig.nudge(tester);
      expect(rig.state.paused, isFalse);
      expect(rig.state.camOn, isTrue);
      expect(rig.state.micOn, isTrue);
      await rig.dispose(tester);
    });
  });

  group('my own "left" row while LiveKit is reconnecting', () {
    testWidgets('is ignored while reconnecting and for 10 s after it', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      rig.room.join('u-adv');
      await tester.pump(const Duration(seconds: 11));
      await rig.nudge(tester);
      expect(rig.state.phase, CallPhase.live);

      rig.room.reconnecting();
      await settle(tester);
      expect(rig.state.phase, CallPhase.reconnecting);
      rig.people = {'u-client': 'left', 'u-adv': 'joined'};
      await rig.nudge(tester);
      expect(rig.state.phase, CallPhase.reconnecting, reason: 'the webhook saw the drop, LiveKit is still on it');

      rig.room.reconnected();
      await settle(tester);
      expect(rig.state.phase, CallPhase.live);
      await tester.pump(const Duration(seconds: 9));
      await rig.nudge(tester);
      expect(rig.state.phase, CallPhase.live);

      await tester.pump(const Duration(seconds: 2));
      await rig.nudge(tester);
      expect(rig.state.phase, CallPhase.ended, reason: 'still "left" after the grace — I left elsewhere');
      await rig.dispose(tester);
    });

    testWidgets('a removal ends the call at once', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      rig.room.reconnecting();
      rig.people = {'u-client': 'removed', 'u-adv': 'joined'};
      await rig.nudge(tester);
      expect(rig.state.phase, CallPhase.ended);
      await rig.dispose(tester);
    });
  });

  group('LiveKit gave up reconnecting', () {
    testWidgets('a call still active on the backend offers "try again" with a fresh token', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      final reads = rig.repo.callReads;

      rig.room.drop();
      await settle(tester);
      expect(rig.repo.callReads, reads + 1);
      expect(rig.state.phase, CallPhase.failed);
      expect(rig.state.dropped, isTrue);
      expect(rig.repo.hungUp, isEmpty);

      unawaited(rig.ctrl.retry());
      await settleCall(tester);
      expect(rig.repo.joined, ['room-1/call-1']);
      expect(rig.state.phase, CallPhase.waiting);
      expect(rig.state.dropped, isFalse);
      expect(rig.signal.sent.where((e) => e == 'call.join'), hasLength(1), reason: 'the room hears I am back');
      await rig.dispose(tester);
    });

    testWidgets('a call that ended meanwhile simply ends', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      rig.status = 'ended';
      rig.room.drop();
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.state.dropped, isFalse);
      await rig.closeScreen(tester);
      expect(rig.repo.hungUp, isEmpty);
      await rig.dispose(tester);
    });

    testWidgets('a deleted room ends the call without asking', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      final reads = rig.repo.callReads;
      rig.room.drop(lk.DisconnectReason.roomDeleted);
      await settle(tester);
      expect(rig.state.phase, CallPhase.ended);
      expect(rig.repo.callReads, reads);
      await rig.dispose(tester);
    });

    testWidgets('no internet to ask — still "try again"', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      rig.metaError = ApiError.network();
      rig.room.drop();
      await settle(tester);
      expect(rig.state.phase, CallPhase.failed);
      expect(rig.state.dropped, isTrue);

      // Qayta urinish o'rniga yopdi: qatnashchi sifatida chiqadi.
      rig.ctrl.leaveFailed();
      await settle(tester);
      expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: false)]);
      await rig.closeScreen(tester);
      expect(rig.repo.hungUp, hasLength(1));
      await rig.dispose(tester);
    });
  });

  group('the active-call record in Prefs', () {
    testWidgets('holds the ids — never the LiveKit token or url — and goes away when the call ends', (tester) async {
      final rig = _Rig(_session(caller: false));
      await rig.start(tester);
      final rec = rig.prefs.activeCall;
      expect(rec, isNotNull);
      expect(rec!.keys.toSet(), Prefs.activeCallKeys);
      expect(rec['room_id'], 'room-1');
      expect(rec['call_id'], 'call-1');
      expect(rec['call_type'], 'audio');
      expect(rec['is_caller'], isFalse);
      expect(rec['title'], 'Dilnoza Rahimova');
      expect(rec['started_at'], rig.state.startedAt!.millisecondsSinceEpoch);
      final raw = (await SharedPreferences.getInstance()).getString('active_call')!;
      expect(raw, isNot(contains(_token)));
      expect(raw, isNot(contains('lk.example')));

      await rig.ctrl.hangUp();
      await settle(tester);
      expect(rig.prefs.activeCall, isNull);
      await rig.dispose(tester);
    });

    testWidgets('a caller still ringing is saved without a start time, then with one', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      expect(rig.prefs.activeCall!['started_at'], isNull);
      rig.room.join('u-adv');
      await settle(tester);
      expect(rig.prefs.activeCall!['started_at'], rig.state.startedAt!.millisecondsSinceEpoch);
      await rig.dispose(tester);
    });

    testWidgets('a dropped call keeps its record; closing the screen clears it', (tester) async {
      final rig = _Rig(_session());
      await rig.start(tester);
      rig.room.join('u-adv');
      await settle(tester);
      rig.room.drop();
      await settle(tester);
      expect(rig.state.dropped, isTrue);
      expect(rig.prefs.activeCall, isNotNull, reason: 'the call is still on — the app may offer to rejoin');

      await rig.closeScreen(tester);
      expect(rig.prefs.activeCall, isNull);
      await rig.dispose(tester);
    });

    testWidgets('an unknown key, a nested value or a token never gets stored', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = Prefs(await SharedPreferences.getInstance());
      await prefs.setActiveCall({
        'room_id': 'r',
        'call_id': 'c',
        'token': _token,
        'livekit_url': _url,
        'title': {'nested': _token},
      });
      expect(prefs.activeCall, {'room_id': 'r', 'call_id': 'c'});
      await prefs.clearActiveCall(callId: 'other');
      expect(prefs.activeCall, isNotNull, reason: "another call's close does not clear it");
      await prefs.clearActiveCall(callId: 'c');
      expect(prefs.activeCall, isNull);
    });
  });

  testWidgets('a signal socket that is down does not stop the API farewell', (tester) async {
    final rig = _Rig(_session());
    await rig.start(tester);
    rig.room.join('u-adv');
    await settle(tester);
    rig.signal.open = false;
    await rig.closeScreen(tester);
    expect(rig.repo.hungUp, [(callId: 'call-1', isCaller: true)]);
    await rig.dispose(tester);
  });

  testWidgets('the default media and device seams are inert in tests', (tester) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(callDeviceProvider).enabled, isFalse);
    expect(c.read(callMediaProvider), isA<CallMedia>());
    expect(CallMedia.isHeadset(const lk.MediaDevice('x', 'AirPods', 'audiooutput', 'BluetoothA2DPOutput')), isTrue);
    expect(CallMedia.isHeadset(const lk.MediaDevice('x', 'Receiver', 'audiooutput', 'Receiver')), isFalse);
    expect(CallMedia.isHeadset(const lk.MediaDevice('bluetooth', 'Buds', 'audiooutput', 'bluetooth')), isTrue);
    expect(CallMedia.isHeadset(const lk.MediaDevice('speaker', 'Speaker', 'audiooutput', 'speaker')), isFalse);
    expect(CallsRepository.farewellTimeout, const Duration(seconds: 3));
    expect(CallDeviceAction.values, hasLength(2));
  });

  test("GET call is a background read: its 403 does not stir the session, the join-token's still does", () async {
    final http = _Forbidden();
    Dio dio() => Dio(BaseOptions(baseUrl: 'https://api.test', validateStatus: (_) => true))..httpClientAdapter = http;
    final api = ApiClient(tokens: _Tokens(), dio: dio(), plainDio: dio());
    addTearDown(api.dispose);
    final events = <ApiEvent>[];
    final sub = api.events.listen(events.add);
    addTearDown(sub.cancel);
    final calls = CallsApi(api);

    // Xona a'zosi bo'lmagan taklif qilingan qatnashchi qo'shilgan zahoti shu
    // so'rovda 403 oladi: `/auth/me` qayta o'qilib, router ochiq qo'ng'iroq
    // ekranini yopib yubormasin.
    await expectLater(calls.call('room-1', 'call-1'), throwsA(isA<ApiError>().having((e) => e.status, 'status', 403)));
    await Future<void>.delayed(const Duration(milliseconds: 1));
    expect(events, isEmpty);

    await expectLater(calls.joinToken('room-1', 'call-1'), throwsA(isA<ApiError>()));
    await Future<void>.delayed(const Duration(milliseconds: 1));
    expect(events, [isA<ForbiddenEvent>()], reason: 'a user action still re-checks access');
    expect(http.paths, ['/secure-chats/room-1/calls/call-1', '/secure-chats/room-1/calls/call-1/join-token']);
  });
}
