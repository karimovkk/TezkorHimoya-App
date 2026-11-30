import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/pcm_tap.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/features/calls/data/recording_api.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_recording.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_message.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_room.dart';

/// Hamma tomonning amallari bitta jurnalda (tartibni tekshirish uchun).
class RecLog {
  final events = <String>[];

  int indexOf(String e) => events.indexOf(e);
}

class FakeRecRoom implements RecRoom {
  FakeRecRoom(this.log, {this.myIdentity = 'me'});

  final RecLog log;

  @override
  final String myIdentity;

  @override
  bool connected = true;

  @override
  List<RecPeer> peers = [];

  final published = <({RecMessage message, List<String>? to})>[];

  /// true — yuborish xato beradi.
  bool Function(RecMessage m) failWhen = (_) => false;

  Map<String, PcmSource> sources = const {};

  /// "rec on" (`on: true`) shuncha kechikib yuboriladi — boshlanish paytidagi
  /// oynani sinash uchun.
  Duration onDelay = Duration.zero;

  @override
  Future<void> publish(RecMessage message, {List<String>? to}) async {
    log.events.add('publish:${jsonEncode(_shape(message))}${to == null ? '' : '->${to.join(',')}'}');
    if (failWhen(message)) throw StateError('publish failed');
    if (message is RecOn && message.on && onDelay > Duration.zero) await Future<void>.delayed(onDelay);
    published.add((message: message, to: to));
  }

  /// Jurnal uchun `at` siz ko'rinish.
  static Map<String, Object?> _shape(RecMessage m) => Map.of(m.toJson())..remove('at');

  @override
  Map<String, PcmSource> audioSources() => sources;

  List<T> sent<T extends RecMessage>() => [
    for (final p in published)
      if (p.message is T) p.message as T,
  ];

  void clearSent() => published.clear();
}

/// Soxta yozuvchi.
class FakeRecorder implements MeetingRecorder {
  FakeRecorder(this.log);

  final RecLog log;
  final _events = StreamController<RecorderEvent>.broadcast(sync: true);
  String? _active;
  int _n = 0;
  bool failStart = false;
  bool shortStop = false;
  Duration stopDelay = Duration.zero;
  final setSourcesCalls = <Map<String, PcmSource>>[];
  List<String> consentBy = const [];
  List<String> notified = const [];
  List<String> consentIds = const [];
  List<String> notifiedIds = const [];
  final discarded = <String>[];

  /// Saqlangandan keyin o'chirilganlar ([deleteSaved]).
  final deleted = <String>[];
  bool deleteFails = false;
  bool stopCalled = false;
  Future<MeetingRecording?>? _stopping;
  bool _discardRequested = false;

  @override
  bool get isRecording => _active != null;

  @override
  String? get activeId => _active;

  @override
  Stream<RecorderEvent> get events => _events.stream;

  @override
  Future<void> get idle async {}

  @override
  Future<RecordingDraft> start({
    required String userId,
    String title = '',
    String? roomId,
    String? callId,
    RecorderRole role = RecorderRole.seller,
    List<String> consentBy = const [],
    List<String> notified = const [],
    List<String> consentIds = const [],
    List<String> notifiedIds = const [],
  }) async {
    log.events.add('recorder.start');
    if (failStart) throw const RecorderStartException(RecorderStartFailure.io);
    final id = 'rec-${_n++}';
    _active = id;
    this.consentBy = consentBy;
    this.notified = notified;
    this.consentIds = consentIds;
    this.notifiedIds = notifiedIds;
    return RecordingDraft(
      userId: userId,
      recording: MeetingRecording(
        id: id,
        fileName: '$id.wav',
        createdAt: DateTime.utc(2026, 11, 21),
        title: title,
        role: role,
        consentBy: consentBy,
        notified: notified,
        status: RecordingStatus.recording,
      ),
      audio: File('/fake/$id.wav'),
      sidecar: File('/fake/$id.json'),
    );
  }

  @override
  void setSources(Map<String, PcmSource> sources) => setSourcesCalls.add(sources);

  @override
  void updateConsent({
    List<String>? consentBy,
    List<String>? notified,
    List<String>? consentIds,
    List<String>? notifiedIds,
  }) {
    if (_active == null) return;
    if (consentBy != null) this.consentBy = consentBy;
    if (notified != null) this.notified = notified;
    if (consentIds != null) this.consentIds = consentIds;
    if (notifiedIds != null) this.notifiedIds = notifiedIds;
  }

  /// Haqiqiy yozuvchidek: ketayotgan to'xtatish `discard: true` bilan
  /// o'chirishga aylanadi (bitta natija).
  @override
  Future<MeetingRecording?> stop({bool discard = false}) {
    stopCalled = true;
    log.events.add(discard ? 'recorder.discard' : 'recorder.stop');
    if (discard) _discardRequested = true;
    if (_active == null && _stopping == null) return Future.value(null);
    return _stopping ??= _finish().whenComplete(() {
      _stopping = null;
      _discardRequested = false;
    });
  }

  @override
  Future<bool> deleteSaved(String userId, String id) async {
    log.events.add('recorder.delete:$id');
    if (deleteFails) return false;
    deleted.add(id);
    return true;
  }

  Future<MeetingRecording?> _finish() async {
    if (stopDelay > Duration.zero) await Future<void>.delayed(stopDelay);
    final id = _active;
    _active = null;
    if (id == null) return null;
    if (_discardRequested) {
      discarded.add(id);
      return null;
    }
    if (shortStop) return null;
    return MeetingRecording(
      id: id,
      fileName: '$id.wav',
      createdAt: DateTime.utc(2026, 11, 21),
      durationMs: 61000,
      sizeBytes: 1952044,
      consentBy: consentBy,
      notified: notified,
    );
  }

  /// Yozuvchi o'zi to'xtadi (4 soat, xotira, ovozsiz, xato).
  void autoStop(RecorderEvent Function(String id) make) {
    final id = _active;
    if (id == null) return;
    _active = null;
    _events.add(make(id));
  }
}

class FakeRecordingApi implements RecordingApi {
  FakeRecordingApi(this.log);

  final RecLog log;
  bool ok = true;
  final calls = <String>[];

  /// `recording/start` javoblari navbat bilan (bo'sh — [ok] bo'yicha).
  final starts = <RecStartResult>[];

  /// Berilsa — `recording/start` javobi shu tugaguncha kutadi (sekin tarmoq).
  Completer<void>? startGate;

  @override
  Future<bool> request(String roomId, String callId, {String mode = RecordingApi.localMode}) async {
    calls.add('request $roomId/$callId $mode');
    log.events.add('api.request');
    return ok;
  }

  @override
  Future<bool> permission(String roomId, String callId, {required bool allowed, String reason = ''}) async {
    calls.add('permission $roomId/$callId $allowed');
    return ok;
  }

  @override
  Future<bool> consent(
    String roomId,
    String callId, {
    required bool allowed,
    String mode = RecordingApi.localMode,
  }) async {
    calls.add('consent $roomId/$callId $allowed');
    log.events.add('api.consent');
    return ok;
  }

  @override
  Future<RecStartResult> start(String roomId, String callId) async {
    calls.add('start $roomId/$callId');
    log.events.add('api.start');
    final gate = startGate;
    if (gate != null) await gate.future;
    if (starts.isNotEmpty) return starts.removeAt(0);
    return ok ? const RecStartOk() : const RecStartFailed();
  }

  @override
  Future<bool> stop(String roomId, String callId) async {
    calls.add('stop $roomId/$callId');
    log.events.add('api.stop');
    return ok;
  }
}

class FakeRecClock implements RecClock {
  FakeRecClock(this.fa);

  final FakeAsync fa;

  @override
  DateTime now() => DateTime.utc(2026, 11, 21, 5).add(fa.elapsed);
}

/// Bitta qo'ng'iroq tomoni: xona, yozuvchi, api va yozib olish.
class RecSide {
  RecSide(this.fa, {bool seller = true, String id = 'me', String name = 'Men', String roomId = 'r1'}) {
    room = FakeRecRoom(log, myIdentity: id);
    recorder = FakeRecorder(log);
    api = FakeRecordingApi(log);
    rec = CallRecording(
      room: room,
      api: api,
      recorder: recorder,
      me: RecMe(userId: id, isSeller: seller, name: name),
      call: RecCall(roomId: roomId, callId: 'c1', title: 'Ish'),
      onChange: states.add,
      clock: FakeRecClock(fa),
      haptic: haptics.add,
    );
  }

  final FakeAsync fa;
  final log = RecLog();
  late final FakeRecRoom room;
  late final FakeRecorder recorder;
  late final FakeRecordingApi api;
  late final CallRecording rec;
  final states = <CallRecState>[];
  final haptics = <RecHaptic>[];

  CallRecState get state => rec.state;

  /// Oxirgi xabar turi.
  RecNoticeKind? get notice => rec.state.notice?.kind;

  /// [from] dan kelgan xabar.
  void receive(String from, RecMessage m) => rec.onData(from, m.encode());

  void settle() => fa.flushMicrotasks();
}

const sellerMeta = '{"role":"advokat"}';
const clientMeta = '{"role":"client"}';
