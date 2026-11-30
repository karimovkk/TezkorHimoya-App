import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/pcm_tap.dart';
import 'package:tezkor_himoya_app/core/recording/recorder_clock.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_room_socket.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/recording_api.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';

import '../../../core/recording/recorder_fakes.dart';
import '../call_fakes.dart';
import 'rec_fakes.dart';

/// Yozib olish hook'lari (H1–H13) HAQIQIY `CallController` ichida: soxta
/// LiveKit xonasi (`FakeCallMedia`), haqiqiy `LiveKitRecRoom` va haqiqiy
/// yozuvchi (`MeetingRecorderService`; ombor va fayl — xotirada). Tarmoq,
/// mikrofon va disk yo'q; backend yozuvlari — soxta `RecordingApi`.

/// Kirgan advokat (`u-adv`).
class _Lawyer extends SessionController {
  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson(const {'id': 'u-adv', 'role': 'advokat', 'name': 'Dilnoza Rahimova'}),
  );
}

/// Yozuvchi: to'xtatish va manbalar yangilanishi jurnalga.
class _SpyRecorder extends MeetingRecorderService {
  _SpyRecorder(this.log);

  final List<String> log;
  int sourceUpdates = 0;

  @override
  void setSources(Map<String, PcmSource> sources) {
    sourceUpdates++;
    super.setSources(sources);
  }

  @override
  Future<MeetingRecording?> stop({bool discard = false}) {
    log.add('recorder.stop');
    return super.stop(discard: discard);
  }
}

/// Fayl yopilishi jurnalga (yozuv shu paytda saqlanadi).
class _Sink extends FakeSink {
  _Sink(this.log);

  final List<String> log;

  @override
  Future<int> close() {
    log.add('file.close');
    return super.close();
  }
}

/// Yozuvchining soati — test o'zi suradi.
class _Clock implements RecorderClock {
  Duration elapsed = Duration.zero;

  @override
  DateTime now() => DateTime.utc(2026, 11, 21, 10).add(elapsed);

  @override
  Duration Function() startWatch() {
    final at = elapsed;
    return () => elapsed - at;
  }
}

/// `GET .../calls/{call}`: mijoz — tashkilotchi, advokat — qatnashchi.
CallInfo _info({String recordingBy = '', bool paused = false}) => CallInfo.fromJson({
  'id': 'call-1',
  'room_id': 'room-1',
  'status': 'active',
  'paused': paused,
  if (recordingBy.isNotEmpty) 'recording_started_by_user_id': recordingBy,
  'participants': [
    {'user_id': 'u-client', 'name': 'Aziz Karimov', 'status': 'joined', 'role': 'host'},
    {'user_id': 'u-adv', 'name': 'Dilnoza Rahimova', 'status': 'joined', 'role': 'participant'},
  ],
});

lk.DataReceivedEvent _data(Map<String, Object?> m, {required String from}) =>
    lk.DataReceivedEvent(participant: FakeRemoteParticipant(from, ''), data: utf8.encode(jsonEncode(m)), topic: null);

/// Yuborilgan paket jurnalda: `data:rec:on`, `data:role`, `data:th.recconsent`…
String _shape(List<int> data) {
  final m = jsonDecode(utf8.decode(data)) as Map<String, dynamic>;
  final t = m['t'];
  return t == 'rec' ? 'data:rec:${m['on'] == true ? 'on' : 'off'}' : 'data:$t';
}

class _Rig {
  _Rig({this.lawyer = true});

  final bool lawyer;
  final log = <String>[];
  late final media = FakeCallMedia(log: log);
  late final repo = FakeCallsRepository(log: log, onCall: (_, _) async => info);
  final socket = FakeUserSocket();
  final device = FakeDeviceChannel();
  final rooms = FakeRoomSockets();
  late final api = FakeRecordingApi(RecLog());
  final store = FakeRecordingsStore();
  final clock = _Clock();
  late final recorder = _SpyRecorder(log);
  CallInfo info = _info();
  late final ProviderContainer container;
  ProviderSubscription<CallViewState>? _sub;

  final session = const CallSession(
    sessionId: 'call-1',
    url: 'wss://lk.example/livekit',
    token: 'lk-token',
    room: 'lk-room',
    callType: 'audio',
    title: 'Aziz Karimov',
    roomId: 'room-1',
  );

  Future<void> start(WidgetTester tester, {void Function(FakeLkRoom room)? onRoom}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    media.onRoom = (room) {
      room.local.identity = lawyer ? 'u-adv' : 'u-client';
      room.local.onPublish = (data) => log.add(_shape(data));
      onRoom?.call(room);
    };
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(lawyer ? _Lawyer.new : SignedInClient.new),
        userSocketProvider.overrideWithValue(socket),
        callsRepositoryProvider.overrideWithValue(repo),
        callMediaProvider.overrideWithValue(media),
        callDeviceProvider.overrideWithValue(device.device),
        callRoomSocketsProvider.overrideWithValue(rooms),
        prefsProvider.overrideWithValue(prefs),
        recordingApiProvider.overrideWithValue(api),
        recordingsStoreProvider.overrideWithValue(store),
        pcmSinkFactoryProvider.overrideWithValue((_) async {
          log.add('file.open');
          return _Sink(log);
        }),
        recorderClockProvider.overrideWithValue(clock),
        meetingRecorderProvider.overrideWith(() => recorder),
      ],
    );
    _sub = container.listen(callControllerProvider(session), (_, _) {});
    await settle(tester);
  }

  CallController get ctrl => container.read(callControllerProvider(session).notifier);
  CallViewState get state => container.read(callControllerProvider(session));
  CallRecState get rec => state.rec;
  FakeLkRoom get room => media.room;
  FakeSignalSocket get signal => repo.sockets.single;

  /// Advokat yozishni boshlaydi; mijoz 3 s ichida "oldim" demaydi — veb-saytdagi
  /// mijoz: rozilik so'ralmaydi, yozuv boshlanadi (egasi qarori).
  Future<void> recordWebClient(WidgetTester tester) async {
    room.join('u-client', name: 'Aziz Karimov');
    await settle(tester);
    unawaited(ctrl.recIntents.start());
    await settle(tester);
    expect(rec.mine, isA<RecConsenting>());
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(rec.isRecording, isTrue, reason: 'the web client only sees the indicator');
  }

  /// Yozuvga 2 s ovoz (jimlik ham) yoziladi — saqlanadigan uzunlik.
  Future<void> recordFor(WidgetTester tester, Duration d) async {
    clock.elapsed += d;
    await tester.pump(const Duration(milliseconds: 250));
  }

  Future<void> closeScreen(WidgetTester tester) async {
    _sub?.close();
    _sub = null;
    await settle(tester);
  }

  Future<void> dispose(WidgetTester tester) async {
    _sub?.close();
    container.dispose();
    await settle(tester);
    device.dispose();
  }
}

/// Microtask'lar va nol kechikishli taymerlar (zanjirli `await` lar ham).
Future<void> settle(WidgetTester tester, {int rounds = 12}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump(Duration.zero);
  }
}

void main() {
  testWidgets('set up before LiveKit connects: a "rec on" sent while joining is caught; '
      'once connected the lawyer announces the role', (tester) async {
    final rig = _Rig();
    final gate = Completer<void>();
    await rig.start(tester, onRoom: (room) => room.connectGate = gate);
    expect(rig.state.phase, CallPhase.connecting);
    rig.room.emit(_data({'t': 'rec', 'on': true, 'at': 1}, from: 'u-client'));
    await settle(tester);
    expect(rig.rec.recBy.keys, ['u-client'], reason: 'the recording object exists before the join');
    expect(rig.rec.notice?.kind, RecNoticeKind.newcomer);
    expect(rig.log.where((e) => e.startsWith('data:')), isEmpty, reason: 'nothing is sent before the join');

    gate.complete();
    await settle(tester);
    expect(rig.log.where((e) => e.startsWith('data:')), ['data:role']);
    expect(rig.rec.canStart, isTrue);
    await rig.dispose(tester);
  });

  testWidgets('hang-up: the recording is saved first, then "rec off" goes out, then the room disconnects', (
    tester,
  ) async {
    final rig = _Rig();
    await rig.start(tester);
    await rig.recordWebClient(tester);
    expect(rig.rec.notice?.kind, RecNoticeKind.webClient);
    expect(rig.log, contains('data:th.recconsent'));
    // Avval rozilik so'rovi, keyin hammaga "rec on", faqat shundan keyin fayl.
    expect(rig.log.indexOf('data:th.recconsent'), lessThan(rig.log.indexOf('data:rec:on')));
    expect(rig.log.indexOf('data:rec:on'), lessThan(rig.log.indexOf('file.open')));
    expect(rig.api.calls, contains('start room-1/call-1'));
    await rig.recordFor(tester, const Duration(seconds: 2));

    rig.log.clear();
    unawaited(rig.ctrl.hangUp());
    await settle(tester, rounds: 30);
    final order = [
      for (final e in rig.log)
        if (const {'recorder.stop', 'file.close', 'data:rec:off', 'disconnect'}.contains(e)) e,
    ];
    expect(order, ['recorder.stop', 'file.close', 'data:rec:off', 'disconnect']);
    expect(rig.store.finalized, hasLength(1), reason: 'saved');
    expect(rig.rec.done?.recording.id, rig.store.finalized.single.id, reason: 'the "saved" card has it');
    expect(rig.state.phase, CallPhase.ended);
    await rig.dispose(tester);
  });

  testWidgets('the other side ends the call: the recording is still saved before the room goes', (tester) async {
    final rig = _Rig();
    await rig.start(tester);
    await rig.recordWebClient(tester);
    await rig.recordFor(tester, const Duration(seconds: 2));
    rig.log.clear();
    rig.signal.frame('call.ended');
    await settle(tester, rounds: 30);
    expect(rig.state.endReason, CallEndReason.remoteEnded);
    expect(rig.log.indexOf('recorder.stop'), lessThan(rig.log.indexOf('disconnect')));
    expect(rig.store.finalized, hasLength(1));
    await rig.dispose(tester);
  });

  testWidgets('recording events from the server: the signal frames and /ws/users/me reach the recording', (
    tester,
  ) async {
    final rig = _Rig();
    await rig.start(tester);
    rig.room.join('u-client', name: 'Aziz Karimov');
    await settle(tester);

    // Signal socketi (mazmuni bilan): mijoz ruxsat so'radi.
    rig.signal.framePayload('call.recording_requested', {'recording_requested_by_user_id': 'u-client'});
    await settle(tester);
    final ask = rig.rec.prompts.single;
    expect(ask, isA<ApproverAsk>());
    expect(ask.name, 'Aziz Karimov');
    await rig.ctrl.recIntents.answerApprover('u-client', false);
    await settle(tester);
    expect(rig.rec.prompts, isEmpty);
    expect(rig.log, contains('data:recans'));
    expect(rig.api.calls, contains('permission room-1/call-1 false'));

    // `/ws/users/me`: mijoz yozishni boshladi (web'dan).
    rig.socket.emit({
      'event': 'call.recording_started',
      'room_id': 'room-1',
      'call_id': 'call-1',
      'recording_started_by_user_id': 'u-client',
    });
    await settle(tester);
    expect(rig.rec.recBy, {'u-client': 'Aziz Karimov'});
    // Boshqa qo'ng'iroqniki — e'tiborsiz.
    rig.socket.emit({
      'event': 'call.recording_requested',
      'room_id': 'room-1',
      'call_id': 'call-9',
      'recording_requested_by_user_id': 'u-client',
    });
    await settle(tester);
    expect(rig.rec.prompts, isEmpty);
    await rig.dispose(tester);
  });

  testWidgets('a late joiner sees a web recording from GET call; the data channel wins over it', (tester) async {
    final rig = _Rig(lawyer: false)..info = _info(recordingBy: 'u-adv');
    await rig.start(tester);
    expect(rig.rec.recBy, isEmpty, reason: 'the lawyer is not in the LiveKit room yet');
    rig.room.join('u-adv', name: 'Dilnoza Rahimova');
    await settle(tester);
    rig.signal.frame('call.participant_updated');
    await settle(tester);
    expect(rig.rec.recBy, {'u-adv': 'Dilnoza Rahimova'});
    expect(rig.rec.notice?.kind, RecNoticeKind.newcomer);

    // To'xtatdi (kanalda) — server yozuvi qolgan bo'lsa ham belgi qaytmaydi.
    rig.room.emit(_data({'t': 'rec', 'on': false, 'at': 2}, from: 'u-adv'));
    await settle(tester);
    expect(rig.rec.recBy, isEmpty);
    rig.signal.frame('call.participant_updated');
    await settle(tester);
    expect(rig.rec.recBy, isEmpty);
    await rig.dispose(tester);
  });

  testWidgets('a paused meeting starts no recording; resuming allows it again', (tester) async {
    final rig = _Rig()..info = _info(paused: true);
    await rig.start(tester);
    expect(rig.state.paused, isTrue);
    expect(rig.rec.canStart, isFalse);
    await rig.ctrl.recIntents.start();
    await settle(tester);
    expect(rig.rec.isIdle, isTrue);
    rig.info = _info();
    rig.signal.frame('call.resumed');
    await settle(tester);
    expect(rig.state.paused, isFalse);
    expect(rig.rec.canStart, isTrue);
    await rig.dispose(tester);
  });

  testWidgets('the connection drops: the recording is saved at once, "try again" gets a new one', (tester) async {
    final rig = _Rig();
    await rig.start(tester);
    await rig.recordWebClient(tester);
    await rig.recordFor(tester, const Duration(seconds: 2));
    rig.log.clear();
    rig.room.drop();
    await settle(tester, rounds: 30);
    expect(rig.log, contains('recorder.stop'));
    expect(rig.store.finalized, hasLength(1));
    expect(rig.state.phase, CallPhase.failed);
    expect(rig.state.dropped, isTrue);
    expect(rig.rec.done, isNotNull, reason: 'the saved card stays on the "connection lost" screen');

    unawaited(rig.ctrl.retry());
    await settleCall(tester);
    await settle(tester);
    expect(rig.media.rooms, hasLength(2));
    expect(rig.rec.isIdle, isTrue);
    expect(rig.rec.canStart, isTrue, reason: 'a fresh recording for the new room');
    await rig.dispose(tester);
  });

  testWidgets('mute/unmute and reconnects re-read the audio sources while recording; the lawyer re-announces', (
    tester,
  ) async {
    final rig = _Rig();
    await rig.start(tester);
    await rig.recordWebClient(tester);
    final before = rig.recorder.sourceUpdates;
    await rig.ctrl.toggleMic();
    rig.room.notifyListeners();
    await settle(tester);
    expect(rig.recorder.sourceUpdates, greaterThan(before), reason: 'mute: the microphone tap is dropped at once');
    final afterMute = rig.recorder.sourceUpdates;
    rig.log.clear();
    rig.room.reconnected();
    await settle(tester);
    expect(rig.recorder.sourceUpdates, greaterThan(afterMute));
    expect(rig.log, contains('data:role'));
    await rig.recordFor(tester, const Duration(seconds: 2));
    unawaited(rig.ctrl.hangUp());
    await settle(tester, rounds: 30);
    await rig.dispose(tester);
  });

  testWidgets('the screen goes away without hanging up: the keep-alive recorder still saves the file', (tester) async {
    final rig = _Rig();
    await rig.start(tester);
    await rig.recordWebClient(tester);
    await rig.recordFor(tester, const Duration(seconds: 2));
    rig.log.clear();
    await rig.closeScreen(tester);
    await settle(tester, rounds: 30);
    expect(rig.log, contains('recorder.stop'));
    expect(rig.store.finalized, hasLength(1));
    await rig.dispose(tester);
  });
}
