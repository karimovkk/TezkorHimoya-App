// Ovozli xabar yozuvchisi (soxta ko'prik bilan): ruxsat, yozish, pauza,
// 10 daqiqa chegarasi, juda qisqa yozuv, qo'ng'iroq, tizim to'xtatgani,
// tashlash va ekran yopilishi.
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_platform.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_recorder.dart';

import 'fake_voice_platform.dart';

void main() {
  late FakeVoicePlatform platform;
  late Directory root;
  late Directory dir;

  setUp(() {
    platform = FakeVoicePlatform();
    root = Directory.systemTemp.createTempSync('voice_rec_test');
    dir = Directory('${root.path}/voice_notes')..createSync();
  });
  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  ProviderContainer make({FakeActiveCall Function()? call}) {
    final c = ProviderContainer(
      overrides: [
        ...voiceOverrides(platform, call: call),
        voiceNoteDirProvider.overrideWithValue(() async => dir),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// Provayder tirik tursin (ekran kabi tinglaydi).
  ProviderSubscription<VoiceRecorderState> keep(ProviderContainer c) => c.listen(voiceRecorderProvider, (_, _) {});

  VoiceStartResult start(ProviderContainer c, FakeAsync async) {
    late VoiceStartResult r;
    c.read(voiceRecorderProvider.notifier).start().then((v) => r = v);
    async.flushMicrotasks();
    return r;
  }

  test('granted: records into voice_notes/voice-<ms>.m4a, the clock and the waveform follow the native meter', () {
    fakeAsync((async) {
      final c = make();
      keep(c);
      expect(start(c, async), VoiceStartResult.started);
      final s0 = c.read(voiceRecorderProvider);
      expect(s0.phase, VoiceRecPhase.recording);
      expect(platform.path, matches(RegExp(r'voice_notes/voice-\d+\.m4a$')));
      async.elapse(const Duration(seconds: 1));
      final s = c.read(voiceRecorderProvider);
      expect(s.elapsed, const Duration(seconds: 1));
      expect(s.levels, hasLength(10));
      expect(s.levels.every((v) => v == 0.6), isTrue);
    });
  });

  test('permission: asked once when undetermined; denied → no recording, the panel stays closed', () {
    fakeAsync((async) {
      platform
        ..permission = VoiceMicPermission.undetermined
        ..requestAnswer = VoiceMicPermission.denied;
      final c = make();
      keep(c);
      expect(start(c, async), VoiceStartResult.denied);
      expect(platform.count('requestMicPermission'), 1);
      expect(platform.count('startRecording'), 0);
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.idle);
      // Allaqachon rad etilgan — tizim oynasi qayta chiqmaydi.
      expect(start(c, async), VoiceStartResult.denied);
      expect(platform.count('requestMicPermission'), 1);
    });
  });

  test('native errors map to denied / inCall / failed', () {
    fakeAsync((async) {
      final c = make();
      keep(c);
      for (final (code, want) in [
        ('permission_denied', VoiceStartResult.denied),
        ('in_call', VoiceStartResult.inCall),
        ('failed', VoiceStartResult.failed),
      ]) {
        platform.startError = code;
        expect(start(c, async), want, reason: code);
        expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.idle);
      }
    });
  });

  test('not during a call: nothing is asked or opened', () {
    fakeAsync((async) {
      final c = make(call: () => FakeActiveCall(fakeCall()));
      keep(c);
      expect(start(c, async), VoiceStartResult.inCall);
      expect(platform.calls, isEmpty);
    });
  });

  test('a call that starts mid-recording stops it into review (what was said is kept)', () {
    fakeAsync((async) {
      final c = make();
      keep(c);
      start(c, async);
      async.elapse(const Duration(seconds: 2));
      (c.read(activeCallProvider.notifier) as FakeActiveCall).set(fakeCall());
      async.flushMicrotasks();
      final s = c.read(voiceRecorderProvider);
      expect(s.phase, VoiceRecPhase.review);
      expect(s.note?.duration, const Duration(seconds: 2));
      expect(platform.count('stopRecording'), 1);
    });
  });

  test('pause stops the meter (no timer while paused); resume carries on', () {
    fakeAsync((async) {
      final c = make();
      keep(c);
      start(c, async);
      async.elapse(const Duration(milliseconds: 500));
      final ctrl = c.read(voiceRecorderProvider.notifier);
      ctrl.pause();
      async.flushMicrotasks();
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.paused);
      final polls = platform.count('recordingStatus');
      async.elapse(const Duration(seconds: 3));
      expect(platform.count('recordingStatus'), polls, reason: 'no polling while paused');
      expect(async.periodicTimerCount, 0);
      ctrl.resume();
      async.flushMicrotasks();
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.recording);
      async.elapse(const Duration(milliseconds: 300));
      expect(c.read(voiceRecorderProvider).elapsed, const Duration(milliseconds: 800));
    });
  });

  test('the phone stopping the recorder (GSM call, Siri) leaves it paused', () {
    fakeAsync((async) {
      final c = make();
      keep(c);
      start(c, async);
      async.elapse(const Duration(milliseconds: 300));
      platform.systemRecording = false;
      async.elapse(const Duration(milliseconds: 200));
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.paused);
      expect(async.periodicTimerCount, 0);
    });
  });

  test('10 minutes: stops by itself into review and says so', () {
    fakeAsync((async) {
      platform.step = const Duration(minutes: 1);
      final c = make();
      keep(c);
      start(c, async);
      async.elapse(const Duration(milliseconds: 1100));
      final s = c.read(voiceRecorderProvider);
      expect(s.phase, VoiceRecPhase.review);
      expect(s.limitReached, isTrue);
      expect(s.elapsed, VoiceRecorderController.limit);
      expect(platform.count('stopRecording'), 1);
      expect(async.periodicTimerCount, 0);
    });
  });

  test('stop → review with the file, its duration and a 36-bar waveform; send takes it', () {
    fakeAsync((async) {
      platform.stopDuration = const Duration(milliseconds: 4200);
      final c = make();
      keep(c);
      start(c, async);
      async.elapse(const Duration(seconds: 4));
      late bool ok;
      c.read(voiceRecorderProvider.notifier).stop().then((v) => ok = v);
      async.flushMicrotasks();
      expect(ok, isTrue);
      final note = c.read(voiceRecorderProvider).note!;
      expect(note.duration, const Duration(milliseconds: 4200));
      expect(note.size, 2048);
      expect(note.name, matches(RegExp(r'^voice-\d+\.m4a$')));
      expect(note.levels, hasLength(VoiceLevels.bars));
      final taken = c.read(voiceRecorderProvider.notifier).take();
      expect(taken?.path, note.path);
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.idle);
      expect(File(note.path).existsSync(), isTrue, reason: 'the sender owns the file now');
    });
  });

  test('too short (< 0,6 s): thrown away, the file is deleted', () {
    fakeAsync((async) {
      final c = make();
      keep(c);
      start(c, async);
      async.elapse(const Duration(milliseconds: 300));
      final path = platform.path!;
      late VoiceNoteFile? note;
      c.read(voiceRecorderProvider.notifier).finish().then((v) => note = v);
      async.flushMicrotasks();
      expect(note, isNull);
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.idle);
      expect(File(path).existsSync(), isFalse);
    });
  });

  test('discard while recording cancels natively; discard in review deletes the file', () {
    fakeAsync((async) {
      final c = make();
      keep(c);
      start(c, async);
      async.elapse(const Duration(seconds: 1));
      c.read(voiceRecorderProvider.notifier).discard();
      async.flushMicrotasks();
      expect(platform.count('cancelRecording'), 1);
      expect(c.read(voiceRecorderProvider).phase, VoiceRecPhase.idle);

      start(c, async);
      async.elapse(const Duration(seconds: 2));
      c.read(voiceRecorderProvider.notifier).stop();
      async.flushMicrotasks();
      final path = c.read(voiceRecorderProvider).note!.path;
      c.read(voiceRecorderProvider.notifier).discard();
      async.flushMicrotasks();
      expect(File(path).existsSync(), isFalse);
    });
  });

  test('leaving the screen (provider released) mid-recording cancels it', () {
    fakeAsync((async) {
      final c = make();
      final sub = keep(c);
      start(c, async);
      async.elapse(const Duration(milliseconds: 500));
      sub.close();
      async.elapse(const Duration(milliseconds: 50));
      expect(platform.count('cancelRecording'), 1);
      expect(async.periodicTimerCount, 0);
    });
  });

  test('sweep removes voice notes older than a day only', () async {
    final old = File('${dir.path}/voice-1.m4a')..writeAsBytesSync([1]);
    old.setLastModifiedSync(DateTime.now().subtract(const Duration(days: 2)));
    final fresh = File('${dir.path}/voice-2.m4a')..writeAsBytesSync([1]);
    await sweepVoiceNotes(dir);
    expect(old.existsSync(), isFalse);
    expect(fresh.existsSync(), isTrue);
  });

  test('deleteVoiceNoteFile touches only files inside voice_notes', () async {
    final outside = File('${root.path}/keep.m4a')..writeAsBytesSync([1]);
    final inside = File('${dir.path}/voice-3.m4a')..writeAsBytesSync([1]);
    await deleteVoiceNoteFile(outside.path);
    await deleteVoiceNoteFile(inside.path);
    expect(outside.existsSync(), isTrue);
    expect(inside.existsSync(), isFalse);
  });

  test('levels: bucket keeps the peaks, envelope is stable per seed', () {
    expect(VoiceLevels.bucket([0.1, 0.9, 0.2, 0.3], count: 2), [0.9, 0.3]);
    expect(VoiceLevels.bucket(const []), isEmpty);
    final a = VoiceLevels.envelope('m-1');
    expect(a, hasLength(VoiceLevels.bars));
    expect(VoiceLevels.envelope('m-1'), a);
    expect(VoiceLevels.envelope('m-2'), isNot(a));
    expect(a.every((v) => v >= 0.18 && v <= 1), isTrue);
  });

  test('duration text: m:ss and h:mm:ss', () {
    expect(formatVoiceDuration(Duration.zero), '0:00');
    expect(formatVoiceDuration(const Duration(seconds: 42)), '0:42');
    expect(formatVoiceDuration(const Duration(minutes: 10)), '10:00');
    expect(formatVoiceDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
  });
}
