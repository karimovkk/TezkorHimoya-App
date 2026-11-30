import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/pcm_tap.dart';
import 'package:tezkor_himoya_app/core/recording/recorder_clock.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/recording/wav_writer.dart';

/// Soxta soat: [FakeAsync] vaqti bo'yicha.
class FakeRecorderClock implements RecorderClock {
  FakeRecorderClock(this.fa, {DateTime? start}) : _start = start ?? DateTime.utc(2026, 11, 21, 5);

  final FakeAsync fa;
  final DateTime _start;

  @override
  DateTime now() => _start.add(fa.elapsed);

  @override
  Duration Function() startWatch() {
    final at = fa.elapsed;
    return () => fa.elapsed - at;
  }
}

/// Xotirada ishlaydigan soxta ombor (diskka tegmaydi).
class FakeRecordingsStore extends RecordingsStore {
  FakeRecordingsStore() : super(root: () async => Directory.systemTemp);

  final created = <RecordingDraft>[];
  final finalized = <MeetingRecording>[];
  final discarded = <String>[];
  final deleted = <String>[];
  bool failCreate = false;
  bool failDelete = false;

  @override
  Future<RecordingDraft> create({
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
    if (failCreate) throw const FileSystemException('fake');
    final id = '20261121-050000-${created.length.toRadixString(16).padLeft(4, '0')}';
    final d = RecordingDraft(
      userId: userId,
      recording: MeetingRecording(
        id: id,
        fileName: '$id.wav',
        createdAt: DateTime.utc(2026, 11, 21, 5),
        title: title,
        status: RecordingStatus.recording,
        roomId: roomId,
        callId: callId,
        consentBy: consentBy,
        notified: notified,
        consentIds: consentIds,
        notifiedIds: notifiedIds,
        role: role,
      ),
      audio: File('/fake/$id.wav'),
      sidecar: File('/fake/$id.json'),
    );
    created.add(d);
    return d;
  }

  @override
  Future<MeetingRecording> finalize(
    RecordingDraft draft, {
    required int dataBytes,
    List<String>? consentBy,
    List<String>? notified,
    List<String>? consentIds,
    List<String>? notifiedIds,
  }) async {
    final rec = draft.recording.copyWith(
      status: RecordingStatus.ready,
      durationMs: dataBytes ~/ 32,
      sizeBytes: 44 + dataBytes,
      consentBy: consentBy,
      notified: notified,
      consentIds: consentIds,
      notifiedIds: notifiedIds,
    );
    finalized.add(rec);
    return rec;
  }

  @override
  Future<void> discard(RecordingDraft draft) async => discarded.add(draft.id);

  @override
  Future<void> delete(String userId, String id) async {
    if (failDelete) throw const FileSystemException('fake');
    deleted.add(id);
  }
}

/// Soxta yozuvchi: baytlarni sanaydi; [failAfter] dan keyin xato.
class FakeSink implements PcmSink {
  FakeSink({this.failAfter, this.failure = WavWriteFailure.diskFull});

  final int? failAfter;
  final WavWriteFailure failure;
  int bytes = 0;
  bool closed = false;
  final samples = <int>[];
  WavWriteException? _error;

  @override
  WavWriteException? get error => _error;

  @override
  void add(Int16List pcm) {
    if (closed || _error != null) return;
    bytes += pcm.length * 2;
    samples.addAll(pcm);
    final limit = failAfter;
    if (limit != null && bytes >= limit) _error = WavWriteException(failure);
  }

  @override
  Future<int> close() async {
    closed = true;
    return bytes;
  }
}

/// Ulash/uzish tartibi yoziladigan umumiy jurnal.
class TapLog {
  final events = <String>[];
}

/// Soxta trek ([trackRef]) va uning manbalari.
class FakeTrack {
  FakeTrack(this.name);

  final String name;
}

/// Soxta tap: [FakeTapControl] orqali kadr yuboriladi; uzish kechiktiriladi.
class FakeTap implements PcmTap {
  FakeTap(this.label, this.log, {this.detachDelay = Duration.zero});

  final String label;
  final TapLog log;
  final Duration detachDelay;
  void Function(Int16List pcm)? sink;
  Future<void>? _detached;
  int detachCalls = 0;

  bool get attached => sink != null && _detached == null;

  @override
  void attach(void Function(Int16List pcm) onPcm) {
    log.events.add('attach:$label');
    sink = onPcm;
  }

  @override
  Future<void> detach() => _detached ??= _run();

  Future<void> _run() async {
    detachCalls++;
    log.events.add('detach-start:$label');
    if (detachDelay > Duration.zero) await Future<void>.delayed(detachDelay);
    log.events.add('detach-done:$label');
  }

  /// Trekdan kadr keldi (uzilgan bo'lsa ham — yozuvchi uni tashlashi kerak).
  void emit(Int16List pcm) => sink?.call(pcm);
}

/// Bir nechta tap yaratadigan manba yasovchi.
class FakeSources {
  FakeSources(this.log, {this.detachDelay = Duration.zero});

  final TapLog log;
  final Duration detachDelay;
  final taps = <FakeTap>[];

  PcmSource source(String key, FakeTrack track, String mediaId, {bool local = false}) => PcmSource(
    key: key,
    local: local,
    trackRef: track,
    mediaId: mediaId,
    createTap: () {
      final t = FakeTap('$key/${track.name}/$mediaId', log, detachDelay: detachDelay);
      taps.add(t);
      return t;
    },
  );

  FakeTap last(String key) => taps.lastWhere((t) => t.label.startsWith('$key/'));
}

Int16List pcmOf(int value, int n) => Int16List(n)..fillRange(0, n, value);

/// Har 10 ms da kadr yuboradigan "trek" (soxta vaqtda).
class Feeder {
  Feeder(this.tap, {this.value = 100});

  FakeTap tap;
  final int value;
  Timer? _t;

  void start() => _t = Timer.periodic(const Duration(milliseconds: 10), (_) => tap.emit(pcmOf(value, 160)));

  void stop() => _t?.cancel();
}
