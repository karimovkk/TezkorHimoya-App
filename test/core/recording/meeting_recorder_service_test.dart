import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recorder_service.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/recorder_clock.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/recording/wav_writer.dart';

import 'recorder_fakes.dart';

class _Rig {
  _Rig(this.fa, {FakeSink? sink, Duration detachDelay = Duration.zero})
    : sink = sink ?? FakeSink(),
      sources = FakeSources(TapLog(), detachDelay: detachDelay) {
    container = ProviderContainer(
      overrides: [
        recordingsStoreProvider.overrideWithValue(store),
        recorderClockProvider.overrideWithValue(FakeRecorderClock(fa)),
        pcmSinkFactoryProvider.overrideWithValue((_) async => this.sink),
      ],
    );
    recorder = container.read(meetingRecorderProvider.notifier);
    sub = recorder.events.listen(events.add);
  }

  final FakeAsync fa;
  final store = FakeRecordingsStore();
  final FakeSink sink;
  final FakeSources sources;
  late final ProviderContainer container;
  late final MeetingRecorderService recorder;
  late final StreamSubscription<RecorderEvent> sub;
  final events = <RecorderEvent>[];

  RecorderStatus get status => container.read(meetingRecorderProvider);

  void start() {
    recorder.start(userId: 'u1', title: 'Ish', roomId: 'r', callId: 'c', consentBy: const ['Aziz']);
    fa.flushMicrotasks();
  }

  void dispose() {
    sub.cancel();
    container.dispose();
  }
}

void main() {
  test('duration equals the wall clock; the mic is mixed in; saved event', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.start();
      expect(r.status, isA<RecorderActive>());
      final mic = FakeTrack('mic');
      r.recorder.setSources({'local': r.sources.source('local', mic, 'm1', local: true)});
      fa.flushMicrotasks();
      final feed = Feeder(r.sources.last('local'), value: 123)..start();
      fa.elapse(const Duration(seconds: 5));
      MeetingRecording? saved;
      r.recorder.stop().then((v) => saved = v);
      feed.stop();
      fa.flushMicrotasks();
      expect(saved, isNotNull);
      expect(saved!.durationMs, 5000);
      expect(r.sink.bytes, 5000 * 32);
      expect(r.sink.samples.where((v) => v == 123).length, greaterThan(4 * 16000));
      expect(r.store.finalized.single.consentBy, ['Aziz']);
      expect(r.events.single, isA<RecorderSaved>());
      expect(r.status, isA<RecorderIdle>());
      expect(r.sources.last('local').detachCalls, 1);
      r.dispose();
    });
  });

  test('mute gate: frames after the mic source disappears are dropped at once', () {
    fakeAsync((fa) {
      final r = _Rig(fa, detachDelay: const Duration(milliseconds: 300));
      r.start();
      final mic = FakeTrack('mic');
      r.recorder.setSources({'local': r.sources.source('local', mic, 'm1', local: true)});
      fa.flushMicrotasks();
      final tap = r.sources.last('local');
      final feed = Feeder(tap)..start();
      fa.elapse(const Duration(seconds: 2));
      feed.stop();
      // Mic off: the source vanishes; the platform still delivers a few frames
      // while the (slow) cancel runs — none of them may reach the file.
      r.recorder.setSources(const {});
      tap.emit(pcmOf(555, 160));
      fa.elapse(const Duration(milliseconds: 100));
      tap.emit(pcmOf(555, 160));
      fa.elapse(const Duration(seconds: 2));
      r.recorder.stop();
      fa.flushMicrotasks();
      fa.elapse(const Duration(seconds: 1));
      expect(r.sink.samples.contains(555), isFalse);
      expect(r.sink.samples.where((v) => v == 100).length, greaterThan(16000));
      r.dispose();
    });
  });

  test('unmute on the same track object: the old cancel is awaited BEFORE the new attach', () {
    fakeAsync((fa) {
      final r = _Rig(fa, detachDelay: const Duration(milliseconds: 250));
      r.start();
      final mic = FakeTrack('mic');
      r.recorder.setSources({'local': r.sources.source('local', mic, 'm1', local: true)});
      fa.flushMicrotasks();
      // LiveKit: unmute → same LocalAudioTrack, NEW MediaStreamTrack id.
      r.recorder.setSources({'local': r.sources.source('local', mic, 'm2', local: true)});
      fa.elapse(const Duration(milliseconds: 100));
      expect(r.sources.log.events, isNot(contains('attach:local/mic/m2')), reason: 'not before the old cancel ends');
      fa.elapse(const Duration(milliseconds: 300));
      final log = r.sources.log.events;
      final done = log.indexOf('detach-done:local/mic/m1');
      final attach = log.indexOf('attach:local/mic/m2');
      expect(done, greaterThanOrEqualTo(0));
      expect(attach, greaterThan(done));
      // The same source again → no re-attach.
      r.recorder.setSources({'local': r.sources.source('local', mic, 'm2', local: true)});
      fa.elapse(const Duration(milliseconds: 300));
      expect(log.where((e) => e.startsWith('attach:')).length, 2);
      r.recorder.stop();
      fa.elapse(const Duration(seconds: 1));
      r.dispose();
    });
  });

  test('a removed remote source is detached and its buffer flushed; a new one attached', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.start();
      final a = FakeTrack('a');
      final b = FakeTrack('b');
      r.recorder.setSources({'r:a:1': r.sources.source('r:a:1', a, 'x')});
      fa.flushMicrotasks();
      final feedA = Feeder(r.sources.last('r:a:1'), value: 11)..start();
      fa.elapse(const Duration(seconds: 1));
      feedA.stop();
      r.recorder.setSources({'r:b:1': r.sources.source('r:b:1', b, 'y')});
      fa.flushMicrotasks();
      expect(r.sources.last('r:a:1').detachCalls, 1);
      final feedB = Feeder(r.sources.last('r:b:1'), value: 22)..start();
      fa.elapse(const Duration(seconds: 1));
      feedB.stop();
      r.recorder.stop();
      fa.flushMicrotasks();
      // Everything A sent (1 s) is in the file.
      expect(r.sink.samples.where((v) => v == 11).length, 16000);
      expect(r.sink.samples.where((v) => v == 22).length, greaterThan(8000));
      r.dispose();
    });
  });

  test('under 1 s: not saved (tooShort), files discarded', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.start();
      fa.elapse(const Duration(milliseconds: 600));
      MeetingRecording? saved;
      var done = false;
      r.recorder.stop().then((v) {
        saved = v;
        done = true;
      });
      fa.flushMicrotasks();
      expect(done, isTrue);
      expect(saved, isNull);
      expect(r.store.discarded, hasLength(1));
      expect(r.events.single, isA<RecorderTooShort>());
      r.dispose();
    });
  });

  test('no frame from any source in the first 6 s → stopped and discarded (noAudio)', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.start();
      fa.elapse(const Duration(milliseconds: 5900));
      expect(r.events, isEmpty);
      fa.elapse(const Duration(milliseconds: 300));
      expect(r.events.single, isA<RecorderNoAudio>());
      expect(r.store.discarded, hasLength(1));
      expect(r.status, isA<RecorderIdle>());
      r.dispose();
    });
  });

  test('noAudio only looks at the first 6 s: later silence is recorded', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.start();
      final mic = FakeTrack('mic');
      r.recorder.setSources({'local': r.sources.source('local', mic, 'm1', local: true)});
      fa.elapse(const Duration(seconds: 5));
      r.sources.last('local').emit(pcmOf(1, 160));
      fa.elapse(const Duration(seconds: 30));
      expect(r.events, isEmpty);
      r.recorder.stop();
      fa.flushMicrotasks();
      expect(r.store.finalized.single.durationMs, 35000);
      r.dispose();
    });
  });

  test('disk full: stops by itself and keeps what was written', () {
    fakeAsync((fa) {
      final r = _Rig(fa, sink: FakeSink(failAfter: 3 * 32000));
      r.start();
      final mic = FakeTrack('mic');
      r.recorder.setSources({'local': r.sources.source('local', mic, 'm1', local: true)});
      fa.flushMicrotasks();
      final feed = Feeder(r.sources.last('local'))..start();
      fa.elapse(const Duration(seconds: 5));
      feed.stop();
      final e = r.events.single;
      expect(e, isA<RecorderDiskFull>());
      expect((e as RecorderDiskFull).recording, isNotNull);
      expect(r.store.finalized, hasLength(1));
      expect(r.status, isA<RecorderIdle>());
      expect(r.sources.last('local').detachCalls, 1);
      r.dispose();
    });
  });

  test('a write error other than disk full stops as failed', () {
    fakeAsync((fa) {
      final r = _Rig(
        fa,
        sink: FakeSink(failAfter: 2 * 32000, failure: WavWriteFailure.io),
      );
      r.start();
      r.recorder.setSources({'local': r.sources.source('local', FakeTrack('mic'), 'm1', local: true)});
      fa.flushMicrotasks();
      final feed = Feeder(r.sources.last('local'))..start();
      fa.elapse(const Duration(seconds: 4));
      feed.stop();
      expect(r.events.single, isA<RecorderFailed>());
      r.dispose();
    });
  });

  test('the 4 h limit stops and saves', () {
    fakeAsync((fa) {
      final r = _Rig(fa, sink: _CountingSink());
      r.start();
      r.recorder.setSources({'local': r.sources.source('local', FakeTrack('mic'), 'm1', local: true)});
      fa.flushMicrotasks();
      r.sources.last('local').emit(pcmOf(1, 160));
      fa.elapse(const Duration(hours: 4, seconds: 1));
      final e = r.events.single;
      expect(e, isA<RecorderLimit>());
      expect((e as RecorderLimit).recording!.durationMs, inInclusiveRange(4 * 3600 * 1000, 4 * 3600 * 1000 + 100));
      r.dispose();
    });
  });

  test('one recording at a time: a second start is busy; a failed create is io', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.start();
      Object? error;
      r.recorder.start(userId: 'u1').catchError((Object e) {
        error = e;
        return r.store.created.first;
      });
      fa.flushMicrotasks();
      expect(error, isA<RecorderStartException>().having((e) => e.kind, 'kind', RecorderStartFailure.busy));
      r.recorder.stop();
      fa.flushMicrotasks();
      r.store.failCreate = true;
      error = null;
      r.recorder.start(userId: 'u1').catchError((Object e) {
        error = e;
        return r.store.created.first;
      });
      fa.flushMicrotasks();
      expect(error, isA<RecorderStartException>().having((e) => e.kind, 'kind', RecorderStartFailure.io));
      expect(r.recorder.isRecording, isFalse);
      r.dispose();
    });
  });

  test('stop twice → the same result; stop when idle → null; late consent is saved', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.start();
      r.recorder.setSources({'local': r.sources.source('local', FakeTrack('mic'), 'm1', local: true)});
      fa.flushMicrotasks();
      final feed = Feeder(r.sources.last('local'))..start();
      fa.elapse(const Duration(seconds: 3));
      feed.stop();
      r.recorder.updateConsent(consentBy: const ['Aziz', 'Malika'], notified: const ['Web']);
      final a = r.recorder.stop();
      final b = r.recorder.stop();
      expect(r.status, isA<RecorderFinishing>());
      MeetingRecording? ra;
      MeetingRecording? rb;
      a.then((v) => ra = v);
      b.then((v) => rb = v);
      fa.flushMicrotasks();
      expect(identical(ra, rb), isTrue);
      expect(ra!.consentBy, ['Aziz', 'Malika']);
      expect(ra!.notified, ['Web']);
      MeetingRecording? idle = ra;
      r.recorder.stop().then((v) => idle = v);
      fa.flushMicrotasks();
      expect(idle, isNull);
      expect(r.events, hasLength(1));
      r.dispose();
    });
  });

  test('stop(discard: true) deletes the file and says discarded', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.start();
      r.recorder.setSources({'local': r.sources.source('local', FakeTrack('mic'), 'm1', local: true)});
      fa.flushMicrotasks();
      final feed = Feeder(r.sources.last('local'))..start();
      fa.elapse(const Duration(seconds: 3));
      feed.stop();
      r.recorder.stop(discard: true);
      fa.flushMicrotasks();
      expect(r.store.finalized, isEmpty);
      expect(r.store.discarded, hasLength(1));
      expect(r.events.single, isA<RecorderDiscarded>());
      r.dispose();
    });
  });

  test('discard requested while a normal stop is in flight: nothing is kept', () {
    fakeAsync((fa) {
      final r = _Rig(fa, detachDelay: const Duration(milliseconds: 300));
      r.start();
      r.recorder.setSources({'local': r.sources.source('local', FakeTrack('mic'), 'm1', local: true)});
      fa.flushMicrotasks();
      final feed = Feeder(r.sources.last('local'))..start();
      fa.elapse(const Duration(seconds: 3));
      feed.stop();
      MeetingRecording? a = MeetingRecording(id: 'x', fileName: 'x.wav', createdAt: DateTime.utc(2026));
      MeetingRecording? b = a;
      r.recorder.stop().then((v) => a = v);
      fa.elapse(const Duration(milliseconds: 100));
      expect(r.status, isA<RecorderFinishing>());
      r.recorder.stop(discard: true).then((v) => b = v);
      fa.elapse(const Duration(seconds: 1));
      expect(a, isNull);
      expect(b, isNull);
      expect(r.store.finalized, isEmpty);
      expect(r.store.discarded, hasLength(1));
      expect(r.events.single, isA<RecorderDiscarded>());
      r.dispose();
    });
  });

  test('deleteSaved removes a saved recording and says discarded; the active one is refused', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.start();
      bool? active;
      r.recorder.deleteSaved('u1', r.recorder.activeId!).then((v) => active = v);
      fa.flushMicrotasks();
      expect(active, isFalse);
      r.recorder.stop();
      fa.flushMicrotasks();
      bool? ok;
      r.recorder.deleteSaved('u1', '20261121-050000-0000').then((v) => ok = v);
      fa.flushMicrotasks();
      expect(ok, isTrue);
      expect(r.store.deleted, ['20261121-050000-0000']);
      expect(r.events.last, isA<RecorderDiscarded>());
      r.store.failDelete = true;
      r.recorder.deleteSaved('u1', '20261121-050000-0001').then((v) => ok = v);
      fa.flushMicrotasks();
      expect(ok, isFalse);
      r.dispose();
    });
  });

  test('consent identities reach the saved side file (also late ones)', () {
    fakeAsync((fa) {
      final r = _Rig(fa);
      r.recorder.start(userId: 'u1', consentBy: const ['Aziz'], consentIds: const ['42'], notifiedIds: const ['7']);
      fa.flushMicrotasks();
      r.recorder.setSources({'local': r.sources.source('local', FakeTrack('mic'), 'm1', local: true)});
      fa.flushMicrotasks();
      final feed = Feeder(r.sources.last('local'))..start();
      fa.elapse(const Duration(seconds: 3));
      feed.stop();
      r.recorder.updateConsent(consentBy: const ['Aziz', 'Web'], consentIds: const ['42', '7'], notifiedIds: const []);
      r.recorder.stop();
      fa.flushMicrotasks();
      expect(r.store.finalized.single.consentIds, ['42', '7']);
      expect(r.store.finalized.single.notifiedIds, isEmpty);
      r.dispose();
    });
  });
}

/// Ko'p soatlik test uchun: namunalarni saqlamaydi.
class _CountingSink extends FakeSink {
  @override
  void add(pcm) {
    if (!closed) bytes += pcm.length * 2;
  }
}
